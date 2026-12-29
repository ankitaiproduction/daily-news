import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// What a YouTube link preview shows.
class YoutubePreview {
  const YoutubePreview({
    required this.videoId,
    required this.title,
    required this.author,
  });

  final String videoId;
  final String title;
  final String author;

  /// The picture WhatsApp-style previews use. No key, no API.
  String get thumbnailUrl => 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
}

/// Looks up a YouTube video's title with YouTube's own oEmbed endpoint - no
/// API key, no account. The answer is cached, so a video is asked about once
/// per app run.
class YoutubePreviews {
  static final Map<String, Future<YoutubePreview?>> _cache = {};

  static Future<YoutubePreview?> get(String videoId) {
    return _cache.putIfAbsent(videoId, () => _fetch(videoId));
  }

  static Future<YoutubePreview?> _fetch(String videoId) async {
    final watch = Uri.https('www.youtube.com', '/watch', {'v': videoId});
    final endpoint = Uri.https('www.youtube.com', '/oembed', {
      'url': watch.toString(),
      'format': 'json',
    });

    try {
      final res = await http
          .get(endpoint, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) {
        _cache.remove(videoId);
        return null;
      }

      final json = jsonDecode(utf8.decode(res.bodyBytes));
      if (json is! Map) {
        _cache.remove(videoId);
        return null;
      }

      final title = (json['title'] ?? '').toString().trim();
      if (title.isEmpty) {
        _cache.remove(videoId);
        return null;
      }

      return YoutubePreview(
        videoId: videoId,
        title: title,
        author: (json['author_name'] ?? '').toString().trim(),
      );
    } catch (_) {
      // Offline or blocked - the card still opens the link.
      _cache.remove(videoId);
      return null;
    }
  }
}
