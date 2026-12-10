import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

/// Uses the real AI, and the saved answers when it fails on one of our own
/// photos. A visitor can then always see a draft, marked as a sample.
class SampleBackupAnalyzer implements MealAnalyzer {
  const new(this._live, this._samples);

  final MealAnalyzer _live;
  final MealAnalyzer _samples;

  @override
  bool get sendsPhotos => _live.sendsPhotos;

  @override
  Future<Result<MealAnalysis>> analyze(MealPhoto photo) async {
    final result = await _live.analyze(photo);
    // The user's own photo keeps its honest error.
    if (result is Err && photo.sample != null) {
      return await _samples.analyze(photo);
    }
    return result;
  }
}
