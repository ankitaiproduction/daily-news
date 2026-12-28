import 'package:material_ui/material_ui.dart';

class AppColors {
  static const navy = Color(0xFF0B2447);
  static const blue = Color(0xFF1E5AA8);
  static const red = Color(0xFFD62828);
  static const live = Color(0xFFE63946);
  static const ink = Color(0xFF12233D);
  static const page = Color(0xFFF4F6FA);

  // WhatsApp-style chat colours
  static const chatBg = Color(0xFFECE5DD);
  static const sentBubble = Color(0xFFDCF8C6);
  static const tickGrey = Color(0xFF667781);
  static const tickBlue = Color(0xFF34B7F1);
  static const chatGreen = Color(0xFF128C7E);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.navy,
    primary: AppColors.navy,
    secondary: AppColors.red,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.page,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.navy,
      foregroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
