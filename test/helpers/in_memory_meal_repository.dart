import 'dart:async';
import 'dart:typed_data';

import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';

/// Stands in for the database where a test is about something else.
class InMemoryMealRepository implements MealRepository {
  final _meals = <String, Meal>{};
  final _photos = <String, Uint8List>{};
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Meal>> watchDay(DateTime day) => _watch(
    (meal) =>
        meal.eatenAt.year == day.year &&
        meal.eatenAt.month == day.month &&
        meal.eatenAt.day == day.day,
  );

  @override
  Stream<List<Meal>> watchAll() => _watch((_) => true);

  Stream<List<Meal>> _watch(bool Function(Meal meal) test) async* {
    List<Meal> read() =>
        _meals.values.where(test).toList()
          ..sort((a, b) => a.eatenAt.compareTo(b.eatenAt));
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  @override
  Future<Result<Meal?>> find(String id) async => Ok(_meals[id]);

  @override
  Future<Uint8List?> photoOf(String mealId) async => _photos[mealId];

  @override
  Future<Result<void>> save(Meal meal, {Uint8List? photo}) async {
    _meals[meal.id] = meal;
    if (photo != null) _photos[meal.id] = photo;
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<DeletedMeal?>> delete(String id) async {
    final meal = _meals.remove(id);
    final photo = _photos.remove(id);
    _changes.add(null);
    return Ok(meal == null ? null : DeletedMeal(meal, photo));
  }
}
