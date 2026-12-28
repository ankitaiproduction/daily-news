import 'package:supabase_flutter/supabase_flutter.dart';

/// All chat database calls. The rules (2-member limit, disappearing messages)
/// live in Postgres triggers, so they hold even if someone bypasses the app.
class ChatService {
  static SupabaseClient get _c => Supabase.instance.client;

  /// My room + partner info, or null when I am not in a room yet.
  /// Shape: {room_id, code, partner_id, partner_name, partner_last_seen}
  static Future<Map<String, dynamic>?> myRoom() async {
    final res = await _c.rpc('my_room');
    if (res is List && res.isNotEmpty) {
      return Map<String, dynamic>.from(res.first as Map);
    }
    if (res is Map) {
      return Map<String, dynamic>.from(res);
    }
    return null;
  }

  static Future<Map<String, dynamic>> createRoom() async {
    final res = await _c.rpc('create_room');
    if (res is Map) return Map<String, dynamic>.from(res);
    if (res is List && res.isNotEmpty) {
      return Map<String, dynamic>.from(res.first as Map);
    }
    throw Exception('Unexpected create_room response');
  }

  static Future<String> joinRoom(String code) async {
    final res = await _c.rpc(
      'join_room',
      params: {'p_code': code.trim().toUpperCase()},
    );
    return res.toString();
  }

  static Future<void> leaveRoom() async {
    await _c.rpc('leave_room');
  }

  static Future<void> sendMessage(String roomId, String body) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw Exception('Not signed in');
    await _c.from('messages').insert({
      'room_id': roomId,
      'sender_id': uid,
      'body': body,
    });
  }

  /// One-off read of the room's messages (the refresh button on the chat).
  static Future<List<Map<String, dynamic>>> fetchMessages(String roomId) async {
    final rows = await _c
        .from('messages')
        .select()
        .eq('room_id', roomId)
        .order('created_at', ascending: true);
    return rows;
  }

  /// Live list of messages in a room (insert / update / delete all arrive
  /// automatically - that is how old messages vanish silently).
  static Stream<List<Map<String, dynamic>>> watchMessages(String roomId) {
    return _c
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at');
  }

  /// Single tick -> double tick (grey): the other phone received it.
  static Future<void> markDelivered(List<String> ids) async {
    if (ids.isEmpty) return;
    await _c
        .from('messages')
        .update({'delivered_at': DateTime.now().toUtc().toIso8601String()})
        .inFilter('id', ids);
  }

  /// Double tick (blue): the other person opened the chat and saw it.
  static Future<void> markRead(List<String> ids) async {
    if (ids.isEmpty) return;
    await _c
        .from('messages')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .inFilter('id', ids);
  }

  /// Attach one emoji to a message (pass null to remove it).
  static Future<void> setReaction(String messageId, String? emoji) async {
    await _c.rpc(
      'set_reaction',
      params: {'p_message': messageId, 'p_emoji': emoji},
    );
  }

  /// Manual delete (long-press a message -> Delete message).
  static Future<void> deleteMessage(String messageId) async {
    await _c.rpc('delete_message', params: {'p_message': messageId});
  }

  /// Turns a database error into a sentence a person can read.
  /// Never shows the raw error: no links, no server or function names.
  static String friendlyError(Object error) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('room_full')) return 'That room already has 2 members.';
    if (raw.contains('room_not_found')) return 'No room found with that code.';
    if (raw.contains('already_in_room')) return 'You are already in a room.';
    return 'Check your internet connection and try again.';
  }
}
