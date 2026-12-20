import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<String> saveReportFile(String filename, String contents) async {
  final File file = await _write(filename, contents.codeUnits);
  return 'Saved ${file.path}';
}

Future<String> saveReportPdf(String filename, Uint8List bytes) async {
  if (Platform.isAndroid || Platform.isIOS) {
    final File file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}$filename',
    );
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[
          XFile(file.path, mimeType: 'application/pdf', name: filename),
        ],
        subject: 'BandAr report',
        fileNameOverrides: <String>[filename],
      ),
    );
    return 'PDF report ready to save or share.';
  }
  final File file = await _write(filename, bytes);
  return 'Saved ${file.path}';
}

Future<File> _write(String filename, List<int> bytes) async {
  final String? home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  final Directory directory = home == null
      ? Directory.systemTemp
      : Directory('$home${Platform.pathSeparator}Downloads');
  if (!directory.existsSync()) {
    directory.createSync(recursive: true);
  }
  final File file = File('${directory.path}${Platform.pathSeparator}$filename');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}
