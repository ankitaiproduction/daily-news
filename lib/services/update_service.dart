import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/app_config.dart';

/// One published release of the app.
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.notes,
    required this.pageUrl,
    this.downloadUrl,
    this.sizeBytes = 0,
  });

  /// "1.4.0"
  final String version;

  /// What is new - the text of the release.
  final String notes;

  /// The release page. Used on iPhone, where an app cannot install itself.
  final String pageUrl;

  /// The .apk attached to the release (Android).
  final String? downloadUrl;
  final int sizeBytes;
}

class UpdateException implements Exception {
  const UpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Reads the newest release from GitHub and downloads its APK.
///
/// The build workflow publishes a release for every build: the tag is the app
/// version ("v1.4.0"), the release text is what changed, and the APK is
/// attached to it. So a new APK on GitHub is all this needs to find.
class UpdateService {
  static const String repo = 'ankitaiproduction/daily-news';

  static const MethodChannel _channel = MethodChannel('daily_news/update');

  static const Map<String, String> _headers = {
    'Accept': 'application/vnd.github+json',
    'User-Agent': 'DailyNews-Android',
  };

  /// The newest release, or null when the project has none yet.
  /// Throws when GitHub cannot be reached.
  static Future<AppUpdate?> latestRelease() async {
    final uri = Uri.parse('https://api.github.com/repos/$repo/releases/latest');
    final res = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 12));

    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw UpdateException('GitHub answered ${res.statusCode}');
    }

    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) return null;

    final tag = (json['tag_name'] ?? '').toString().trim();
    final version = tag.startsWith('v') ? tag.substring(1) : tag;
    if (version.isEmpty) return null;

    String? apk;
    var size = 0;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = (asset['name'] ?? '').toString().toLowerCase();
        if (name.endsWith('.apk')) {
          apk = (asset['browser_download_url'] ?? '').toString();
          size = int.tryParse('${asset['size']}') ?? 0;
          break;
        }
      }
    }

    return AppUpdate(
      version: version,
      notes: _cleanNotes((json['body'] ?? '').toString()),
      pageUrl: (json['html_url'] ?? '').toString(),
      downloadUrl: (apk == null || apk.isEmpty) ? null : apk,
      sizeBytes: size,
    );
  }

  /// The newest release, but only when it is newer than the app running now.
  /// Returns null when the app is up to date. Throws when offline.
  static Future<AppUpdate?> checkForUpdate() async {
    final latest = await latestRelease();
    if (latest == null) return null;
    if (!isNewer(latest.version, AppConfig.appVersion)) return null;
    return latest;
  }

  /// True when [latest] is a newer version than [current].
  static bool isNewer(String latest, String current) {
    final a = _parts(latest);
    final b = _parts(current);
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  static List<int> _parts(String version) {
    final clean = version.replaceAll(RegExp(r'[^0-9.]'), '');
    final bits = clean.split('.');
    return List.generate(
      3,
      (i) => i < bits.length ? (int.tryParse(bits[i]) ?? 0) : 0,
    );
  }

  /// Downloads the APK into the app's own folder and returns the file.
  static Future<File> downloadApk(
    AppUpdate update, {
    void Function(double progress)? onProgress,
  }) async {
    final url = update.downloadUrl;
    if (url == null) throw const UpdateException('This release has no APK.');

    final dir = Directory(await _installDir());
    if (!await dir.exists()) await dir.create(recursive: true);

    final file = File('${dir.path}/daily-news-${update.version}.apk');
    if (await file.exists()) await file.delete();

    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(url))
        ..headers.addAll(const {'User-Agent': 'DailyNews-Android'});
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw UpdateException('Download failed (${response.statusCode})');
      }

      final total = response.contentLength ?? update.sizeBytes;
      sink = file.openWrite();
      var received = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (onProgress != null && total > 0) {
          onProgress(received / total);
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      return file;
    } finally {
      try {
        await sink?.close();
      } catch (_) {
        // already closed
      }
      client.close();
    }
  }

  /// Asks Android to show the install screen for [apk].
  /// Returns 'started', or 'permission' when the person must first allow
  /// "install unknown apps" for Daily News.
  static Future<String> installApk(File apk) async {
    final result = await _channel.invokeMethod<String>(
      'install',
      {'path': apk.path},
    );
    return result ?? 'started';
  }

  static Future<String> _installDir() async {
    final path = await _channel.invokeMethod<String>('apkDir');
    if (path == null || path.isEmpty) {
      throw const UpdateException('Could not find a folder for the update.');
    }
    return path;
  }

  /// Release notes come as markdown; keep them readable as plain text.
  static String _cleanNotes(String body) {
    return body
        .replaceAll('**', '')
        .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
