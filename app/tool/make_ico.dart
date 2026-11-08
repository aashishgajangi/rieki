// Packs ico-16.png … ico-256.png from a folder into one Windows .ico.
// Used by tool/make_icons.sh.
import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> args) {
  final dir = args[0], out = args[1];
  final images = [
    for (final s in [16, 24, 32, 48, 64, 128, 256]) img.decodePng(File('$dir/ico-$s.png').readAsBytesSync())!,
  ];
  File(out).writeAsBytesSync(img.IcoEncoder().encodeImages(images));
  stdout.writeln('wrote $out (${images.length} sizes)');
}
