import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'auth_service.dart';

String friendlyError(Object? e) {
  if (e is AuthFailure) return e.message;

  if (e is TimeoutException) {
    return 'انتهت مهلة الاتصال. تحقق من الإنترنت وحاول مرة أخرى.';
  }

  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
        return 'لا تملك صلاحية تنفيذ هذه العملية. إن تم تجميد حسابك أو تغيير صلاحياتك '
            'فسجّل الدخول من جديد، أو تواصل مع قسم IT.';
      case 'unauthenticated':
      case 'user-token-expired':
        return 'انتهت جلسة الدخول، سجّل الدخول من جديد.';
      case 'requires-recent-login':
        return 'لأسباب أمنية، سجّل الخروج ثم ادخل من جديد وأعد المحاولة.';
      case 'unavailable':
      case 'network-request-failed':
      case 'deadline-exceeded':
        return 'تعذّر الاتصال بالإنترنت. تحقق من اتصالك وحاول مرة أخرى.';
      case 'not-found':
        return 'العنصر المطلوب لم يعد موجوداً، ربما حُذف.';
      case 'already-exists':
      case 'email-already-in-use':
        return 'هذا الاسم موجود مسبقاً، اختر اسماً آخر.';
      case 'resource-exhausted':
      case 'too-many-requests':
        return 'الخدمة مشغولة أو محاولات كثيرة، انتظر قليلاً ثم أعد المحاولة.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة، استخدم 6 أحرف على الأقل.';
      case 'invalid-credential':
      case 'wrong-password':
        return 'كلمة المرور غير صحيحة.';
      case 'user-disabled':
        return 'هذا الحساب مجمّد، تواصل مع قسم IT.';
    }
  }

  // التفاصيل التقنية تُسجَّل للمطوّر فقط ولا تُعرض للمستخدم
  debugPrint('Unhandled error: $e');
  return 'حدث خطأ غير متوقع. حاول مرة أخرى، وإن تكرر فأبلغ قسم IT.';
}