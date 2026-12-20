// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';

Future<String> saveReportFile(String filename, String contents) async {
  return _download(filename, html.Blob(<String>[contents], 'text/csv'));
}

Future<String> saveReportPdf(String filename, Uint8List bytes) async {
  return _download(filename, html.Blob(<Uint8List>[bytes], 'application/pdf'));
}

Future<String> _download(String filename, html.Blob blob) async {
  final String url = html.Url.createObjectUrlFromBlob(blob);
  final html.AnchorElement anchor = html.AnchorElement(href: url)
    ..download = filename
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
  return 'Report downloaded.';
}
