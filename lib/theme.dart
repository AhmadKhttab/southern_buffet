import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class AppColors {
  // ألوان الهوية
  static const green = Color(0xFF002623); // الأخضر العميق
  static const greenMid = Color(0xFF054239); // الأخضر المتوسط
  static const sage = Color(0xFF428177); // الأخضر المائل للأزرق
  static const gold = Color(0xFFB9A779); // الذهبي
  static const goldDark = Color(0xFF988561); // الذهبي الداكن
  static const cream = Color(0xFFEDEBE0); // الكريمي

  // درجات مساعدة مشتقة منها
  static const card = Color(0xFFFBFAF6); // خلفية البطاقات والحقول
  static const line = Color(0xFFD9D5C3); // الحدود والفواصل
  static const ink = Color(0xFF14231F); // النص الأساسي
  static const inkSoft = Color(0xFF5B6B66); // النص الثانوي

  // ألوان حالات الطلب
  static const pending = Color(0xFFC27C0E);
  static const preparing = Color(0xFF428177);
  static const ready = Color(0xFF2E7D4F);
  static const rejected = Color(0xFFB3261E);

  static const greenLight = greenMid; // للتوافق مع الشاشات القديمة
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.greenMid,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.greenMid,
    onPrimary: AppColors.cream,
    secondary: AppColors.gold,
    onSecondary: AppColors.green,
    secondaryContainer: const Color(0xFFE4DDC5),
    onSecondaryContainer: AppColors.green,
    surface: AppColors.card,
    onSurface: AppColors.ink,
    outline: AppColors.line,
    error: const Color(0xFFB3261E),
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'ITFQomra',
    scaffoldBackgroundColor: AppColors.cream,
  );

  // الخط: Regular للنصوص، وBold للعناوين، وLight متاح للأسطر الكبيرة
  final applied = base.textTheme.apply(
    fontFamily: 'ITFQomra',
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  );
  final text = applied.copyWith(
    headlineMedium: applied.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
    headlineSmall: applied.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
    titleLarge: applied.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: applied.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    titleSmall: applied.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    labelLarge: applied.labelLarge?.copyWith(fontWeight: FontWeight.w700),
  );

  final radius14 = BorderRadius.circular(14);
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: radius14,
        borderSide: BorderSide(color: c, width: w),
      );

  return base.copyWith(
    textTheme: text,
    primaryTextTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.green,
      foregroundColor: AppColors.gold,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: text.titleLarge?.copyWith(
        color: AppColors.gold,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: const IconThemeData(color: AppColors.gold),
      actionsIconTheme: const IconThemeData(color: AppColors.gold),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: AppColors.inkSoft),
      floatingLabelStyle: const TextStyle(
        color: AppColors.greenMid,
        fontWeight: FontWeight.w700,
      ),
      prefixIconColor: AppColors.goldDark,
      suffixIconColor: AppColors.goldDark,
      border: border(AppColors.line),
      enabledBorder: border(AppColors.line),
      focusedBorder: border(AppColors.goldDark, 2),
      errorBorder: border(const Color(0xFFB3261E)),
      focusedErrorBorder: border(const Color(0xFFB3261E), 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.greenMid,
        foregroundColor: AppColors.gold,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: radius14),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.greenMid),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.card,
      selectedColor: AppColors.gold,
      side: const BorderSide(color: AppColors.line),
      shape: const StadiumBorder(),
      showCheckmark: false,
      labelStyle: text.labelLarge?.copyWith(color: AppColors.ink),
      secondaryLabelStyle: text.labelLarge?.copyWith(
        color: AppColors.green,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.gold.withValues(alpha: 0.35),
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return text.labelMedium?.copyWith(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          color: selected ? AppColors.green : AppColors.inkSoft,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? AppColors.green : AppColors.inkSoft);
      }),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.gold : Colors.white,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.greenMid
            : const Color(0xFFC9C5B2),
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.green,
      actionTextColor: AppColors.gold,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.cream),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.cream,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}