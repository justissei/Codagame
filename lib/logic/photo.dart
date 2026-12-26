import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

const _longestSide = 1280;

/// The bucket refuses more than 250 KB.
const _maxBytes = 200 * 1000;

const _jpeg = MethodChannel('kodelima/jpeg');

/// Lets the learner pick a photo; null when they picked none. Throws when it
/// cannot be read.
typedef PickPhoto = Future<Uint8List?> Function();

/// Replaced in tests, which have no gallery.
PickPhoto pickPhoto = _pick;

Future<Uint8List?> _pick() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    requestFullMetadata: false,
  );
  return file == null ? null : shrinkPhoto(await file.readAsBytes());
}

/// [photo] as a small JPEG, upright. Only its pixels go in, so nothing in it
/// says where or when it was taken.
Future<Uint8List> shrinkPhoto(Uint8List photo) async {
  final codec = await instantiateImageCodecWithSize(
    await ImmutableBuffer.fromUint8List(photo),
    getTargetSize: (width, height) => width >= height
        ? TargetImageSize(width: width.clamp(1, _longestSide))
        : TargetImageSize(height: height.clamp(1, _longestSide)),
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    final rgba = await image.toByteData();
    final jpeg = await _jpeg.invokeMethod<Uint8List>('encode', {
      'rgba': rgba!.buffer.asUint8List(),
      'width': image.width,
      'height': image.height,
      'maxBytes': _maxBytes,
    });
    return jpeg ?? (throw const FormatException('photo stays too large'));
  } finally {
    image.dispose();
  }
}
