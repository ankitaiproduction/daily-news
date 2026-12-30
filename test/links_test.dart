import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msg/core/links.dart';
import 'package:msg/services/news_service.dart';

void main() {
  group('links', () {
    test('a YouTube short link is a video', () {
      final links = findLinks('https://youtu.be/aq-s7jBquj8?si=OkU1qJ6VtW2BACjN');
      expect(links.length, 1);
      expect(links.first.isYouTube, isTrue);
      expect(links.first.youtubeId, 'aq-s7jBquj8');
      expect(links.first.isSafe, isTrue);
    });

    test('watch, shorts and embed links all give the video id', () {
      expect(
        findLinks('https://www.youtube.com/watch?v=dQw4w9WgXcQ').first.youtubeId,
        'dQw4w9WgXcQ',
      );
      expect(
        findLinks('https://youtube.com/shorts/abc123XYZ').first.youtubeId,
        'abc123XYZ',
      );
      expect(
        findLinks('https://www.youtube.com/embed/dQw4w9WgXcQ').first.youtubeId,
        'dQw4w9WgXcQ',
      );
    });

    test('a normal link is safe and opens', () {
      final link = findLinks('https://www.instagram.com/p/Cx123/').first;
      expect(link.isSafe, isTrue);
      expect(link.isYouTube, isFalse);
      expect(link.url, 'https://www.instagram.com/p/Cx123/');
    });

    test('a link without a scheme gets https', () {
      final link = findLinks('www.google.com').first;
      expect(link.url, 'https://www.google.com');
      expect(link.isSafe, isTrue);
    });

    test('a link inside a sentence is found', () {
      final links = findLinks('look at https://example.com/page and tell me');
      expect(links.length, 1);
      expect(links.first.text, 'https://example.com/page');
    });

    test('a full stop after the link is not part of it', () {
      final link = findLinks('read this https://example.com/a.').first;
      expect(link.text, 'https://example.com/a');
      expect(link.url, 'https://example.com/a');
    });

    test('suspicious links are not tappable', () {
      const suspicious = [
        'http://192.168.1.1/login',
        'https://bit.ly/abc123',
        'http://free-gift.tk/claim',
        'www.google',
        'https://xn--80ak6aa92e.com',
        'https://example.zzzz',
        'http://10.0.0.1',
      ];
      for (final text in suspicious) {
        final link = classifyLink(text);
        expect(link, isNotNull, reason: text);
        expect(link!.kind, LinkKind.suspicious, reason: text);
      }
    });

    test('things that only look like links stay plain text', () {
      expect(findLinks('photo.jpg'), isEmpty);
      expect(findLinks('Hi, how are you?'), isEmpty);
      expect(findLinks('the file is report.txt'), isEmpty);
      expect(findLinks('3.5 crore'), isEmpty);
    });
  });

  group('web news json', () {
    test('reads the items the fetch script writes', () {
      final items = NewsService.parseWebJson(jsonEncode({
        'category': 'Top',
        'updatedAt': '2026-12-30T10:00:00Z',
        'items': [
          {
            'title': 'India wins the series',
            'link': 'https://example.com/a',
            'source': 'The Hindu',
            'summary': 'The last ball settled it.',
            'publishedAt': '2026-12-30T09:30:00+05:30',
          },
          {'title': '', 'link': 'https://example.com/empty'},
        ],
      }));
      expect(items.length, 1);
      expect(items.first.title, 'India wins the series');
      expect(items.first.source, 'The Hindu');
      expect(items.first.summary, 'The last ball settled it.');
      expect(items.first.publishedAt, isNotNull);
    });

    test('a broken file gives no news instead of crashing', () {
      expect(NewsService.parseWebJson('not json'), isEmpty);
      expect(NewsService.parseWebJson('{"items": "nope"}'), isEmpty);
    });

    test('the script output matches what the app reads', () {
      final file = File('build/web/news/top.json');
      if (!file.existsSync()) return; // only after a web build + fetch
      final items = NewsService.parseWebJson(file.readAsStringSync());
      expect(items, isNotEmpty);
      expect(items.first.title, isNotEmpty);
      expect(items.first.link, startsWith('http'));
    });
  });

  group('emoji', () {
    test('one to three emoji is the big emoji bubble', () {
      expect(isJumboEmoji('😀'), isTrue);
      expect(isJumboEmoji('❤️'), isTrue);
      expect(isJumboEmoji('😀😀😀'), isTrue);
      expect(emojiOnlyCount('😀'), 1);
    });

    test('four emoji or any text is a normal message', () {
      expect(isJumboEmoji('😀😀😀😀'), isFalse);
      expect(isJumboEmoji('Hi 😀'), isFalse);
      expect(isJumboEmoji('123'), isFalse);
      expect(isJumboEmoji(''), isFalse);
    });
  });
}
