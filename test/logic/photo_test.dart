import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/photo.dart';

import '../support/photo.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('kodelima/jpeg');
  Map<Object?, Object?>? sent;

  void answer(Uint8List? jpeg) => binding.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        sent = call.arguments as Map<Object?, Object?>;
        return jpeg;
      });

  tearDown(
    () =>
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  Future<Uint8List> drawing(int width, int height) async {
    final recorder = PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFF3B7DD8), BlendMode.src);
    final image = await recorder.endRecording().toImage(width, height);
    final data = await image.toByteData(format: ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  test('only bare pixels go in, and the longest side is 1280', () async {
    answer(Uint8List(3));
    for (final (photo, width, height) in [
      (testPhoto, 640, 480),
      (await drawing(2560, 1000), 1280, 500),
      (await drawing(500, 2560), 250, 1280),
    ]) {
      expect(await shrinkPhoto(photo), hasLength(3));
      expect((sent!['width'], sent!['height']), (width, height));
      expect(sent!['rgba'], hasLength(width * height * 4));
    }
  });

  test('a file that is no photo, or stays too large, is refused', () async {
    answer(null);
    await expectLater(shrinkPhoto(testPhoto), throwsFormatException);
    await expectLater(shrinkPhoto(Uint8List(20)), throwsA(anything));
  });
}
