import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'update_service.dart';

/// The Android half of the in-app update: saves the APK in the app's own
/// folder and hands it to Android's install screen.
///
/// Kept apart from [UpdateService] so the web build never touches dart:io.
class UpdateInstaller {
  static const MethodChannel _channel = MethodChannel('daily_news/update');

  static bool get supported => true;

  /// Downloads the APK and returns the path of the saved file.
  static Future<String> download(
    String url, {
    required String version,
    int expectedSize = 0,
    void Function(double progress)? onProgress,
  }) async {
    final dir = Directory(await _installDir());
    if (!await dir.exists()) await dir.create(recursive: true);

    final file = File('${dir.path}/daily-news-$version.apk');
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

      final total = response.contentLength ?? expectedSize;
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
      return file.path;
    } finally {
      try {
        await sink?.close();
      } catch (_) {
        // already closed
      }
      client.close();
    }
  }

  /// Asks Android to show the install screen for [path].
  /// Returns 'started', or 'permission' when the person must first allow
  /// "install unknown apps" for Daily News.
  static Future<String> install(String path) async {
    final result = await _channel.invokeMethod<String>(
      'install',
      {'path': path},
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
}
