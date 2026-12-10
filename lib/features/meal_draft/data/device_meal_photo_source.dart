import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/image/photo_processor.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

class DeviceMealPhotoSource implements MealPhotoSource {
  const new(this._picker, this._processor, this._assets);

  final ImagePicker _picker;
  final PhotoProcessor _processor;
  final AssetBundle _assets;

  static const Set<TargetPlatform> _phones = {
    TargetPlatform.android,
    TargetPlatform.iOS,
  };

  @override
  bool get hasCamera => _phones.contains(defaultTargetPlatform);

  @override
  Future<Result<MealPhoto?>> takePhoto() => _pick(ImageSource.camera);

  @override
  Future<Result<MealPhoto?>> chooseFromGallery() => _pick(ImageSource.gallery);

  Future<Result<MealPhoto?>> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source);
      return file == null ? const Ok(null) : await _clean(file);
    } on PlatformException catch (error) {
      return Err(
        error.code.contains('denied')
            ? const PhotoAccessDenied()
            : const Unexpected(),
      );
    }
  }

  Future<Result<MealPhoto?>> _clean(XFile file) async {
    return switch (await _processor.toCleanJpeg(await file.readAsBytes())) {
      Ok(:final value) => Ok(MealPhoto(value)),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<MealPhoto?> recoverLostPhoto() async {
    // Only Android closes the app this way, and only its plugin can answer.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final lost = await _picker.retrieveLostData();
    final file = lost.files?.firstOrNull;
    if (file == null) return null;
    return switch (await _clean(file)) {
      Ok(:final value) => value,
      Err() => null,
    };
  }

  @override
  Future<Result<MealPhoto>> openSample(SamplePhoto sample) async {
    final data = await _assets.load('assets/samples/${sample.name}.jpg');
    return Ok(MealPhoto(data.buffer.asUint8List(), sample: sample));
  }
}
