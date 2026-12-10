import 'package:drift/drift.dart';
import 'package:mealdraft/core/database/app_database.dart' hide Meal, MealItem;
import 'package:mealdraft/core/database/app_database.dart' as rows;
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';

class DriftMealRepository implements MealRepository {
  const new(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Meal>> watchDay(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    // Not 24 hours later: a day with a clock change is longer or shorter.
    final end = DateTime(day.year, day.month, day.day + 1);
    return _select(
      _db.meals.eatenAt.isBiggerOrEqualValue(start) &
          _db.meals.eatenAt.isSmallerThanValue(end),
    ).watch().map(_toMeals);
  }

  @override
  Stream<List<Meal>> watchAll() => _select().watch().map(_toMeals);

  @override
  Future<Result<Meal?>> find(String id) => _guard(() => _find(id));

  Future<Meal?> _find(String id) async {
    final found = await _select(_db.meals.id.equals(id)).get();
    return _toMeals(found).firstOrNull;
  }

  @override
  Future<Uint8List?> photoOf(String mealId) async {
    final query = _db.select(_db.mealPhotos)
      ..where((photo) => photo.mealId.equals(mealId));
    return (await query.getSingleOrNull())?.jpeg;
  }

  @override
  Future<Result<void>> save(Meal meal, {Uint8List? photo}) {
    // One transaction: never a meal without its items.
    return _guard(
      () => _db.transaction(() async {
        // An update, not a replace, because a replace would delete the photo.
        await _db
            .into(_db.meals)
            .insertOnConflictUpdate(
              MealsCompanion.insert(
                id: meal.id,
                name: meal.name,
                type: meal.type.name,
                eatenAt: meal.eatenAt,
                note: meal.note,
                origin: meal.origin.name,
              ),
            );
        await (_db.delete(
          _db.mealItems,
        )..where((item) => item.mealId.equals(meal.id))).go();
        await _db.batch(
          (batch) => batch.insertAll(_db.mealItems, [
            for (final (position, item) in meal.items.indexed)
              MealItemsCompanion.insert(
                id: item.id,
                mealId: meal.id,
                position: position,
                name: item.name,
                portion: item.portion,
                kcalLow: item.calories.low,
                kcalHigh: item.calories.high,
              ),
          ]),
        );
        if (photo == null) return;
        await _db
            .into(_db.mealPhotos)
            .insertOnConflictUpdate(
              MealPhotosCompanion.insert(mealId: meal.id, jpeg: photo),
            );
      }),
    );
  }

  @override
  Future<Result<DeletedMeal?>> delete(String id) {
    return _guard(
      () => _db.transaction(() async {
        final meal = await _find(id);
        if (meal == null) return null;
        final photo = await photoOf(id);
        // The items and the photo go with it.
        await (_db.delete(_db.meals)..where((meal) => meal.id.equals(id))).go();
        return DeletedMeal(meal, photo);
      }),
    );
  }

  JoinedSelectStatement<HasResultSet, dynamic> _select([
    Expression<bool>? filter,
  ]) {
    final query =
        _db.select(_db.meals).join([
          leftOuterJoin(
            _db.mealItems,
            _db.mealItems.mealId.equalsExp(_db.meals.id),
          ),
        ])..orderBy([
          OrderingTerm.asc(_db.meals.eatenAt),
          // Two meals at the same minute must not mix or jump around.
          OrderingTerm.asc(_db.meals.id),
          OrderingTerm.asc(_db.mealItems.position),
        ]);
    if (filter != null) query.where(filter);
    return query;
  }

  /// One row per item becomes one meal with a list of items.
  List<Meal> _toMeals(List<TypedResult> joined) {
    final meals = <String, (rows.Meal, List<MealItem>)>{};
    for (final row in joined) {
      final meal = row.readTable(_db.meals);
      final (_, items) = meals[meal.id] ??= (meal, []);
      if (row.readTableOrNull(_db.mealItems) case final item?) {
        items.add(
          MealItem(
            id: item.id,
            name: item.name,
            portion: item.portion,
            calories: CalorieRange(item.kcalLow, item.kcalHigh),
          ),
        );
      }
    }
    return [
      for (final (meal, items) in meals.values)
        Meal(
          id: meal.id,
          name: meal.name,
          type: MealType.values.byName(meal.type),
          eatenAt: meal.eatenAt,
          note: meal.note,
          origin: MealOrigin.values.byName(meal.origin),
          items: items,
        ),
    ];
  }

  Future<Result<T>> _guard<T>(Future<T> Function() work) async {
    try {
      return Ok(await work());
    } on Exception {
      return const Err(Unexpected());
    }
  }
}
