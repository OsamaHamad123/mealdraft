import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';

/// Turns any picture into a small JPEG without metadata.
///
/// Only pixels are copied into the new file, so location, time and camera
/// details cannot survive. There is nothing to strip and nothing to miss.
class PhotoProcessor {
  const new({this.maxSide = 1024, this.quality = 82});

  /// A phone photo is 3 to 12 MB. Beyond this, decoding may run out of memory.
  static const int maxInputBytes = 30 * 1024 * 1024;

  /// The server refuses more. A normal photo at this size is about half.
  static const int maxOutputBytes = 600 * 1024;

  final int maxSide;
  final int quality;

  Future<Result<Uint8List>> toCleanJpeg(Uint8List source) async {
    if (source.isEmpty || source.length > maxInputBytes) {
      return const Err(PhotoRejected());
    }
    try {
      final pixels = await _readPixels(source);
      // Encoding is slow pure Dart, so it leaves the UI thread where it can.
      return Ok(await compute(_encode, pixels));
    } on Object {
      // Each platform throws its own type for a file it can't decode.
      return const Err(PhotoRejected());
    }
  }

  Future<_Pixels> _readPixels(Uint8List source) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(source);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        final scale = math.min(1, maxSide / math.max(width, height));
        return ui.TargetImageSize(
          width: math.max(1, (width * scale).round()),
          height: math.max(1, (height * scale).round()),
        );
      },
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();

    // JPEG has no transparency. Without this, a clear PNG turns black.
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
      ..drawImage(image, ui.Offset.zero, ui.Paint());
    final picture = recorder.endRecording();
    final flat = await picture.toImage(image.width, image.height);
    final bytes = await flat.toByteData();
    final pixels = (
      width: flat.width,
      height: flat.height,
      rgba: bytes!.buffer.asUint8List(),
      quality: quality,
    );
    image.dispose();
    picture.dispose();
    flat.dispose();
    return pixels;
  }
}

typedef _Pixels = ({int width, int height, Uint8List rgba, int quality});

Uint8List _encode(_Pixels pixels) {
  final image = img.Image.fromBytes(
    width: pixels.width,
    height: pixels.height,
    bytes: pixels.rgba.buffer,
    numChannels: 4,
  );
  // Only a very detailed photo needs a second, rougher pass.
  var quality = pixels.quality;
  var jpeg = img.encodeJpg(image, quality: quality);
  while (jpeg.length > PhotoProcessor.maxOutputBytes && quality > 20) {
    quality -= 15;
    jpeg = img.encodeJpg(image, quality: quality);
  }
  return jpeg;
}
