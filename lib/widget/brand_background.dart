import 'package:material_ui/material_ui.dart';
import '../theme.dart';

class BrandBackground extends StatelessWidget {
  final Widget child;
  final double patternOpacity;

  const BrandBackground({
    super.key,
    required this.child,
    this.patternOpacity = 0.09,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.greenMid, AppColors.green],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: patternOpacity,
            child: Image.asset(
              'assets/images/pattern.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          child,
        ],
      ),
    );
  }
}