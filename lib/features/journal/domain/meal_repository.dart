import 'dart:typed_data';

import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';

abstract interface class MealRepository {
  /// Emits the meals of [day] now and after every change, earliest first.
  Stream<List<Meal>> watchDay(DateTime day);

  /// Photos are read one by one, so lists stay light.
  Future<Uint8List?> photoOf(String mealId);

  Future<Result<void>> save(Meal meal, {Uint8List? photo});
}
