// Regenerate the launcher artwork with flutter test tool/icons.dart.
import 'dart:io';
import 'dart:ui';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/app/theme.dart';
import 'package:aegis_vault/features/access.dart';

Future<Uint8List> paintIcon(int width) async {
  final rec = PictureRecorder();
  final canvas = Canvas(rec);
  canvas.scale(width / 256);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 256, 256),
      const Radius.circular(54),
    ),
    Paint()..color = ink,
  );
  canvas.translate(26, 26);
  const Dial().paint(canvas, const Size.square(204));
  final img = await rec.endRecording().toImage(width, width);
  final data = await img.toByteData(format: ImageByteFormat.png);
  img.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('render launcher images', () async {
    for (final e in {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      await File('android/app/src/main/res/mipmap-${e.key}/ic_launcher.png')
          .writeAsBytes(await paintIcon(e.value));
    }
    final widths = [16, 24, 32, 48, 64, 128, 256];
    final dir = ByteData(6 + widths.length * 16);
    dir.setUint16(2, 1, Endian.little);
    dir.setUint16(4, widths.length, Endian.little);
    final images = BytesBuilder();
    for (var i = 0; i < widths.length; i++) {
      final w = widths[i], off = 6 + i * 16;
      final data = await paintIcon(w);
      dir.setUint8(off, w % 256);
      dir.setUint8(off + 1, w % 256);
      dir.setUint16(off + 4, 1, Endian.little);
      dir.setUint16(off + 6, 32, Endian.little);
      dir.setUint32(off + 8, data.length, Endian.little);
      dir.setUint32(off + 12, dir.lengthInBytes + images.length, Endian.little);
      images.add(data);
    }
    await File('windows/runner/resources/app_icon.ico')
        .writeAsBytes([...dir.buffer.asUint8List(), ...images.takeBytes()]);
  });
}
