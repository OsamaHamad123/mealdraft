import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'import_rules.dart';

void main() {
  test('lib/ follows the import rules', () {
    final problems = <String>[];
    final importLine = RegExp("^(?:import|export) '([^']+)'", multiLine: true);

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      for (final match in importLine.allMatches(entity.readAsStringSync())) {
        final problem = importProblem(path, match.group(1)!);
        if (problem != null) {
          problems.add('$path: $problem (${match.group(1)})');
        }
      }
    }

    expect(problems, isEmpty);
  });

  // Proves the rules can fail. A check that never fails protects nothing.
  group('the rules reject', () {
    const ours = 'package:mealdraft';
    const domain = 'lib/features/journal/domain/meal.dart';
    const page = 'lib/features/journal/presentation/today_page.dart';

    for (final (name, file, import) in [
      ('Flutter in domain', domain, 'package:flutter/widgets.dart'),
      ('dart:ui in domain', domain, 'dart:ui'),
      ('data in domain', domain, '$ours/features/journal/data/x.dart'),
      ('data in presentation', page, '$ours/features/journal/data/x.dart'),
      (
        "another feature's data",
        'lib/features/chat/data/x.dart',
        '$ours/features/journal/data/x.dart',
      ),
      ('the app shell in a feature', page, '$ours/app/di.dart'),
      (
        'a feature in core',
        'lib/core/x.dart',
        '$ours/features/chat/domain/x.dart',
      ),
    ]) {
      test(name, () => expect(importProblem(file, import), isNotNull));
    }

    test("but allow another feature's domain", () {
      expect(
        importProblem(
          'lib/features/chat/presentation/x.dart',
          '$ours/features/journal/domain/meal.dart',
        ),
        isNull,
      );
    });
  });
}
