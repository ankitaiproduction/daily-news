import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:xml/xml.dart';

import '../models/news_item.dart';

class NewsCategory {
  final String label;
  final String url;

  /// Used when [url] is slow or does not answer.
  final List<String> fallbacks;

  const NewsCategory(this.label, this.url, {this.fallbacks = const []});
}

/// What one refresh produced.
class NewsFeedResult {
  const NewsFeedResult({
    required this.items,
    required this.updatedAt,
    required this.fresh,
  });

  final List<NewsItem> items;

  /// When these items were downloaded. Null when nothing was ever loaded.
  final DateTime? updatedAt;

  /// True when the items came from the network just now; false when the last
  /// good copy was handed back because the network was slow or down.
  final bool fresh;
}

/// Free live news from India - plain RSS over HTTPS, no API key, no cost.
///
/// Speed rules used here:
///   * one shared HTTP client, so the connection is reused (no new TLS
///     handshake for every refresh);
///   * every request has a short timeout;
///   * the fallback feeds are asked all at once, not one after another;
///   * the last good answer per category is kept, so switching category is
///     instant and a failed refresh never empties the screen.
class NewsService {
  static const List<NewsCategory> categories = [
    NewsCategory(
      'Top',
      'https://news.google.com/rss?hl=en-IN&gl=IN&ceid=IN:en',
      fallbacks: [
        'https://timesofindia.indiatimes.com/rssfeedstopstories.cms',
        'https://www.thehindu.com/news/national/feeder/default.rss',
        'https://feeds.feedburner.com/ndtvnews-top-stories',
      ],
    ),
    NewsCategory(
      'India',
      'https://news.google.com/rss/headlines/section/topic/NATION?hl=en-IN&gl=IN&ceid=IN:en',
      fallbacks: [
        'https://timesofindia.indiatimes.com/rssfeeds/-2128936835.cms',
        'https://www.thehindu.com/news/national/feeder/default.rss',
        'https://feeds.feedburner.com/ndtvnews-india-news',
      ],
    ),
    NewsCategory(
      'World',
      'https://news.google.com/rss/headlines/section/topic/WORLD?hl=en-IN&gl=IN&ceid=IN:en',
      fallbacks: [
        'https://timesofindia.indiatimes.com/rssfeeds/296589292.cms',
        'https://www.thehindu.com/news/international/feeder/default.rss',
        'https://feeds.feedburner.com/ndtvnews-world-news',
      ],
    ),
    NewsCategory(
      'Business',
      'https://news.google.com/rss/headlines/section/topic/BUSINESS?hl=en-IN&gl=IN&ceid=IN:en',
      fallbacks: [
        'https://timesofindia.indiatimes.com/rssfeeds/1898055.cms',
        'https://www.thehindu.com/business/feeder/default.rss',
        'https://feeds.feedburner.com/ndtvnews-business',
      ],
    ),
    NewsCategory(
      'Tech',
      'https://news.google.com/rss/headlines/section/topic/TECHNOLOGY?hl=en-IN&gl=IN&ceid=IN:en',
      fallbacks: [
        'https://timesofindia.indiatimes.com/rssfeeds/66949542.cms',
        'https://www.thehindu.com/sci-tech/feeder/default.rss',
        'https://feeds.feedburner.com/gadgets360-latest',
      ],
    ),
    NewsCategory(
      'Sports',
      'https://news.google.com/rss/headlines/section/topic/SPORTS?hl=en-IN&gl=IN&ceid=IN:en',
      fallbacks: [
        'https://timesofindia.indiatimes.com/rssfeeds/4719148.cms',
        'https://www.thehindu.com/sport/feeder/default.rss',
        'https://feeds.feedburner.com/ndtvnews-sports',
      ],
    ),
    NewsCategory(
      'Hindi',
      'https://news.google.com/rss?hl=hi-IN&gl=IN&ceid=IN:hi',
      fallbacks: [
        'https://www.amarujala.com/rss/breaking-news.xml',
        'https://navbharattimes.indiatimes.com/rssfeedsdefault.cms',
        'https://feeds.feedburner.com/ndtvkhabar-latest',
      ],
    ),
  ];

  /// How long one request may take before it is given up on.
  static const Duration _requestTimeout = Duration(seconds: 8);

  /// How long a downloaded list is reused before asking the network again.
  static const Duration _freshFor = Duration(seconds: 45);

  static final http.Client _client = http.Client();
  static final Map<String, NewsFeedResult> _cache = {};

  /// The last good list for this category, if there is one. Never touches the
  /// network, so it can be used while the screen is still building.
  static NewsFeedResult? cachedFor(NewsCategory category) =>
      _cache[category.label];

  /// Downloads the category. With [force] the cache is skipped (pull-to-refresh).
  /// Never throws: when the network is down the last good list comes back.
  Future<NewsFeedResult> fetch(
    NewsCategory category, {
    bool force = false,
  }) async {
    final cached = _cache[category.label];

    if (!force &&
        cached != null &&
        cached.items.isNotEmpty &&
        cached.updatedAt != null &&
        DateTime.now().difference(cached.updatedAt!) < _freshFor) {
      return cached;
    }

    // A browser cannot read the RSS feeds (they send no CORS header), so the
    // web build reads the copy the deploy job saved next to the app.
    final items = kIsWeb ? await _loadWeb(category) : await _load(category);
    if (items.isNotEmpty) {
      final result = NewsFeedResult(
        items: items,
        updatedAt: DateTime.now(),
        fresh: true,
      );
      _cache[category.label] = result;
      return result;
    }

    if (cached != null && cached.items.isNotEmpty) {
      return NewsFeedResult(
        items: cached.items,
        updatedAt: cached.updatedAt,
        fresh: false,
      );
    }
    return const NewsFeedResult(items: [], updatedAt: null, fresh: false);
  }

  /// The web copy of a category, saved as news/<label>.json by the deploy job.
  Future<List<NewsItem>> _loadWeb(NewsCategory category) async {
    try {
      final uri = Uri.base.resolve('news/${category.label.toLowerCase()}.json');
      final res = await _client.get(uri).timeout(_requestTimeout);
      if (res.statusCode != 200) return const [];
      return parseWebJson(utf8.decode(res.bodyBytes));
    } catch (_) {
      return const [];
    }
  }

  /// Reads the JSON that tools/fetch_news.py writes for the web build.
  /// Public so the format can be unit tested without the network.
  static List<NewsItem> parseWebJson(String jsonText) {
    final Object? json;
    try {
      json = jsonDecode(jsonText);
    } catch (_) {
      return const [];
    }
    if (json is! Map) return const [];
    final list = json['items'];
    if (list is! List) return const [];

    final items = <NewsItem>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final title = (raw['title'] ?? '').toString().trim();
      final link = (raw['link'] ?? '').toString().trim();
      if (title.isEmpty || link.isEmpty) continue;
      items.add(
        NewsItem(
          title: title,
          link: link,
          source: (raw['source'] ?? 'Daily News').toString(),
          summary: (raw['summary'] ?? '').toString(),
          publishedAt: DateTime.tryParse(
            (raw['publishedAt'] ?? '').toString(),
          )?.toLocal(),
        ),
      );
    }
    return items;
  }

  Future<List<NewsItem>> _load(NewsCategory category) async {
    final primary = await _tryFeed(category.url);
    if (primary.isNotEmpty) return primary;
    if (category.fallbacks.isEmpty) return const [];

    // Every fallback is asked at the same time; the first one to answer wins.
    return _firstNonEmpty(category.fallbacks);
  }

  /// Resolves with the first fallback that returns items, or an empty list
  /// once all of them have failed.
  Future<List<NewsItem>> _firstNonEmpty(List<String> urls) {
    final completer = Completer<List<NewsItem>>();
    var pending = urls.length;

    for (final url in urls) {
      _tryFeed(url).then((items) {
        if (completer.isCompleted) return;
        if (items.isNotEmpty) {
          completer.complete(items);
          return;
        }
        pending--;
        if (pending == 0) completer.complete(const []);
      });
    }
    return completer.future;
  }

  Future<List<NewsItem>> _tryFeed(String url) async {
    try {
      final res = await _client
          .get(
            Uri.parse(url),
            headers: const {
              'User-Agent': 'Mozilla/5.0 (Linux; Android) DailyNews/1.0',
              'Accept': 'application/rss+xml, application/xml, text/xml, */*',
            },
          )
          .timeout(_requestTimeout);

      if (res.statusCode != 200) return const [];

      return parseFeed(utf8.decode(res.bodyBytes, allowMalformed: true));
    } catch (_) {
      // Timeout, no internet, broken feed - the caller tries the next source.
      return const [];
    }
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

    // "GMT" becomes "+0000" so the same parser reads both zone forms.
    final zoned = text.endsWith(' GMT')
        ? '${text.substring(0, text.length - 4)} +0000'
        : text;

    try {
      return _rfc822.parse(zoned).toLocal();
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
