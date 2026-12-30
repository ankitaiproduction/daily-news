import 'update_service.dart';

/// The web build has no APK to install - the page is always the newest version.
/// Same API as the Android version so the app code compiles everywhere.
class UpdateInstaller {
  static bool get supported => false;

  static Future<String> download(
    String url, {
    required String version,
    int expectedSize = 0,
    void Function(double progress)? onProgress,
  }) async {
    throw const UpdateException('Updates are installed from the browser.');
  }

  static Future<String> install(String path) async {
    throw const UpdateException('Updates are installed from the browser.');
  }
}
