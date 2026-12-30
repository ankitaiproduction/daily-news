import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_config.dart';
import '../core/theme.dart';
import '../services/update_service.dart';

/// Looks for a newer APK on GitHub and, when there is one, shows what is new
/// with "Later" and "Update Now".
///
/// With [manual] the person asked for it, so being up to date (or offline) is
/// said out loud; otherwise the check stays silent.
Future<void> checkForUpdate(BuildContext context, {bool manual = false}) async {
  final messenger = ScaffoldMessenger.of(context);

  AppUpdate? update;
  try {
    update = await UpdateService.checkForUpdate();
  } catch (_) {
    if (manual) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Check your internet connection.')),
      );
    }
    return;
  }

  if (update == null) {
    if (manual) {
      messenger.showSnackBar(
        const SnackBar(content: Text('You are on the latest version.')),
      );
    }
    return;
  }

  if (!context.mounted) return;
  await showUpdateDialog(context, update);
}

/// The "new version" dialog: what changed, Later, Update Now.
Future<void> showUpdateDialog(BuildContext context, AppUpdate update) async {
  final p = AppPalette.of(context);

  final go = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.blue.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.system_update_alt_rounded,
                size: 21,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Update available',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily News ${update.version} is ready',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'You have ${AppConfig.appVersion}',
              style: TextStyle(fontSize: 12, color: p.faint),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.cardSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 210),
                child: SingleChildScrollView(
                  child: Text(
                    update.notes.isEmpty
                        ? 'Bug fixes and improvements.'
                        : update.notes,
                    style: TextStyle(fontSize: 13, height: 1.45, color: p.sub),
                  ),
                ),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Later',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: p.sub,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            ),
            child: const Text('Update Now'),
          ),
        ],
      );
    },
  );

  if (go != true || !context.mounted) return;
  await _downloadAndInstall(context, update);
}

Future<void> _downloadAndInstall(BuildContext context, AppUpdate update) async {
  // An iPhone cannot install an APK - open the release page instead.
  // iPhone and the browser cannot install an APK - open the release page.
  final onAndroid =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (!onAndroid) {
    final uri = Uri.tryParse(update.pageUrl);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        // Nothing else we can do here.
      }
    }
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  final progress = ValueNotifier<double>(0);
  BuildContext? dialogContext;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      dialogContext = ctx;
      return _DownloadDialog(progress: progress, version: update.version);
    },
  );

  void closeDialog() {
    final ctx = dialogContext;
    if (ctx != null && ctx.mounted) Navigator.of(ctx).pop();
  }

  try {
    final path = await UpdateService.downloadApk(
      update,
      onProgress: (value) {
        if (value.isFinite) progress.value = value.clamp(0.0, 1.0);
      },
    );
    closeDialog();

    final result = await UpdateService.installApk(path);
    if (result == 'permission') {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Allow Daily News to install apps, then tap Update Now again.',
          ),
        ),
      );
    }
  } catch (_) {
    closeDialog();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Could not download the update. Check your internet.'),
      ),
    );
  } finally {
    progress.dispose();
  }
}

class _DownloadDialog extends StatelessWidget {
  const _DownloadDialog({required this.progress, required this.version});

  final ValueNotifier<double> progress;
  final String version;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return AlertDialog(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      content: ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (context, value, _) {
          final percent = (value * 100).round();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Downloading update',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Daily News $version - $percent%',
                style: TextStyle(fontSize: 13, color: p.sub),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: value <= 0 ? null : value,
                  minHeight: 8,
                  backgroundColor: p.cardSoft,
                  color: AppColors.blue,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
