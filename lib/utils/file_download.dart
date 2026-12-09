// Chooses the web implementation when running in a browser and a stub
// otherwise (so unit tests can run on the Dart VM).
export 'file_download_stub.dart' if (dart.library.js_interop) 'file_download_web.dart';
