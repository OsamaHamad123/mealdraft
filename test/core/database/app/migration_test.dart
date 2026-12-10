import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/core/database/app_database.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // The old versions are files made by `dart run drift_dev make-migrations`.
  final verifier = SchemaVerifier(GeneratedHelper());
  const versions = GeneratedHelper.versions;

  for (final (index, from) in versions.indexed) {
    for (final to in versions.skip(index + 1)) {
      test('an update from $from to $to gives the same tables as a new '
          'install', () async {
        final schema = await verifier.schemaAt(from);
        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, to);
        await db.close();
      });
    }
  }

  test('meals and photos of the first version survive the update', () async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    for (final row in [
      "INSERT INTO meals VALUES ('m', 'Soup', 'lunch', 1796900000, '', 'ai')",
      "INSERT INTO meal_items VALUES ('i', 'm', 0, 'Soup', '1 bowl', 180, 260)",
      "INSERT INTO meal_photos VALUES ('m', x'010203')",
    ]) {
      await old.customStatement(row);
    }
    await old.close();

    final db = AppDatabase(schema.newConnection());
    expect((await db.select(db.meals).getSingle()).name, 'Soup');
    expect((await db.select(db.mealItems).getSingle()).kcalHigh, 260);
    expect((await db.select(db.mealPhotos).getSingle()).jpeg, [1, 2, 3]);
    expect(await db.select(db.chatExchanges).get(), isEmpty);
    await db.close();
  });
}
