import 'dart:typed_data';

// Isi struk sebagai daftar baris, lalu diubah ke HTML (dialog cetak Android)
// atau ESC/POS (printer thermal Bluetooth / RawBT). Padanan `lib/escpos.ts`.

sealed class ReceiptLine {
  const ReceiptLine();
}

class TextLine extends ReceiptLine {
  const TextLine(
    this.text, {
    this.center = false,
    this.bold = false,
    this.big = false,
  });
  final String text;
  final bool center;
  final bool bold;
  final bool big;
}

class RowLine extends ReceiptLine {
  const RowLine(this.left, this.right, {this.bold = false});
  final String left;
  final String right;
  final bool bold;
}

class HrLine extends ReceiptLine {
  const HrLine();
}

class GapLine extends ReceiptLine {
  const GapLine();
}

/// Jumlah karakter font standar per baris ([paper] 58 atau 80 mm).
int columnsFor(int paper) => paper == 58 ? 32 : 48;

const _accents = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i',
  'ï': 'i', 'ñ': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c', 'ý': 'y', 'ÿ': 'y',
};

/// Printer thermal murah hanya pasti punya ASCII.
String toAscii(String s) {
  final out = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final lower = _accents[c.toLowerCase()];
    if (r >= 0x20 && r <= 0x7e) {
      out.write(c);
    } else if (lower != null) {
      out.write(c == c.toLowerCase() ? lower : lower.toUpperCase());
    } else if ('·•–—'.contains(c)) {
      out.write('-');
    } else if (c == '×') {
      out.write('x');
    } else if ('‘’'.contains(c)) {
      out.write("'");
    } else if ('“”'.contains(c)) {
      out.write('"');
    } else if (c.trim().isEmpty) {
      out.write(' ');
    }
  }
  return out.toString();
}

/// Potong per kata; kata yang lebih panjang dari baris dipotong paksa.
List<String> wrap(String text, int width) {
  final out = <String>[];
  var line = '';
  for (var word in text.split(' ').where((w) => w.isNotEmpty)) {
    if (line.isNotEmpty && line.length + 1 + word.length > width) {
      out.add(line);
      line = '';
    }
    while (word.length > width) {
      out.add(word.substring(0, width));
      word = word.substring(width);
    }
    line = line.isEmpty ? word : '$line $word';
  }
  if (line.isNotEmpty) out.add(line);
  return out;
}

/// Kiri & kanan satu baris bila muat; bila tidak, nilai turun ke baris baru.
List<String> layoutRow(String left, String right, int width) =>
    left.length + 1 + right.length <= width
    ? [left + right.padLeft(width - left.length)]
    : [
        ...wrap(left, width),
        for (final l in wrap(right, width)) l.padLeft(width),
      ];

Uint8List toEscPos(List<ReceiptLine> lines, int paper) {
  final cols = columnsFor(paper);
  final b = BytesBuilder()..add([0x1b, 0x40]);
  void print(String s) => b
    ..add(s.codeUnits)
    ..addByte(0x0a);
  void styled(
    List<String> rows, {
    bool center = false,
    bool bold = false,
    bool big = false,
  }) {
    b
      ..add([0x1b, 0x61, if (center) 1 else 0])
      ..add([0x1b, 0x45, if (bold) 1 else 0])
      ..add([0x1d, 0x21, if (big) 0x11 else 0]);
    rows.forEach(print);
    b.add([0x1d, 0x21, 0, 0x1b, 0x45, 0, 0x1b, 0x61, 0]);
  }

  for (final l in lines) {
    switch (l) {
      case HrLine():
        print('-' * cols);
      case GapLine():
        print('');
      case TextLine():
        styled(
          wrap(toAscii(l.text), l.big ? cols ~/ 2 : cols),
          center: l.center,
          bold: l.bold,
          big: l.big,
        );
      case RowLine():
        styled(
          layoutRow(toAscii(l.left), toAscii(l.right), cols),
          bold: l.bold,
        );
    }
  }
  b.add([0x1b, 0x64, 4]);
  // Printer 58 mm umumnya tanpa pemotong; perintah potong bisa tercetak
  // sebagai huruf acak.
  if (paper == 80) b.add([0x1d, 0x56, 0x42, 0]);
  return b.toBytes();
}

String escapeHtml(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String toHtml(List<ReceiptLine> lines, int paper) {
  final body = lines.map(
    (l) => switch (l) {
      HrLine() => '<hr>',
      GapLine() => '<div style="height:8px"></div>',
      RowLine() =>
        '<div class="r${l.bold ? ' b' : ''}"><span>${escapeHtml(l.left)}</span><span>${escapeHtml(l.right)}</span></div>',
      TextLine() =>
        '<div class="${[if (l.center) 'c', if (l.bold) 'b', if (l.big) 'h'].join(' ')}">${escapeHtml(l.text)}</div>',
    },
  );
  final (width, font) = paper == 58 ? (50, 10) : (72, 11);
  return '''
<!doctype html><html><head><meta charset="utf-8"><style>
@page { size: ${paper}mm auto; margin: 4mm; }
* { box-sizing: border-box; }
body { margin: 0; width: ${width}mm; font: ${font}px/1.35 monospace; color: #000; }
.c { text-align: center; } .b { font-weight: 700; } .h { font-size: 15px; }
.r { display: flex; flex-wrap: wrap; justify-content: space-between; column-gap: 8px; }
.r span:last-child { margin-left: auto; text-align: right; }
hr { border: 0; border-top: 1px dashed #000; margin: 6px 0; }
</style></head><body>${body.join()}</body></html>''';
}
