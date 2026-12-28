import 'package:befitting_core/befitting_core.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Zmenší fotku na najviac 1 600 px a zapíše len samotný obraz: poloha, čas ani telefón v nej nezostanú.
Uint8List cleanPhoto(Uint8List bytes) {
  final photo = img.decodeImage(bytes);
  if (photo == null) throw FormatException(tr('Nečitateľná fotka'));
  final upright = img.bakeOrientation(photo);
  final longest = upright.width > upright.height ? upright.width : upright.height;
  final small = longest <= 1600
      ? upright
      : img.copyResize(
          upright,
          width: upright.width >= upright.height ? 1600 : null,
          height: upright.height > upright.width ? 1600 : null,
          interpolation: img.Interpolation.average,
        );
  small.exif = img.ExifData();
  small.iccProfile = null;
  small.textData = null;
  return img.encodeJpg(small, quality: 85);
}

/// Uloží vyčistenú fotku do priečinka appky a vráti cestu voči [dir].
Future<String> storePhoto(Directory dir, String source, String id) async {
  final clean = await compute(cleanPhoto, await File(source).readAsBytes());
  await Directory('${dir.path}/photos').create();
  final path = 'photos/$id.jpg';
  await File('${dir.path}/$path').writeAsBytes(clean, flush: true);
  return path;
}
