import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeMealAnalyzer analyzer;
  setUp(() {
    analyzer = FakeMealAnalyzer()
      ..answer = const Ok(MealFound(soup, isSample: true));
  });

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('from photo to a corrected meal on Today', (tester) async {
    await tester.pumpMealdraft(analyzer: analyzer);
    await tap(tester, 'Add a meal');
    await tap(tester, 'Take a photo');

    expect(find.textContaining('Sample answer'), findsOneWidget);
    expect(find.text('Check this'), findsOneWidget);
    expect(find.text('260–370 kcal'), findsOneWidget);

    await tap(tester, 'Looks right');
    expect(find.text('Check this'), findsNothing);

    await tester.enterText(field('High').first, '300');
    await tester.pumpAndSettle();
    expect(find.text('260–410 kcal'), findsOneWidget);

    await tap(tester, 'Save meal');
    expect(find.text('Meal saved'), findsOneWidget);
    expect(find.text('Lentil soup'), findsOneWidget);
    expect(find.text('260–410'), findsOneWidget);
    expect(find.textContaining('(sample)'), findsOneWidget);
  });

  testWidgets('the wait can be skipped', (tester) async {
    analyzer.answer = null;
    await tester.pumpMealdraft(analyzer: analyzer, location: AppRoutes.addMeal);
    await tester.tap(find.text('Take a photo'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Writing a draft'), findsOneWidget);

    await tester.tap(find.text('Skip and fill in by hand'));
    await tester.pumpAndSettle();
    expect(find.text('Save meal'), findsOneWidget);
  });

  testWidgets('missing fields are explained after the first save', (
    tester,
  ) async {
    await tester.pumpMealdraft(location: AppRoutes.addMeal);
    await tap(tester, 'Fill in by hand');
    expect(find.text('Name this item'), findsNothing);

    await tap(tester, 'Save meal');
    expect(find.text('Give the meal a name'), findsOneWidget);
    expect(find.text('Name this item'), findsOneWidget);
    expect(find.textContaining('Enter two numbers'), findsOneWidget);
  });

  testWidgets('a removed item can be brought back', (tester) async {
    await tester.pumpMealdraft(analyzer: analyzer, location: AppRoutes.addMeal);
    await tap(tester, 'Take a photo');
    await tester.ensureVisible(find.byTooltip('Remove Bread'));
    await tester.tap(find.byTooltip('Remove Bread'));
    await tester.pumpAndSettle();
    expect(find.text('180–260 kcal'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('260–370 kcal'), findsOneWidget);
  });

  testWidgets('leaving with changes asks first', (tester) async {
    await tester.pumpMealdraft(analyzer: analyzer);
    await tap(tester, 'Add a meal');
    await tap(tester, 'Fill in by hand');
    await tester.enterText(field('Meal'), 'Falafel');
    await tester.pump();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard this meal?'), findsOneWidget);
    await tap(tester, 'Keep editing');
    expect(find.text('Falafel'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Discard');
    expect(find.text('Your plate is empty'), findsOneWidget);
  });

  testWidgets('the user knows that a photo leaves the phone', (tester) async {
    await tester.pumpMealdraft(
      analyzer: FakeMealAnalyzer()..sendsPhotos = true,
      location: AppRoutes.addMeal,
    );
    expect(find.textContaining("goes to Google's AI"), findsOneWidget);
    expect(find.textContaining('saved answers'), findsNothing);
  });

  testWidgets('a switched off AI is not promised', (tester) async {
    await tester.pumpMealdraft(
      analyzer: FakeMealAnalyzer()..sendsPhotos = true,
      usage: FakeUsage()..answer = Ok(aiOff),
      location: AppRoutes.addMeal,
    );
    expect(find.textContaining('live AI is switched off'), findsOneWidget);
    expect(find.textContaining("goes to Google's AI"), findsNothing);
    expect(find.textContaining('saved answers, not live AI'), findsOneWidget);
  });

  testWidgets('the limit says when new drafts come', (tester) async {
    await tester.pumpMealdraft(
      analyzer: analyzer..answer = Err(LimitReached(DateTime(2026, 12, 11, 2))),
      location: AppRoutes.addMeal,
    );
    await tap(tester, 'Take a photo');
    expect(find.textContaining('New ones come at 2:00 AM'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Fill in by hand'), findsOneWidget);
  });

  testWidgets('no camera button where there is no camera', (tester) async {
    await tester.pumpMealdraft(
      photos: FakePhotoSource()..hasCamera = false,
      location: AppRoutes.addMeal,
    );
    expect(find.text('Take a photo'), findsNothing);
    expect(find.text('Choose a photo'), findsOneWidget);
  });

  testWidgets('a photo that Android almost lost is opened again', (
    tester,
  ) async {
    await tester.pumpMealdraft(
      analyzer: analyzer,
      photos: FakePhotoSource()..lost = MealPhoto(onePixel),
    );
    expect(find.text('Save meal'), findsOneWidget);
  });

  // Each result screen, at the sizes and text scales people really use.
  for (final (name, answer) in <(String, Result<MealAnalysis>)>[
    ('draft', const Ok(MealFound(soup, isSample: true))),
    ('not food', const Ok(NotFood())),
    ('unclear', const Ok(PhotoUnclear())),
    ('AI unavailable', const Err(ServiceDown())),
    ('offline', const Err(Offline())),
    ('timed out', const Err(TimedOut())),
    ('limit reached', Err(LimitReached(DateTime(2026)))),
    ('unexpected', const Err(Unexpected())),
  ]) {
    Future<void> open(
      WidgetTester tester, {
      required Size size,
      double textScale = 1,
      ThemeMode themeMode = ThemeMode.light,
    }) async {
      await tester.pumpMealdraft(
        analyzer: analyzer..answer = answer,
        location: AppRoutes.addMeal,
        size: size,
        textScale: textScale,
        themeMode: themeMode,
      );
      await tap(tester, 'Choose a photo');
    }

    for (final size in [smallPhone, tablet, desktop]) {
      testWidgets('$name fits $size with double-size text', (tester) async {
        await open(tester, size: size, textScale: 2);
        expect(tester.takeException(), isNull);
      });
    }
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('$name is readable in ${mode.name}', (tester) async {
        final semantics = tester.ensureSemantics();
        await open(tester, size: const Size(420, 2000), themeMode: mode);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });
    }
  }
}
