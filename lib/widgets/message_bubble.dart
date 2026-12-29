import 'package:material_ui/material_ui.dart';

import '../core/links.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/chat_message.dart';
import 'link_preview.dart';
import 'message_text.dart';

/// WhatsApp-style bubble: green on the right (me), white on the left.
/// Inside: text, time, and the tick state
///   ✓   sent  |  ✓✓ grey = delivered  |  ✓✓ blue = seen
/// Long-press opens the reaction + delete menu (see ChatScreen).
///
/// Animation: the bubble slides and fades in when it first appears, and fades
/// away when the message vanishes (or is deleted by the other person).
class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.showDayBefore = false,
    this.onLongPress,
    this.vanishing = false,
  });

  final ChatMessage message;
  final bool isMe;
  final bool showDayBefore;
  final VoidCallback? onLongPress;

  /// True while this message is fading out because it just vanished.
  final bool vanishing;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 320),
      value: 0,
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );
    _scale = Tween<double>(begin: 0.9, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );

    if (widget.vanishing) {
      // Already on screen: skip the entrance, play the vanish straight away.
      _controller.value = 1;
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(MessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.vanishing != oldWidget.vanishing) {
      if (widget.vanishing) {
        _controller.reverse();
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final isMe = widget.isMe;
    final p = AppPalette.of(context);
    final body = message.body.trim();

    // One to three emoji and nothing else: shown big, like WhatsApp does.
    final jumbo = isJumboEmoji(body);

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(
          scale: _scale,
          alignment: isMe ? Alignment.bottomRight : Alignment.bottomLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.showDayBefore) _dayChip(),
              Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: GestureDetector(
                  onLongPress: widget.onLongPress,
                  child: jumbo
                      ? _jumboBubble(context, body, isMe, p)
                      : _bubble(context, body, isMe, p),
                ),
              ),
              Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  child: message.reaction == null
                      ? const SizedBox(width: 0, height: 0)
                      : Padding(
                          padding: EdgeInsets.only(
                            bottom: 4,
                            left: isMe ? 0 : 12,
                            right: isMe ? 12 : 0,
                          ),
                          child: ReactionChip(emoji: message.reaction!),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The normal bubble. It is only as wide as its content: a short "Hi" gets
  /// a small bubble, a long message fills the bubble and wraps.
  Widget _bubble(BuildContext context, String body, bool isMe, AppPalette p) {
    final bubbleColor = isMe ? p.bubbleOut : p.bubbleIn;
    final links = findLinks(body);
    final single = links.length == 1 && links.first.text == body
        ? links.first
        : null;

    final Widget content;
    if (single != null && single.isYouTube) {
      content = YoutubePreviewCard(link: single);
    } else {
      content = MessageText(
        body: body,
        links: links,
        style: TextStyle(fontSize: 15.5, height: 1.3, color: p.bubbleText),
        linkColor: p.link,
        iconColor: p.bubbleMeta,
      );
    }

    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      margin: EdgeInsets.only(
        top: 3,
        bottom: 3,
        left: isMe ? 48 : 8,
        right: isMe ? 8 : 48,
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(isMe ? 16 : 3),
          bottomRight: Radius.circular(isMe ? 3 : 16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: p.brightness == Brightness.dark ? 0.3 : 0.06,
            ),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            content,
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  clockTime(widget.message.createdAt),
                  style: TextStyle(fontSize: 11, color: p.bubbleMeta),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  MessageTicks(message: widget.message),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// One to three emoji: no bubble around them, just the big emoji and the
  /// time (with the ticks) in a small pill underneath.
  Widget _jumboBubble(
    BuildContext context,
    String body,
    bool isMe,
    AppPalette p,
  ) {
    final bubbleColor = isMe ? p.bubbleOut : p.bubbleIn;

    return Container(
      margin: EdgeInsets.only(
        top: 3,
        bottom: 3,
        left: isMe ? 48 : 8,
        right: isMe ? 8 : 48,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: isMe
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              body,
              style: const TextStyle(fontSize: 46, height: 1.15),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  clockTime(widget.message.createdAt),
                  style: TextStyle(fontSize: 11, color: p.bubbleMeta),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  MessageTicks(message: widget.message),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayChip() {
    final p = AppPalette.of(context);
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: p.card.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          dayLabel(widget.message.createdAt),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: p.sub,
          ),
        ),
      ),
    );
  }
}

/// The emoji stuck on a message. It springs in when it is added or changed,
/// then gently breathes so it is easy to notice.
class ReactionChip extends StatefulWidget {
  const ReactionChip({super.key, required this.emoji});

  final String emoji;

  @override
  State<ReactionChip> createState() => _ReactionChipState();
}

class _ReactionChipState extends State<ReactionChip>
    with TickerProviderStateMixin {
  late final AnimationController _pop;
  late final AnimationController _idle;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      value: 0,
    )..forward();
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(ReactionChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.emoji != widget.emoji) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pop, _idle]),
      builder: (context, child) {
        final pop = Curves.elasticOut.transform(_pop.value);
        final breathe = 1 + 0.07 * Curves.easeInOut.transform(_idle.value);
        return Transform.scale(
          scale: (0.2 + 0.8 * pop) * breathe,
          child: child,
        );
      },
      child: Builder(
        builder: (context) {
          final p = AppPalette.of(context);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: p.reactionBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.reactionBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(widget.emoji, style: const TextStyle(fontSize: 16)),
          );
        },
      ),
    );
  }
}

/// ✓ sent · ✓✓ grey delivered · ✓✓ blue seen
class MessageTicks extends StatelessWidget {
  const MessageTicks({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final Widget icon;
    if (message.isSeen) {
      icon = const Icon(
        Icons.done_all,
        key: ValueKey('seen'),
        size: 16,
        color: AppColors.tickBlue,
      );
    } else if (message.isDelivered) {
      icon = const Icon(
        Icons.done_all,
        key: ValueKey('delivered'),
        size: 16,
        color: AppColors.tickGrey,
      );
    } else {
      icon = const Icon(
        Icons.check,
        key: ValueKey('sent'),
        size: 16,
        color: AppColors.tickGrey,
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: icon,
    );
  }
}
