import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@TableIndex(name: 'meals_by_time', columns: {#eatenAt})
class Meals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// The name of a `MealType`. Never rename one without a migration.
  TextColumn get type => text()();
  DateTimeColumn get eatenAt => dateTime()();
  TextColumn get note => text()();

  /// The name of a `MealOrigin`.
  TextColumn get origin => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'meal_items_by_meal', columns: {#mealId})
class MealItems extends Table {
  TextColumn get id => text()();
  TextColumn get mealId =>
      text().references(Meals, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get name => text()();
  TextColumn get portion => text()();
  IntColumn get kcalLow => integer()();
  IntColumn get kcalHigh => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Apart from [Meals], so a list of meals never reads pictures.
class MealPhotos extends Table {
  TextColumn get mealId =>
      text().references(Meals, #id, onDelete: KeyAction.cascade)();
  BlobColumn get jpeg => blob()();

  @override
  Set<Column> get primaryKey => {mealId};
}

@DriftDatabase(tables: [Meals, MealItems, MealPhotos])
class AppDatabase extends _$AppDatabase {
  new(super.e);

  /// A file on phones. In a browser, storage that belongs to this website.
  factory open() => AppDatabase(
    driftDatabase(
      name: 'mealdraft',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    ),
  );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // SQLite ignores foreign keys unless asked, and then a deleted meal
    // would leave its photo behind.
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
