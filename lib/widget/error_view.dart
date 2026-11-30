import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import '../screens/login_screen.dart';
import '../services/friendly_error.dart';
import '../theme.dart';

class ErrorView extends StatelessWidget {
  final Object error;
  const ErrorView({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    final code = error is FirebaseException ? (error as FirebaseException).code : '';
    final needsRelogin = code == 'permission-denied' || code == 'unauthenticated';
    final offline = code == 'unavailable' ||
        code == 'network-request-failed' ||
        code == 'deadline-exceeded';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
              size: 56,
              color: AppColors.goldDark,
            ),
            const SizedBox(height: 16),
            Text(
              friendlyError(error),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            if (needsRelogin) ...[
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(200, 48)),
                onPressed: () => performLogout(context),
                child: const Text('تسجيل الخروج'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}