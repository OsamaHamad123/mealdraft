import 'dart:async';
import 'dart:typed_data';

import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';

/// Keeps meals until the app closes. Replaced by the database in feature 4.
class InMemoryMealRepository implements MealRepository {
  final _meals = <String, Meal>{};
  final _photos = <String, Uint8List>{};
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Meal>> watchDay(DateTime day) async* {
    yield _mealsOf(day);
    yield* _changes.stream.map((_) => _mealsOf(day));
  }

  List<Meal> _mealsOf(DateTime day) {
    bool sameDay(DateTime other) =>
        other.year == day.year &&
        other.month == day.month &&
        other.day == day.day;
    return _meals.values.where((meal) => sameDay(meal.eatenAt)).toList()
      ..sort((a, b) => a.eatenAt.compareTo(b.eatenAt));
  }

  @override
  Future<Uint8List?> photoOf(String mealId) async => _photos[mealId];

  @override
  Future<Result<void>> save(Meal meal, {Uint8List? photo}) async {
    _meals[meal.id] = meal;
    if (photo != null) _photos[meal.id] = photo;
    _changes.add(null);
    return const Ok(null);
  }
}
