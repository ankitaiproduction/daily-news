// Picks the Android installer (dart:io + MethodChannel) or the web stub.
export 'update_installer_stub.dart'
    if (dart.library.io) 'update_installer_io.dart';
