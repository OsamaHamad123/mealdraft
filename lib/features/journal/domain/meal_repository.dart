import 'dart:typed_data';

import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';

abstract interface class MealRepository {
  /// Emits the meals of [day] now and after every change, earliest first.
  Stream<List<Meal>> watchDay(DateTime day);

  /// Emits every meal now and after every change, earliest first.
  Stream<List<Meal>> watchAll();

  /// Null when there is no such meal.
  Future<Result<Meal?>> find(String id);

  /// Photos are read one by one, so lists stay light.
  Future<Uint8List?> photoOf(String mealId);

  /// Adds the meal, or replaces the one with the same id. Without a [photo]
  /// the saved one stays.
  Future<Result<void>> save(Meal meal, {Uint8List? photo});

  /// Gives back what was deleted, so it can be saved again on undo. Null
  /// when the meal was already gone.
  Future<Result<DeletedMeal?>> delete(String id);
}

class DeletedMeal {
  const new(this.meal, this.photo);

  final Meal meal;
  final Uint8List? photo;
}
