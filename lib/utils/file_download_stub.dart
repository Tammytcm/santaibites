/// Non-web fallback: downloading files is only supported in the browser.
Future<void> downloadTextFile(String fileName, String content, {String mimeType = 'text/csv'}) async {
  throw UnsupportedError('File download is only available in the web app.');
}
