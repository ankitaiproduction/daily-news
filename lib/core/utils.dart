import 'package:intl/intl.dart';

/// "just now", "5 min ago", "2 hr ago", "3 d ago", "12 Dec"
String timeAgo(DateTime? time) {
  if (time == null) return '';
  final diff = DateTime.now().difference(time);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return DateFormat('d MMM').format(time);
}

String clockTime(DateTime time) => DateFormat('h:mm a').format(time);

/// Online while the partner's heartbeat is younger than 40 seconds
/// (the app sends a heartbeat every 20 seconds while it is open).
bool isOnline(DateTime? lastSeen) {
  if (lastSeen == null) return false;
  return DateTime.now().difference(lastSeen).inSeconds <= 40;
}

String lastSeenText(DateTime? lastSeen) {
  if (lastSeen == null) return 'offline';
  if (isOnline(lastSeen)) return 'online';
  final now = DateTime.now();
  final day = DateTime(lastSeen.year, lastSeen.month, lastSeen.day);
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(day).inDays;
  final t = DateFormat('h:mm a').format(lastSeen);
  if (days == 0) return 'last seen today at $t';
  if (days == 1) return 'last seen yesterday at $t';
  return 'last seen ${DateFormat('d MMM').format(lastSeen)} at $t';
}

String dayLabel(DateTime time) {
  final now = DateTime.now();
  final day = DateTime(time.year, time.month, time.day);
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(day).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  if (days > 1 && days < 7) return DateFormat('EEEE').format(time);
  return DateFormat('d MMM y').format(time);
}

DateTime? parseTime(dynamic value) {
  if (value == null) return null;
  final raw = value.toString();
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}
