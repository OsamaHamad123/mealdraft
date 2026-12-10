import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/router.dart';

import '../../helpers/fakes.dart';
import '../../helpers/meals.dart';
import '../../helpers/pump_app.dart';

void main() {
  late RecordingMealRepository meals;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1, 19);

  setUp(() async {
    meals = RecordingMealRepository();
    await meals.save(aMeal('a', at: today, name: 'Porridge'));
    await meals.save(
      aMeal('b', at: yesterday, name: 'Lentil soup'),
      photo: onePixel,
    );
    await meals.save(aMeal('c', at: DateTime(2024, 2, 29), name: 'Old cake'));
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('days have clear names', (tester) async {
    await tester.pumpMealdraft(meals: meals, location: AppRoutes.history);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Thursday, February 29, 2024'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Porridge')).dy,
      lessThan(tester.getTopLeft(find.text('Lentil soup')).dy),
    );
  });

  testWidgets('a meal can be opened and changed', (tester) async {
    await tester.pumpMealdraft(meals: meals, location: AppRoutes.history);
    await tap(tester, find.text('Lentil soup'));
    expect(find.text('Edit meal'), findsOneWidget);
    expect(find.bySemanticsLabel('Your photo'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Meal'),
      'Tomato soup',
    );
    await tap(tester, find.text('Save changes'));
    expect(find.text('Changes saved'), findsOneWidget);
    expect(find.text('Tomato soup'), findsOneWidget);
    expect(find.text('Lentil soup'), findsNothing);
    expect(await meals.photoOf('b'), onePixel);
  });

  testWidgets('a deleted meal can be brought back with its photo', (
    tester,
  ) async {
    await tester.pumpMealdraft(meals: meals, location: AppRoutes.history);
    await tap(tester, find.text('Lentil soup'));
    await tap(tester, find.byTooltip('Delete this meal'));
    expect(find.text('Deleted Lentil soup'), findsOneWidget);
    expect(find.text('Yesterday'), findsNothing);

    await tap(tester, find.text('Undo'));
    expect(find.text('Lentil soup'), findsOneWidget);
    expect(await meals.photoOf('b'), onePixel);
  });

  testWidgets('the undo message leaves by itself', (tester) async {
    await tester.pumpMealdraft(meals: meals, location: AppRoutes.history);
    await tap(tester, find.text('Lentil soup'));
    await tap(tester, find.byTooltip('Delete this meal'));
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('a failed delete says so and keeps the meal', (tester) async {
    await tester.pumpMealdraft(meals: meals, location: AppRoutes.history);
    await tap(tester, find.text('Lentil soup'));
    meals.fails = true;
    await tap(tester, find.byTooltip('Delete this meal'));
    expect(find.textContaining('Nothing was changed'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
  });

  testWidgets('the date picker opens for a very old meal', (tester) async {
    await tester.pumpMealdraft(meals: meals, location: AppRoutes.meal('c'));
    await tap(tester, find.textContaining('Feb 29'));
    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('Today opens a meal too', (tester) async {
    await tester.pumpMealdraft(meals: meals);
    await tap(tester, find.text('Porridge'));
    expect(find.text('Edit meal'), findsOneWidget);
    expect(find.byTooltip('Delete this meal'), findsOneWidget);
  });

  testWidgets('a link to a deleted meal leads back', (tester) async {
    await tester.pumpMealdraft(meals: meals, location: AppRoutes.meal('gone'));
    expect(find.text('This meal is not here'), findsOneWidget);
    await tap(tester, find.text('Go back'));
    expect(find.text('Yesterday'), findsOneWidget);
  });

  for (final page in [AppRoutes.history, AppRoutes.meal('b')]) {
    for (final size in [smallPhone, tablet, desktop]) {
      testWidgets('$page fits $size with double-size text', (tester) async {
        await tester.pumpMealdraft(
          meals: meals,
          size: size,
          textScale: 2,
          location: page,
        );
        expect(tester.takeException(), isNull);
      });
    }
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('$page is readable and tappable in ${mode.name}', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpMealdraft(
          meals: meals,
          themeMode: mode,
          location: page,
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });
    }
  }
}
