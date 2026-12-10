import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/image/photo_processor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const processor = PhotoProcessor();

  Future<Uint8List> clean(Uint8List source) async =>
      (await processor.toCleanJpeg(source) as Ok<Uint8List>).value;

  /// Left half red, right half blue, so a wrong rotation is visible.
  img.Image twoColours(int width, int height) {
    final image = img.Image(width: width, height: height);
    for (final pixel in image) {
      pixel.x < width / 2 ? pixel.setRgb(220, 0, 0) : pixel.setRgb(0, 0, 220);
    }
    return image;
  }

  test('location and camera details are gone', () async {
    final photo = twoColours(400, 300);
    photo.exif.imageIfd['Make'] = 'SecretCam';
    photo.exif.gpsIfd.setGpsLocation(latitude: 30.04, longitude: 31.23);
    final source = img.encodeJpg(photo);
    // Prove that the input really has what we claim to remove.
    expect(latin1.decode(source), contains('SecretCam'));
    expect(img.decodeJpg(source)!.exif.gpsIfd.gpsLatitude, isNotNull);

    final result = await clean(source);
    expect(latin1.decode(result), isNot(contains('SecretCam')));
    expect(latin1.decode(result), isNot(contains('Exif')));
  });

  test('a large photo is made smaller and keeps its shape', () async {
    final result = img.decodeJpg(
      await clean(img.encodeJpg(twoColours(3000, 2000))),
    )!;
    expect(result.width, 1024);
    expect(result.height, 683);
  });

  test('even a very detailed photo fits the upload limit', () async {
    final random = Random(1);
    final noise = img.Image(width: 1024, height: 1024);
    for (final pixel in noise) {
      pixel.setRgb(
        random.nextInt(256),
        random.nextInt(256),
        random.nextInt(256),
      );
    }
    final result = await clean(img.encodeJpg(noise));
    expect(result.length, lessThanOrEqualTo(PhotoProcessor.maxOutputBytes));
  });

  test('a small photo is not enlarged', () async {
    final result = img.decodeJpg(
      await clean(img.encodeJpg(twoColours(300, 200))),
    )!;
    expect((result.width, result.height), (300, 200));
  });

  test('a photo taken sideways is turned upright', () async {
    final photo = twoColours(400, 200);
    // 6 means: turn 90 degrees clockwise to view.
    photo.exif.imageIfd.orientation = 6;
    final result = img.decodeJpg(await clean(img.encodeJpg(photo)))!;
    expect((result.width, result.height), (200, 400));
    expect(result.getPixel(100, 20).r, greaterThan(180));
    expect(result.getPixel(100, 380).b, greaterThan(180));
  });

  test('a transparent picture gets a white background', () async {
    final clear = img.Image(width: 20, height: 20, numChannels: 4);
    final result = img.decodeJpg(await clean(img.encodePng(clear)))!;
    expect(result.getPixel(10, 10).r, greaterThan(250));
  });

  test('files that are not pictures are rejected', () async {
    for (final bad in [
      Uint8List(0),
      utf8.encode('this is not a photo'),
      Uint8List(PhotoProcessor.maxInputBytes + 1),
    ]) {
      final result = await processor.toCleanJpeg(bad);
      expect((result as Err).failure, isA<PhotoRejected>());
    }
  });
}
