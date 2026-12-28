import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/chat_message.dart';

/// WhatsApp-style bubble: green on the right (me), white on the left.
/// Inside: text, time, and the tick state
///   ✓   sent  |  ✓✓ grey = delivered  |  ✓✓ blue = seen
/// Long-press opens the reaction + delete menu (see ChatScreen).
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.showDayBefore = false,
    this.onLongPress,
  });

  final ChatMessage message;
  final bool isMe;
  final bool showDayBefore;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isMe ? AppColors.sentBubble : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDayBefore) _dayChip(context),
        Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: GestureDetector(
            onLongPress: onLongPress,
            child: Container(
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
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SelectableText(
                      message.body,
                      style: const TextStyle(
                        fontSize: 15.5,
                        height: 1.3,
                        color: Color(0xFF111B21),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        clockTime(message.createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        MessageTicks(message: message),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (message.reaction != null)
          Align(
            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: EdgeInsets.only(
                top: 0,
                bottom: 4,
                left: isMe ? 0 : 12,
                right: isMe ? 12 : 0,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD7DDE5)),
              ),
              child: Text(
                message.reaction!,
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ),
      ],
    );
  }

  Widget _dayChip(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          dayLabel(message.createdAt),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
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
    if (message.isSeen) {
      return const Icon(Icons.done_all, size: 16, color: AppColors.tickBlue);
    }
    if (message.isDelivered) {
      return const Icon(Icons.done_all, size: 16, color: AppColors.tickGrey);
    }
    return const Icon(Icons.check, size: 16, color: AppColors.tickGrey);
  }
}
