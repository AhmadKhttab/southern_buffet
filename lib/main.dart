import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'firebase_options.dart';
import 'screens/buffet_home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/office_menu_screen.dart';
import 'services/auth_service.dart';
import 'theme.dart';
import 'services/alert_service.dart';
import 'services/session_guard.dart';


final navigatorKey = GlobalKey<NavigatorState>();
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
    // عند تجميد الحساب أو حذفه أثناء استخدام التطبيق
  SessionGuard.onLocked = (deleted) async {
    await AuthService.signOut();
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    final ctx = nav.overlay?.context;
    if (ctx == null) return;
    await showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: Text(deleted ? 'تم حذف حسابك' : 'تم تجميد حسابك'),
        content: const Text(
          'لم يعد بإمكانك استخدام هذا الحساب. للاستفسار تواصل مع قسم IT.',
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(c),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  };
  runApp(const BuffetApp());
}

class BuffetApp extends StatelessWidget {
  const BuffetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: scaffoldMessengerKey,
      title: 'بوفيه الجنوبية',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AuthGate(),
    );
  }
}

// يقرر الشاشة الأولى: الدخول، أو الجلسة المحفوظة
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<AppUser?> _future = AuthService.restore();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUser?>(
      future: _future,
      builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            backgroundColor: AppColors.green,
            body: Stack(
              children: [
                Center(
                  child: Image.asset('assets/images/logo.png', width: 144),
                ),
                const Align(
                  alignment: Alignment(0, 0.7),
                  child: SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final user = snap.data;
        if (user == null) return const LoginScreen();
        return user.isStaff ? const BuffetHomeScreen() : const OfficeMenuScreen();
      },
    );
  }
}