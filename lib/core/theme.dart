import 'package:material_ui/material_ui.dart';

/// Brand colours - the same in light and dark.
class AppColors {
  static const navy = Color(0xFF0B2447);
  static const blue = Color(0xFF1E5AA8);
  static const red = Color(0xFFD62828);
  static const live = Color(0xFFE63946);
  static const chatGreen = Color(0xFF128C7E);
  static const tickGrey = Color(0xFF667781);
  static const tickBlue = Color(0xFF34B7F1);

  // Kept for the light theme; screens read them through [AppPalette] so they
  // follow the chosen theme.
  static const ink = Color(0xFF12233D);
  static const page = Color(0xFFF4F6FA);
  static const chatBg = Color(0xFFECE5DD);
  static const sentBubble = Color(0xFFDCF8C6);
}

/// Every surface and text colour a screen needs, in one place, for light and
/// dark. Screens call `AppPalette.of(context)`.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.page,
    required this.card,
    required this.cardSoft,
    required this.ink,
    required this.sub,
    required this.faint,
    required this.muted,
    required this.border,
    required this.headerTop,
    required this.headerBottom,
    required this.onHeader,
    required this.onHeaderSoft,
    required this.headerChip,
    required this.skeleton,
    required this.chatBg,
    required this.bubbleIn,
    required this.bubbleOut,
    required this.bubbleText,
    required this.bubbleMeta,
    required this.reactionBg,
    required this.reactionBorder,
    required this.inputBg,
    required this.sheetBg,
    required this.divider,
    required this.noticeBg,
    required this.noticeText,
    required this.chipSoft,
    required this.accent,
  });

  final Brightness brightness;

  /// Page background.
  final Color page;

  /// Cards, dialogs, sheets.
  final Color card;
  final Color cardSoft;

  /// Main text, secondary text, very faint text, disabled icons.
  final Color ink;
  final Color sub;
  final Color faint;
  final Color muted;

  final Color border;

  /// The blue header at the top of the news screen.
  final Color headerTop;
  final Color headerBottom;
  final Color onHeader;
  final Color onHeaderSoft;
  final Color headerChip;

  final Color skeleton;

  /// Chat.
  final Color chatBg;
  final Color bubbleIn;
  final Color bubbleOut;
  final Color bubbleText;
  final Color bubbleMeta;
  final Color reactionBg;
  final Color reactionBorder;
  final Color inputBg;
  final Color sheetBg;
  final Color divider;
  final Color noticeBg;
  final Color noticeText;
  final Color chipSoft;

  /// Colours for news sources - brighter on a dark card.
  final List<Color> accent;

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    page: Color(0xFFF4F6FA),
    card: Colors.white,
    cardSoft: Color(0xFFF1F4F9),
    ink: Color(0xFF12233D),
    sub: Color(0x99000000),
    faint: Color(0x73000000),
    muted: Color(0x42000000),
    border: Color(0xFFE2E8F0),
    headerTop: Color(0xFF0B2447),
    headerBottom: Color(0xFF14366A),
    onHeader: Colors.white,
    onHeaderSoft: Color(0xD9FFFFFF),
    headerChip: Color(0x1AFFFFFF),
    skeleton: Color(0xFFE4E9F2),
    chatBg: Color(0xFFECE5DD),
    bubbleIn: Colors.white,
    bubbleOut: Color(0xFFDCF8C6),
    bubbleText: Color(0xFF111B21),
    bubbleMeta: Color(0x73000000),
    reactionBg: Colors.white,
    reactionBorder: Color(0xFFD7DDE5),
    inputBg: Colors.white,
    sheetBg: Colors.white,
    divider: Color(0xFFE2E8F0),
    noticeBg: Color(0xFFFFF3CD),
    noticeText: Color(0xFF6B5400),
    chipSoft: Color(0xFFF1F4F9),
    accent: [
      Color(0xFF1E5AA8),
      Color(0xFFD62828),
      Color(0xFF128C7E),
      Color(0xFF7B3FA0),
      Color(0xFFB4610A),
      Color(0xFF0F6E9C),
    ],
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    page: Color(0xFF0E1621),
    card: Color(0xFF17212E),
    cardSoft: Color(0xFF1F2A38),
    ink: Color(0xFFE8EEF6),
    sub: Color(0xB3FFFFFF),
    faint: Color(0x8FFFFFFF),
    muted: Color(0x66FFFFFF),
    border: Color(0xFF243244),
    headerTop: Color(0xFF0B1B33),
    headerBottom: Color(0xFF12325E),
    onHeader: Colors.white,
    onHeaderSoft: Color(0xCCFFFFFF),
    headerChip: Color(0x14FFFFFF),
    skeleton: Color(0xFF1E2A3A),
    chatBg: Color(0xFF0B141A),
    bubbleIn: Color(0xFF202C33),
    bubbleOut: Color(0xFF005C4B),
    bubbleText: Color(0xFFE9EDEF),
    bubbleMeta: Color(0xFF8696A0),
    reactionBg: Color(0xFF202C33),
    reactionBorder: Color(0xFF2F3D47),
    inputBg: Color(0xFF202C33),
    sheetBg: Color(0xFF17212E),
    divider: Color(0xFF243244),
    noticeBg: Color(0xFF3A2F12),
    noticeText: Color(0xFFF2D98B),
    chipSoft: Color(0xFF1F2A38),
    accent: [
      Color(0xFF6FA8FF),
      Color(0xFFFF7B7B),
      Color(0xFF4FD1B5),
      Color(0xFFC79BFF),
      Color(0xFFF0A85C),
      Color(0xFF5BC8F0),
    ],
  );

  /// The main button colour: navy on a light page, brighter blue on a dark one.
  Color get button => brightness == Brightness.dark ? AppColors.blue : AppColors.navy;

  /// Links inside a chat bubble.
  Color get link => brightness == Brightness.dark
      ? const Color(0xFF8AB4F8)
      : const Color(0xFF0B57D0);

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

ThemeData buildAppTheme([Brightness brightness = Brightness.light]) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;

  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.navy,
    brightness: brightness,
    primary: AppColors.navy,
    onPrimary: Colors.white,
    secondary: AppColors.red,
    onSecondary: Colors.white,
    surface: p.card,
    onSurface: p.ink,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.page,
    canvasColor: p.card,
    dividerColor: p.divider,
    appBarTheme: AppBarTheme(
      backgroundColor: p.headerTop,
      foregroundColor: p.onHeader,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: p.ink,
      ),
      contentTextStyle: TextStyle(fontSize: 14, height: 1.4, color: p.sub),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.sheetBg,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.inputBg,
      hintStyle: TextStyle(color: p.faint),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.blue,
      selectionColor: AppColors.blue.withValues(alpha: 0.25),
    ),
  );
}
