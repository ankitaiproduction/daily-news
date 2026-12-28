import '../core/utils.dart';

class ChatMessage {
  final String id;
  final String roomId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;

  /// One emoji attached to the message (null = no reaction).
  final String? reaction;

  const ChatMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.deliveredAt,
    this.readAt,
    this.reaction,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> m) {
    return ChatMessage(
      id: m['id'].toString(),
      roomId: m['room_id'].toString(),
      senderId: m['sender_id'].toString(),
      body: (m['body'] ?? '').toString(),
      createdAt: parseTime(m['created_at']) ?? DateTime.now(),
      deliveredAt: parseTime(m['delivered_at']),
      readAt: parseTime(m['read_at']),
      reaction: (m['reaction'] == null || m['reaction'].toString().isEmpty)
          ? null
          : m['reaction'].toString(),
    );
  }

  /// ✓ sent  |  ✓✓ grey delivered  |  ✓✓ blue seen
  bool get isSent => true;
  bool get isDelivered => deliveredAt != null;
  bool get isSeen => readAt != null;
}
