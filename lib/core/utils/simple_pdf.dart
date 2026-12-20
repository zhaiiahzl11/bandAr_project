import 'dart:convert';
import 'dart:typed_data';

/// Small A4 PDF writer for report text. Uses the built-in Helvetica fonts.
class SimplePdf {
  SimplePdf();

  static const double _pageWidth = 595;
  static const double _pageHeight = 842;
  static const double _margin = 40;
  static const double _bottom = 48;

  final List<StringBuffer> _pages = <StringBuffer>[StringBuffer()];
  double _y = _pageHeight - _margin;

  void heading(String text) {
    _ensure(28);
    _text(text, size: 18, bold: true);
    _y -= 10;
  }

  void subheading(String text) {
    _ensure(22);
    _y -= 6;
    _text(text, size: 13, bold: true);
    _y -= 4;
  }

  void line(String text, {bool bold = false}) {
    for (final String part in _wrap(text, bold ? 12 : 11)) {
      _ensure(16);
      _text(part, size: bold ? 12 : 11, bold: bold);
    }
  }

  void gap([double height = 8]) {
    _y -= height;
  }

  Uint8List build() {
    final List<int> objects = <int>[];
    final BytesBuilder out = BytesBuilder();
    void add(String value) => out.add(utf8.encode(value));

    add('%PDF-1.4\n');
    final int pageCount = _pages.length;
    final int catalogId = 1;
    final int pagesId = 2;
    final int fontId = 3;
    final int boldId = 4;
    int nextId = 5;

    final List<int> pageIds = <int>[];
    final List<int> contentIds = <int>[];
    for (int i = 0; i < pageCount; i++) {
      pageIds.add(nextId++);
      contentIds.add(nextId++);
    }

    final List<String> bodies = <String>[
      '<< /Type /Catalog /Pages $pagesId 0 R >>',
      '<< /Type /Pages /Kids [${pageIds.map((int id) => '$id 0 R').join(' ')}] /Count $pageCount >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>',
    ];

    for (int i = 0; i < pageCount; i++) {
      final String stream = _pages[i].toString();
      bodies.add(
        '<< /Type /Page /Parent $pagesId 0 R /MediaBox [0 0 $_pageWidth $_pageHeight] '
        '/Contents ${contentIds[i]} 0 R /Resources << /Font << /F1 $fontId 0 R /F2 $boldId 0 R >> >> >>',
      );
      bodies.add(
        '<< /Length ${utf8.encode(stream).length} >>\nstream\n$stream\nendstream',
      );
    }

    for (int i = 0; i < bodies.length; i++) {
      objects.add(out.length);
      add('${i + 1} 0 obj\n${bodies[i]}\nendobj\n');
    }

    final int xref = out.length;
    add('xref\n0 ${bodies.length + 1}\n');
    add('0000000000 65535 f \n');
    for (final int offset in objects) {
      add('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    add(
      'trailer\n<< /Size ${bodies.length + 1} /Root $catalogId 0 R >>\n'
      'startxref\n$xref\n%%EOF\n',
    );
    return out.takeBytes();
  }

  void _ensure(double height) {
    if (_y - height >= _bottom) return;
    _pages.add(StringBuffer());
    _y = _pageHeight - _margin;
  }

  void _text(String text, {required double size, required bool bold}) {
    final String font = bold ? 'F2' : 'F1';
    _pages.last.writeln(
      'BT /$font ${size.toStringAsFixed(1)} Tf $_margin ${_y.toStringAsFixed(1)} Td (${_escape(text)}) Tj ET',
    );
    _y -= size + 4;
  }

  List<String> _wrap(String text, double size) {
    final String safe = pdfSafe(text);
    final int maxChars = ((_pageWidth - (_margin * 2)) / (size * 0.5)).floor();
    if (safe.length <= maxChars) return <String>[safe];
    final List<String> lines = <String>[];
    String rest = safe;
    while (rest.length > maxChars) {
      int split = rest.lastIndexOf(' ', maxChars);
      if (split < maxChars ~/ 2) split = maxChars;
      lines.add(rest.substring(0, split).trimRight());
      rest = rest.substring(split).trimLeft();
    }
    if (rest.isNotEmpty) lines.add(rest);
    return lines;
  }

  String _escape(String text) {
    return pdfSafe(text)
        .replaceAll(r'\', r'\\')
        .replaceAll('(', r'\(')
        .replaceAll(')', r'\)');
  }
}

/// Keeps report text inside the built-in PDF fonts.
String pdfSafe(String value) {
  final StringBuffer buffer = StringBuffer();
  for (final int unit in value.runes) {
    if (unit == 0x20B1) {
      buffer.write('PHP ');
    } else if (unit >= 32 && unit <= 126) {
      buffer.writeCharCode(unit);
    } else if (unit == 0x2013 || unit == 0x2014 || unit == 0x00B7) {
      buffer.write('-');
    } else if (unit == 0x2018 || unit == 0x2019) {
      buffer.write("'");
    } else if (unit == 0x201C || unit == 0x201D) {
      buffer.write('"');
    } else {
      buffer.write('?');
    }
  }
  return buffer.toString();
}

String pdfMoney(num amount) {
  final String digits = amount.toStringAsFixed(2);
  final List<String> parts = digits.split('.');
  final String whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (Match match) => ',',
  );
  return 'PHP $whole.${parts.last}';
}
