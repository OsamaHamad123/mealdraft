import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';

import '../helpers/chat_fakes.dart';
import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  late FakeAnswerReporter reporter;
  setUp(() => reporter = FakeAnswerReporter());

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  InMemoryChatRepository oneAnswer({required bool isSample}) =>
      InMemoryChatRepository()
        ..saved = [
          ChatExchange(
            id: 'a',
            question: 'What did I eat?',
            answer: 'Apple pie.',
            status: AnswerStatus.done,
            isSample: isSample,
            askedAt: DateTime(2026, 12, 10),
          ),
        ];

  testWidgets('a chat answer can be reported once', (tester) async {
    await tester.pumpMealdraft(
      reporter: reporter,
      savedChat: oneAnswer(isSample: false),
      location: AppRoutes.chat,
    );
    await tap(tester, 'Report this answer');
    expect(find.textContaining('without your name, question'), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(reporter.sent, isEmpty);

    await tap(tester, 'Report this answer');
    await tap(tester, ReportReason.wrong.text);
    expect(reporter.sent.single.answer, 'Apple pie.');
    expect(find.text('Reported. Thank you.'), findsOneWidget);
    expect(find.text('Report this answer'), findsNothing);
  });

  testWidgets('a sample answer has no report button', (tester) async {
    await tester.pumpMealdraft(
      savedChat: oneAnswer(isSample: true),
      location: AppRoutes.chat,
    );
    expect(find.text('Apple pie.'), findsOneWidget);
    expect(find.text('Report this answer'), findsNothing);
  });

  testWidgets('a draft from a photo can be reported', (tester) async {
    await tester.pumpMealdraft(
      reporter: reporter,
      analyzer: FakeMealAnalyzer()
        ..answer = const Ok(MealFound(soup, isSample: false)),
      location: AppRoutes.addMeal,
    );
    await tap(tester, 'Take a photo');
    await tap(tester, 'Report this answer');
    await tap(tester, ReportReason.other.text);
    expect(reporter.sent.single.kind, ReportedKind.photo);
    expect(find.text('Reported. Thank you.'), findsOneWidget);
  });

  testWidgets('a failed report says so and keeps the button', (tester) async {
    await tester.pumpMealdraft(
      reporter: reporter..failure = const Offline(),
      savedChat: oneAnswer(isSample: false),
      location: AppRoutes.chat,
    );
    await tap(tester, 'Report this answer');
    await tap(tester, ReportReason.harmful.text);
    expect(
      find.text('Not sent. Check your internet connection.'),
      findsOneWidget,
    );
    expect(find.text('Report this answer'), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('the question why fits and is readable in ${mode.name}', (
      tester,
    ) async {
      for (final (size, scale) in [(phone, 1.0), (smallPhone, 2.0)]) {
        await tester.pumpMealdraft(
          savedChat: oneAnswer(isSample: false),
          location: AppRoutes.chat,
          themeMode: mode,
          size: size,
          textScale: scale,
        );
        // With huge text, the button starts above the visible part.
        await tester.scrollUntilVisible(
          find.text('Report this answer'),
          100,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tap(tester, 'Report this answer');
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }
    });
  }
}
