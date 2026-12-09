import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Saves [content] as a file in the browser's Downloads folder.
Future<void> downloadTextFile(String fileName, String content, {String mimeType = 'text/csv'}) async {
  final blob = web.Blob([content.toJS].toJS, web.BlobPropertyBag(type: '$mimeType;charset=utf-8'));
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body!.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}
