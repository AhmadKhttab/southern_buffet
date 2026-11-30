import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'session_guard.dart';
import 'friendly_error.dart';
class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);

  @override
  String toString() => message;
}

class AppUser {
  final String uid;
  final String name;
  final String role; // buffet | office

  const AppUser({required this.uid, required this.name, required this.role});

  bool get isIT => role == 'it';
  bool get isBuffet => role == 'buffet';
  bool get isStaff => isIT || isBuffet;
}

class AuthService {
  AuthService._();

  // مجرد معرّف داخلي، لا تُرسَل إليه أي رسائل
  static const emailDomain = 'buffet.app';

  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static AppUser? current;

  static String emailFor(String username) =>
      '${username.trim().toLowerCase()}@$emailDomain';

  static Future<AppUser> signIn(String username, String password) async {
    final UserCredential cred;
    try {
      cred = await _auth.signInWithEmailAndPassword(
        email: emailFor(username),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    }

    try {
      return await _load(cred.user!.uid);
    } on FirebaseException catch (e) {
      await signOut();
      throw AuthFailure(friendlyError(e));
    }
  }

  // استعادة الجلسة المحفوظة عند فتح التطبيق
  static Future<AppUser?> restore() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    try {
      return await _load(u.uid);
    } catch (_) {
      return null;
    }
  }

  static Future<AppUser> _load(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final d = doc.data();

    if (d == null) {
      await signOut();
      throw const AuthFailure('هذا الحساب غير مهيّأ، تواصل مع البوفيه');
    }
    if (d['active'] == false) {
      await signOut();
      throw const AuthFailure('هذا الحساب معطّل، تواصل مع البوفيه');
    }

    final user = AppUser(
      uid: uid,
      name: (d['name'] ?? '') as String,
      role: (d['role'] ?? 'office') as String,
    );
    current = user;
    SessionGuard.start(uid);
    return user;
  }

  static Future<void> signOut() async {
    SessionGuard.stop();
    current = null;
    await _auth.signOut();
  }
    // يغيّر المستخدم كلمة مروره بنفسه
  static Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw const AuthFailure('انتهت الجلسة، سجّل الدخول من جديد');
    }

    try {
      // إعادة التحقق بكلمة المرور الحالية مطلوبة قبل أي تغيير
      final cred = EmailAuthProvider.credential(email: email, password: current);
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(next);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
          throw const AuthFailure('كلمة المرور الحالية غير صحيحة');
        case 'weak-password':
          throw const AuthFailure('كلمة المرور الجديدة ضعيفة (6 أحرف على الأقل)');
        case 'too-many-requests':
          throw const AuthFailure('محاولات كثيرة، انتظر قليلاً ثم أعد المحاولة');
        case 'network-request-failed':
          throw const AuthFailure('تعذّر الاتصال بالإنترنت');
        default:
          throw AuthFailure('تعذّر تغيير كلمة المرور (${e.code})');
      }
    }
  }

  static String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'اسم المستخدم أو كلمة المرور غير صحيحة';
      case 'user-disabled':
        return 'هذا الحساب معطّل';
      case 'too-many-requests':
        return 'محاولات كثيرة، انتظر قليلاً ثم أعد المحاولة';
      case 'network-request-failed':
        return 'تعذّر الاتصال بالإنترنت';
      default:
        return 'تعذّر تسجيل الدخول (${e.code})';
    }
  }
}