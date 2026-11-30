import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models.dart';
import 'auth_service.dart';

class AccountsRepository {
  AccountsRepository._();

  static final _db = FirebaseFirestore.instance;
  static final _col = _db.collection('users');

  static int _rank(String role) => switch (role) {
        'it' => 0,
        'buffet' => 1,
        _ => 2,
      };

  // كل الحسابات: IT ثم البوفيه ثم المكاتب
  static Stream<List<OfficeAccount>> watch() => _col.snapshots().map((snap) {
        final list = snap.docs.map(OfficeAccount.fromDoc).toList();
        list.sort((a, b) {
          final r = _rank(a.role).compareTo(_rank(b.role));
          return r != 0 ? r : a.createdAt.compareTo(b.createdAt);
        });
        return list;
      });

  static Future<FirebaseApp> _secondaryApp() async {
    try {
      return Firebase.app('secondary');
    } catch (_) {
      return Firebase.initializeApp(
        name: 'secondary',
        options: Firebase.app().options,
      );
    }
  }

  static Future<void> create({
    required String name,
    required String username,
    required String password,
    required String role,
  }) async {
    final app = await _secondaryApp();
    final auth = FirebaseAuth.instanceFor(app: app);

    final cred = await auth.createUserWithEmailAndPassword(
      email: AuthService.emailFor(username),
      password: password,
    );
    final uid = cred.user!.uid;
    await auth.signOut(); // جلسة IT الأصلية لا تتأثر

    await _col.doc(uid).set({
      'name': name,
      'username': username.trim().toLowerCase(),
      'role': role,
      'active': true,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static Future<void> update(
    String id, {
    required String name,
    required String role,
  }) =>
      _col.doc(id).update({'name': name, 'role': role});

  static Future<void> setActive(String id, bool value) =>
      _col.doc(id).update({'active': value});
}