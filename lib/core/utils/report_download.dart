import 'dart:typed_data';

import 'report_download_stub.dart'
    if (dart.library.html) 'report_download_web.dart'
    if (dart.library.io) 'report_download_io.dart';

Future<String> exportReportFile(String filename, String contents) {
  return saveReportFile(filename, contents);
}

Future<String> exportReportPdf(String filename, Uint8List bytes) {
  return saveReportPdf(filename, bytes);
}
