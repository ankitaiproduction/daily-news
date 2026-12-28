import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:xml/xml.dart';

import '../models/news_item.dart';

class NewsCategory {
  final String label;
  final String url;
  const NewsCategory(this.label, this.url);
}

/// Free live news from India - plain RSS over HTTPS, no API key, no cost.
class NewsService {
  static const List<NewsCategory> categories = [
    NewsCategory(
      'Top',
      'https://news.google.com/rss?hl=en-IN&gl=IN&ceid=IN:en',
    ),
    NewsCategory(
      'India',
      'https://news.google.com/rss/headlines/section/topic/NATION?hl=en-IN&gl=IN&ceid=IN:en',
    ),
    NewsCategory(
      'World',
      'https://news.google.com/rss/headlines/section/topic/WORLD?hl=en-IN&gl=IN&ceid=IN:en',
    ),
    NewsCategory(
      'Business',
      'https://news.google.com/rss/headlines/section/topic/BUSINESS?hl=en-IN&gl=IN&ceid=IN:en',
    ),
    NewsCategory(
      'Tech',
      'https://news.google.com/rss/headlines/section/topic/TECHNOLOGY?hl=en-IN&gl=IN&ceid=IN:en',
    ),
    NewsCategory(
      'Sports',
      'https://news.google.com/rss/headlines/section/topic/SPORTS?hl=en-IN&gl=IN&ceid=IN:en',
    ),
    NewsCategory(
      'Hindi',
      'https://news.google.com/rss?hl=hi-IN&gl=IN&ceid=IN:hi',
    ),
  ];

  /// Used when Google News does not answer.
  static const List<String> _fallbackFeeds = [
    'https://timesofindia.indiatimes.com/rssfeedstopstories.cms',
    'https://www.thehindu.com/news/national/feeder/default.rss',
  ];

  Future<List<NewsItem>> fetch(NewsCategory category) async {
    final primary = await _tryFeed(category.url);
    if (primary.isNotEmpty) return primary;

    for (final url in _fallbackFeeds) {
      final items = await _tryFeed(url);
      if (items.isNotEmpty) return items;
    }
    return const [];
  }

  Future<List<NewsItem>> _tryFeed(String url) async {
    try {
      return await _fetchFeed(url);
    } catch (_) {
      return const [];
    }
  }

  Future<List<NewsItem>> _fetchFeed(String url) async {
    final res = await http
        .get(
          Uri.parse(url),
          headers: const {
            'User-Agent': 'Mozilla/5.0 (Linux; Android) DailyNews/1.0',
            'Accept': 'application/rss+xml, application/xml, text/xml, */*',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }

    return parseFeed(utf8.decode(res.bodyBytes));
  }

  /// Turns an RSS document into news items: de-duplicated, newest first, 60 max.
  /// Public so the parsing can be unit tested without the network.
  static List<NewsItem> parseFeed(String xmlText) {
    final doc = XmlDocument.parse(xmlText);
    final items = <NewsItem>[];
    final seenTitles = <String>{};

    for (final node in doc.findAllElements('item')) {
      var title = _text(node, 'title');
      final link = _text(node, 'link');
      if (title.isEmpty || link.isEmpty) continue;

      var source = _text(node, 'source');
      if (source.isEmpty) source = _hostName(link);

      final suffix = ' - $source';
      if (source.isNotEmpty && title.endsWith(suffix)) {
        title = title.substring(0, title.length - suffix.length);
      }
      if (!seenTitles.add(title)) continue;

      var summary = _clean(_text(node, 'description'));
      // Google News repeats the headline (and then the source) at the start
      // of the description - drop it so the card does not say it twice.
      if (summary.toLowerCase().startsWith(title.toLowerCase())) {
        summary = summary.substring(title.length).trim();
      }
      if (source.isNotEmpty &&
          summary.toLowerCase().startsWith(source.toLowerCase())) {
        summary = summary.substring(source.length).trim();
      }

      items.add(
        NewsItem(
          title: title,
          link: link,
          source: source.isEmpty ? 'Daily News' : source,
          summary: summary,
          publishedAt: _parseDate(_text(node, 'pubDate')),
        ),
      );
    }

    // Newest first. Items with no date keep the order the feed gave them.
    final indexed = items.asMap().entries.toList();
    indexed.sort((a, b) {
      final ad = a.value.publishedAt;
      final bd = b.value.publishedAt;
      if (ad != null && bd != null) return bd.compareTo(ad);
      if (ad != null) return -1;
      if (bd != null) return 1;
      return a.key.compareTo(b.key);
    });

    return indexed.map((e) => e.value).take(60).toList();
  }

  static String _text(XmlElement node, String tag) {
    final el = node.getElement(tag);
    return el?.innerText.trim() ?? '';
  }

  static String _clean(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static final DateFormat _rfc822 = DateFormat(
    'EEE, dd MMM yyyy HH:mm:ss Z',
    'en_US',
  );
  static final DateFormat _rfc822Plain = DateFormat(
    'EEE, dd MMM yyyy HH:mm:ss',
    'en_US',
  );

  /// RSS pubDate looks like "Sun, 27 Dec 2026 18:07:23 +0530" or "... GMT".
  static DateTime? _parseDate(String raw) {
    if (raw.isEmpty) return null;
    final text = raw.trim();

    try {
      return HttpDate.parse(text).toLocal();
    } catch (_) {
      // not the GMT form - try the next parser
    }

    try {
      return _rfc822.parse(text).toLocal();
    } catch (_) {
      // not the "+0530" form - try the next parser
    }

    try {
      return _rfc822Plain.parse(text).toLocal();
    } catch (_) {
      // not the no-zone form - try the next parser
    }

    return DateTime.tryParse(text)?.toLocal();
  }

  static String _hostName(String link) {
    try {
      final host = Uri.parse(link).host.replaceFirst('www.', '');
      final parts = host.split('.');
      return parts.isEmpty ? host : parts.first;
    } catch (_) {
      return '';
    }
  }
}
