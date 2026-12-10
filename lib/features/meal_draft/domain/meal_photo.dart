import 'dart:typed_data';

import 'package:mealdraft/core/error/result.dart';

/// Photos shipped with the app, so anyone can try it without a meal nearby.
enum SamplePhoto { breakfast, curry, spaghetti, earbuds }

/// A photo that is ready to send: small, JPEG, and without metadata.
class MealPhoto {
  const new(this.jpeg, {this.sample});

  final Uint8List jpeg;

  /// Set when this is one of our own photos.
  final SamplePhoto? sample;
}

abstract interface class MealPhotoSource {
  /// False where there is no camera to open, such as a desktop browser.
  bool get hasCamera;

  /// These return null when the user closes the camera or gallery.
  Future<Result<MealPhoto?>> takePhoto();
  Future<Result<MealPhoto?>> chooseFromGallery();

  /// Android may close the app while the camera is open. This returns the
  /// photo that was taken, if any.
  Future<MealPhoto?> recoverLostPhoto();

  Future<Result<MealPhoto>> openSample(SamplePhoto sample);
}
