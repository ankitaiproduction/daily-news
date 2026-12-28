import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../services/theme_service.dart';

/// The Theme picker that opens from the 3-dot menu: Light, Dark or System.
Future<void> showThemeSheet(BuildContext context) async {
  final p = AppPalette.of(context);
  final current = ThemeController.instance.mode;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: p.sheetBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final sp = AppPalette.of(sheetContext);

      Widget option(ThemeMode mode, IconData icon, String title, String hint) {
        final selected = mode == current;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          leading: Icon(icon, color: selected ? AppColors.blue : sp.sub),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: sp.ink,
            ),
          ),
          subtitle: Text(
            hint,
            style: TextStyle(fontSize: 12, color: sp.faint),
          ),
          trailing: selected
              ? const Icon(Icons.check_circle, color: AppColors.blue)
              : null,
          onTap: () {
            ThemeController.instance.setMode(mode);
            Navigator.of(sheetContext).pop();
          },
        );
      }

      return SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: sp.muted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Theme',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: sp.ink,
                  ),
                ),
              ),
            ),
            option(ThemeMode.light, Icons.light_mode_outlined, 'Light', 'Bright screen'),
            option(ThemeMode.dark, Icons.dark_mode_outlined, 'Dark', 'Easy on the eyes'),
            option(ThemeMode.system, Icons.brightness_auto_outlined, 'System', 'Follow the phone'),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}
