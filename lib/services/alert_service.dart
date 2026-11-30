import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models.dart';

// مفتاح لإظهار الشريط المنبثق فوق أي شاشة
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class AlertService {
  AlertService._();

  static final _player = AudioPlayer();

  static Future<void> _beep() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/new_order.wav'));
    } catch (e) {
      debugPrint('تعذّر تشغيل الصوت: $e');
    }
  }

  static void _banner(String text) {
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          content: Text(text),
        ),
      );
  }

  // لعامل البوفيه: وصل طلب جديد
  static void newOrders(List<Order> orders) {
    HapticFeedback.vibrate();
    _beep();
    final extra = orders.length > 1 ? ' (+${orders.length - 1} طلبات أخرى)' : '';
    _banner('طلب جديد من ${orders.first.officeName}$extra');
  }

  // للمكتب: تغيّرت حالة طلبه
    // للمكتب: تغيّرت حالة طلبه
  static void statusChanged(Order o) {
    HapticFeedback.vibrate();
    _beep();
    final text = switch (o.status) {
      OrderStatus.ready => 'طلبك رقم ${o.number} جاهز',
      OrderStatus.rejected =>
        'تم رفض طلبك رقم ${o.number}${o.rejectReason.isEmpty ? '' : ': ${o.rejectReason}'}',
      _ => 'تم قبول طلبك رقم ${o.number} وجاري تجهيزه',
    };
    _banner(text);
  }
}