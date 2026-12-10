import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

/// Asks the real AI through our server.
class RemoteMealAnalyzer implements MealAnalyzer {
  const new(this._api);

  final ApiClient _api;

  @override
  bool get sendsPhotos => true;

  @override
  Future<Result<MealAnalysis>> analyze(MealPhoto photo) async {
    final result = await _api.postJpeg('/v1/analyze', photo.jpeg);
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final json):
        final analysis = _read(json);
        return analysis == null ? const Err(Unexpected()) : Ok(analysis);
    }
  }

  /// Null when the answer is not in the agreed format (see contracts/).
  static MealAnalysis? _read(Json json) => switch (json) {
    {
      'result': 'meal',
      'meal': {'name': final String name, 'items': final List<dynamic> list},
    } =>
      switch (list.map(_readItem).nonNulls.toList()) {
        final items when items.isNotEmpty && items.length == list.length =>
          MealFound(SuggestedMeal(name: name, items: items), isSample: false),
        _ => null,
      },
    {'result': 'not_food'} => const NotFood(),
    {'result': 'unclear'} => const PhotoUnclear(),
    _ => null,
  };

  static SuggestedItem? _readItem(dynamic json) => switch (json) {
    {
      'name': final String name,
      'portion': final String portion,
      'kcalLow': final int low,
      'kcalHigh': final int high,
      'doubt': final String? doubt,
    } =>
      SuggestedItem(
        name: name,
        portion: portion,
        calories: CalorieRange(low, high),
        doubt: doubt,
      ),
    _ => null,
  };
}
