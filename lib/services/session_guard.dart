import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class SessionGuard {
  SessionGuard._();

  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  static bool _handling = false;

  // تُضبط من main.dart: ماذا نفعل حين يُوقَف الحساب
  static Future<void> Function(bool deleted)? onLocked;

  static void start(String uid) {
    stop();
    _sub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
      (snap) {
        if (!snap.exists && snap.metadata.isFromCache) return;
        final d = snap.data();
        final deleted = !snap.exists || d?['deleted'] == true;
        final frozen = d?['active'] == false;
        if (deleted || frozen) _trigger(deleted);
      },
      onError: (Object e) => debugPrint('SessionGuard: $e'),
    );
  }

  static void stop() {
    _sub?.cancel();
    _sub = null;
  }

  static Future<void> _trigger(bool deleted) async {
    if (_handling) return;
    _handling = true;
    try {
      await onLocked?.call(deleted);
    } finally {
      _handling = false;
    }
  }
}