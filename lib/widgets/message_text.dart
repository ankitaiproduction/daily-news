import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../core/links.dart';
import 'link_preview.dart';

/// The words of a message. Links in it are made tappable when they are safe;
/// a suspicious link stays plain text and gets an (i) button beside it that
/// explains why it is not tappable.
class MessageText extends StatefulWidget {
  const MessageText({
    super.key,
    required this.body,
    required this.links,
    required this.style,
    required this.linkColor,
    required this.iconColor,
  });

  final String body;
  final List<LinkMatch> links;
  final TextStyle style;
  final Color linkColor;
  final Color iconColor;

  @override
  State<MessageText> createState() => _MessageTextState();
}

class _MessageTextState extends State<MessageText> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();

    final body = widget.body;
    final spans = <InlineSpan>[];
    var index = 0;

    for (final link in widget.links) {
      final start = body.indexOf(link.text, index);
      if (start < 0) continue;

      if (start > index) {
        spans.add(TextSpan(text: body.substring(index, start)));
      }

      if (link.isSafe) {
        final recognizer = TapGestureRecognizer()
          ..onTap = () => openLink(context, link.url);
        _recognizers.add(recognizer);
        spans.add(
          TextSpan(
            text: link.text,
            style: TextStyle(
              color: widget.linkColor,
              decoration: TextDecoration.underline,
              decorationColor: widget.linkColor,
            ),
            recognizer: recognizer,
          ),
        );
      } else {
        spans.add(TextSpan(text: link.text));
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(left: 5),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showSuspiciousLinkDialog(context),
                child: Icon(
                  Icons.info_outline,
                  size: 17,
                  color: widget.iconColor,
                ),
              ),
            ),
          ),
        );
      }

      index = start + link.text.length;
    }

    if (index < body.length) {
      spans.add(TextSpan(text: body.substring(index)));
    }

    return Text.rich(TextSpan(style: widget.style, children: spans));
  }
}
