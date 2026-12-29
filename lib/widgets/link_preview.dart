import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/links.dart';
import '../core/theme.dart';
import '../services/youtube_preview.dart';

/// Shown in the (i) dialog for a link that cannot be tapped.
const String suspiciousLinkWarning =
    'Unknown or suspicious link. By clicking we are not responsible for any '
    'cause that happens. Do not click any link you do not trust. '
    'Stay safe, stay alert.';

/// Opens a link in the phone's browser.
Future<void> openLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this link.')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this link.')),
      );
    }
  }
}

/// The warning behind the (i) button next to a suspicious link.
Future<void> showSuspiciousLinkDialog(BuildContext context) {
  final p = AppPalette.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.red.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.gpp_maybe_outlined,
              size: 20,
              color: AppColors.red,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Suspicious link',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        suspiciousLinkWarning,
        style: TextStyle(fontSize: 14, height: 1.45, color: p.sub),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// A YouTube link shown the way WhatsApp shows it: the video picture with a
/// play button, the title, a line of description and the site name.
/// Tapping anywhere on it opens the video.
class YoutubePreviewCard extends StatefulWidget {
  const YoutubePreviewCard({super.key, required this.link});

  final LinkMatch link;

  @override
  State<YoutubePreviewCard> createState() => _YoutubePreviewCardState();
}

class _YoutubePreviewCardState extends State<YoutubePreviewCard> {
  static const double _width = 248;

  late Future<YoutubePreview?> _preview;

  @override
  void initState() {
    super.initState();
    _preview = YoutubePreviews.get(widget.link.youtubeId!);
  }

  @override
  void didUpdateWidget(YoutubePreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.link.youtubeId != widget.link.youtubeId) {
      _preview = YoutubePreviews.get(widget.link.youtubeId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final site = _siteName(widget.link.text);
    final thumb = 'https://img.youtube.com/vi/${widget.link.youtubeId}/hqdefault.jpg';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openLink(context, widget.link.url),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: _width,
              height: _width * 9 / 16,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    thumb,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(color: p.cardSoft);
                    },
                    errorBuilder: (context, error, stack) =>
                        Container(color: p.cardSoft),
                  ),
                  Center(
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: Colors.black45,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: _width,
            child: FutureBuilder<YoutubePreview?>(
              future: _preview,
              builder: (context, snapshot) {
                final title = snapshot.data?.title ?? 'YouTube video';
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: p.bubbleText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Enjoy the videos and music you love, upload original '
                      'content, and share it all with friends, family, and '
                      'the world on YouTube.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: p.bubbleMeta,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.link, size: 14, color: p.bubbleMeta),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            site,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: p.bubbleMeta,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static String _siteName(String link) {
    final lower = link.toLowerCase();
    if (lower.contains('youtu.be')) return 'youtu.be';
    if (lower.contains('youtube.com')) return 'youtube.com';
    return 'YouTube';
  }
}
