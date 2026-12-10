import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/core/database/app_database.dart' show AppDatabase;
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/data/drift_meal_repository.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';

import '../../helpers/meals.dart';

void main() {
  // Each test opens its own separate database.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late DriftMealRepository meals;
  final noon = DateTime(2026, 12, 10, 12);
  final photo = Uint8List.fromList([1, 2, 3]);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    meals = DriftMealRepository(db);
  });
  tearDown(() => db.close());

  Future<Meal?> find(String id) async =>
      ((await meals.find(id)) as Ok<Meal?>).value;
  Future<int> rowsIn(String table) async =>
      (await db.customSelect('SELECT * FROM $table').get()).length;

  final full = Meal(
    id: 'm1',
    name: 'Breakfast "plate" 🍳',
    type: MealType.breakfast,
    eatenAt: noon,
    origin: MealOrigin.ai,
    note: 'Less salt',
    items: const [
      MealItem(
        id: 'z',
        name: 'Eggs',
        portion: '2',
        calories: CalorieRange(140, 180),
      ),
      MealItem(
        id: 'a',
        name: 'خبز',
        portion: '1 slice',
        calories: CalorieRange(80, 110),
      ),
    ],
  );

  test('a meal comes back exactly as saved, items in order', () async {
    await meals.save(full, photo: photo);
    expect(await find('m1'), full);
    expect(await meals.photoOf('m1'), photo);
    expect(await find('nope'), isNull);
    expect(await meals.photoOf('nope'), isNull);
  });

  test('meals survive closing the app', () async {
    final folder = Directory.systemTemp.createTempSync('mealdraft');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/test.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    await DriftMealRepository(first).save(full, photo: photo);
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    final reopened = DriftMealRepository(second);
    expect(await reopened.watchAll().first, [full]);
    expect(await reopened.photoOf('m1'), photo);
    await second.close();
  });

  test('a day starts and ends at midnight', () async {
    await meals.save(aMeal('before', at: DateTime(2026, 12, 9, 23, 59)));
    await meals.save(aMeal('late', at: DateTime(2026, 12, 10, 23, 59)));
    await meals.save(aMeal('first', at: DateTime(2026, 12, 10)));
    await meals.save(aMeal('after', at: DateTime(2026, 12, 11)));

    final day = await meals.watchDay(noon).first;
    expect(day.map((meal) => meal.id), ['first', 'late']);
  });

  test('the list updates by itself after each change', () async {
    final names = <List<String>>[];
    final subscription = meals.watchAll().listen(
      (all) => names.add([for (final meal in all) meal.name]),
    );
    await pumpEventQueue();
    await meals.save(aMeal('m', at: noon, name: 'Soup'));
    await pumpEventQueue();
    await meals.save(aMeal('m', at: noon, name: 'Stew'));
    await pumpEventQueue();
    await meals.delete('m');
    await pumpEventQueue();

    expect(names, [
      <String>[],
      ['Soup'],
      ['Stew'],
      <String>[],
    ]);
    await subscription.cancel();
  });

  test('an edit replaces the items and keeps the photo', () async {
    await meals.save(full, photo: photo);
    final edited = aMeal('m1', at: noon, name: 'Only an apple');
    await meals.save(edited);

    expect(await find('m1'), edited);
    expect(await meals.photoOf('m1'), photo);
    expect(await rowsIn('meal_items'), 1);
  });

  test('delete leaves nothing behind, and undo brings all back', () async {
    await meals.save(full, photo: photo);
    final deleted = ((await meals.delete('m1')) as Ok<DeletedMeal?>).value!;
    for (final table in ['meals', 'meal_items', 'meal_photos']) {
      expect(await rowsIn(table), 0, reason: table);
    }

    await meals.save(deleted.meal, photo: deleted.photo);
    expect(await find('m1'), full);
    expect(await meals.photoOf('m1'), photo);
    expect(await meals.delete('nope'), isA<Ok<void>>());
  });

  test('a broken save changes nothing', () async {
    await meals.save(full, photo: photo);
    const twice = MealItem(
      id: 'same',
      name: 'x',
      portion: '',
      calories: CalorieRange.zero,
    );
    final result = await meals.save(
      aMeal('m1', at: noon, name: 'Broken', items: [twice, twice]),
    );
    expect(result, isA<Err<void>>());
    expect(await find('m1'), full);
  });
}
