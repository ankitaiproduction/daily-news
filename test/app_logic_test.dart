import 'package:flutter_test/flutter_test.dart';
import 'package:msg/core/utils.dart';
import 'package:msg/models/chat_message.dart';
import 'package:msg/services/news_service.dart';

ChatMessage _msg({String? deliveredAt, String? readAt, String? reaction}) {
  return ChatMessage.fromMap({
    'id': 'm1',
    'room_id': 'r1',
    'sender_id': 'u1',
    'body': 'hello',
    'created_at': DateTime.now().toUtc().toIso8601String(),
    'delivered_at': deliveredAt,
    'read_at': readAt,
    'reaction': reaction,
  });
}

void main() {
  group('tick states', () {
    test('sent only: not delivered, not seen', () {
      final m = _msg();
      expect(m.isDelivered, isFalse);
      expect(m.isSeen, isFalse);
    });

    test('delivered: delivered yes, seen no', () {
      final m = _msg(deliveredAt: DateTime.now().toUtc().toIso8601String());
      expect(m.isDelivered, isTrue);
      expect(m.isSeen, isFalse);
    });

    test('seen: both delivered and seen', () {
      final now = DateTime.now().toUtc().toIso8601String();
      final m = _msg(deliveredAt: now, readAt: now);
      expect(m.isDelivered, isTrue);
      expect(m.isSeen, isTrue);
    });
  });

  group('presence', () {
    test('online inside 40 seconds, offline after', () {
      expect(
        isOnline(DateTime.now().subtract(const Duration(seconds: 10))),
        isTrue,
      );
      expect(
        isOnline(DateTime.now().subtract(const Duration(seconds: 120))),
        isFalse,
      );
      expect(isOnline(null), isFalse);
    });

    test('last seen text for today', () {
      final text = lastSeenText(
        DateTime.now().subtract(const Duration(minutes: 5)),
      );
      expect(text, startsWith('last seen today at '));
    });

    test('online text', () {
      expect(lastSeenText(DateTime.now()), 'online');
    });
  });

  group('news feed parsing', () {
    test('parses, de-duplicates and sorts newest first', () {
      final items = NewsService.parseFeed(_sampleRss);
      expect(items.length, 3);
      expect(items.first.title, 'India wins the series');
      expect(items.first.source, 'The Hindu');
      expect(items.first.publishedAt, isNotNull);
      expect(items.first.summary, isNot(startsWith('India wins')));
      expect(items.first.summary, contains('last ball'));
      expect(items[1].title, 'Older story');
      expect(items[1].publishedAt, isNotNull);
      expect(items[2].title, 'Story with no date');
      expect(items[2].publishedAt, isNull);
    });
  });

  group('reactions', () {
    test('no reaction when the column is null or empty', () {
      expect(_msg().reaction, isNull);
      expect(_msg(reaction: '').reaction, isNull);
    });

    test('reaction emoji is read from the row', () {
      expect(_msg(reaction: '❤️').reaction, '❤️');
    });
  });

  group('labels', () {
    test('day label is Today for now', () {
      expect(dayLabel(DateTime.now()), 'Today');
    });

    test('yesterday and weekday labels', () {
      expect(
        dayLabel(DateTime.now().subtract(const Duration(days: 1))),
        'Yesterday',
      );
      const weekdays = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      expect(
        weekdays.contains(
          dayLabel(DateTime.now().subtract(const Duration(days: 3))),
        ),
        isTrue,
      );
    });

    test('time ago buckets', () {
      expect(
        timeAgo(DateTime.now().subtract(const Duration(seconds: 5))),
        'just now',
      );
      expect(
        timeAgo(DateTime.now().subtract(const Duration(minutes: 5))),
        '5 min ago',
      );
      expect(
        timeAgo(DateTime.now().subtract(const Duration(hours: 3))),
        '3 hr ago',
      );
    });
  });
}

// ---------------------------------------------------------------------------
// News feed parsing (uses the app's own parser on a small RSS sample)
// ---------------------------------------------------------------------------

const String _sampleRss = '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"><channel><title>Test feed</title>
<item>
  <title><![CDATA[India wins the series - The Hindu]]></title>
  <link>https://example.com/a</link>
  <source url="https://thehindu.com">The Hindu</source>
  <description><![CDATA[<p>India wins the series - The Hindu</p><p>The last ball settled it.</p>]]></description>
  <pubDate>Sun, 27 Dec 2026 18:07:23 +0530</pubDate>
</item>
<item>
  <title><![CDATA[Older story]]></title>
  <link>https://example.com/b</link>
  <description><![CDATA[Plain description]]></description>
  <pubDate>Sat, 26 Dec 2026 09:00:00 GMT</pubDate>
</item>
<item>
  <title><![CDATA[India wins the series - The Hindu]]></title>
  <link>https://example.com/duplicate</link>
  <source url="https://thehindu.com">The Hindu</source>
  <description><![CDATA[Duplicate of the first item]]></description>
  <pubDate>Sun, 27 Dec 2026 18:07:23 +0530</pubDate>
</item>
<item>
  <title><![CDATA[Story with no date]]></title>
  <link>https://example.com/c</link>
  <description><![CDATA[No date at all]]></description>
</item>
</channel></rss>
''';
