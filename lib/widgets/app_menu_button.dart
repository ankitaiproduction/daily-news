import 'package:material_ui/material_ui.dart';

import 'theme_sheet.dart';
import 'update_dialog.dart';

/// The 3-dot menu used on the news screen and in the chat.
///
/// It always has:
///   * Theme       - light, dark or follow the phone
///   * Update app  - checks GitHub for a newer APK
/// A screen can add "Room info" and "Settings" on top of that.
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({
    super.key,
    this.onRoomInfo,
    this.onSettings,
  });

  final VoidCallback? onRoomInfo;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      tooltip: 'More',
      onSelected: (value) {
        switch (value) {
          case 'info':
            onRoomInfo?.call();
          case 'theme':
            showThemeSheet(context);
          case 'update':
            checkForUpdate(context, manual: true);
          case 'settings':
            onSettings?.call();
        }
      },
      itemBuilder: (context) => [
        if (onRoomInfo != null)
          const PopupMenuItem(
            value: 'info',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.info_outline),
              title: Text('Room info'),
            ),
          ),
        const PopupMenuItem(
          value: 'theme',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.brightness_6_outlined),
            title: Text('Theme'),
          ),
        ),
        const PopupMenuItem(
          value: 'update',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.system_update_alt_rounded),
            title: Text('Update app'),
          ),
        ),
        if (onSettings != null)
          const PopupMenuItem(
            value: 'settings',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.settings_outlined),
              title: Text('Settings'),
            ),
          ),
      ],
    );
  }
}
