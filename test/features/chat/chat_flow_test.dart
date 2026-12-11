import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/chat/data/sample_meal_chat.dart';
import 'package:mealdraft/features/chat/domain/suggested_question.dart';

import '../../helpers/chat_fakes.dart';
import '../../helpers/fakes.dart';
import '../../helpers/in_memory_meal_repository.dart';
import '../../helpers/meals.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeMealChat chat;
  late InMemoryMealRepository meals;

  setUp(() async {
    chat = FakeMealChat();
    meals = InMemoryMealRepository();
    await meals.save(aMeal('Apple pie', at: DateTime.now()));
  });

  Future<void> send(WidgetTester tester, String question) async {
    await tester.enterText(find.byType(TextField), question);
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
  }

  for (final isLive in [true, false]) {
    testWidgets('the user knows where a question goes, live AI: $isLive', (
      tester,
    ) async {
      chat.sendsMeals = isLive;
      await tester.pumpMealdraft(
        meals: meals,
        chat: chat,
        location: AppRoutes.chat,
      );
      expect(
        find.textContaining('Google'),
        isLive ? findsOneWidget : findsNothing,
      );
      expect(find.textContaining('not medical or diet'), findsOneWidget);
    });
  }

  testWidgets('an answer appears word by word and can be stopped', (
    tester,
  ) async {
    await tester.pumpMealdraft(
      meals: meals,
      chat: chat,
      location: AppRoutes.chat,
    );
    await send(tester, 'What did I eat?');
    expect(find.text('What did I eat?'), findsOneWidget);
    expect(find.text('Reading your meals…'), findsOneWidget);

    await tester.runAsync(() => chat.write('An apple '));
    await tester.pump();
    expect(find.text('An apple'), findsOneWidget);
    expect(find.text('Reading your meals…'), findsNothing);
    await tester.runAsync(() => chat.write('pie.\n- 70–100 kcal'));
    await tester.pump();
    expect(find.text('An apple pie.\n•  70–100 kcal'), findsOneWidget);

    await tester.tap(find.byTooltip('Stop the answer'));
    await tester.pumpAndSettle();
    expect(find.text('You stopped this answer.'), findsOneWidget);
    expect(find.byTooltip('Send'), findsOneWidget);
    expect(chat.isCancelled, isTrue);
  });

  testWidgets('Enter sends, and a text typed meanwhile is kept', (
    tester,
  ) async {
    await tester.pumpMealdraft(
      meals: meals,
      chat: chat,
      location: AppRoutes.chat,
    );
    await tester.enterText(find.byType(TextField), 'One?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(chat.asked.single.question, 'One?');

    await tester.enterText(find.byType(TextField), 'Two?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(chat.asked, hasLength(1));
    expect(find.text('Two?'), findsOneWidget);
  });

  testWidgets('a failure offers another try, a full limit does not', (
    tester,
  ) async {
    await tester.pumpMealdraft(
      meals: meals,
      chat: chat,
      location: AppRoutes.chat,
    );
    await send(tester, 'Why?');
    await tester.runAsync(() => chat.fail(const Offline()));
    await tester.pumpAndSettle();
    expect(find.textContaining('internet connection'), findsOneWidget);

    await tester.tap(find.text('Ask again'));
    await tester.pump();
    expect(chat.asked, hasLength(2));
    await tester.runAsync(
      () => chat.fail(LimitReached(DateTime.utc(2026, 12, 11))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('are used up'), findsOneWidget);
    expect(find.text('Ask again'), findsNothing);
  });

  testWidgets('a switched off AI is not promised', (tester) async {
    await tester.pumpMealdraft(
      meals: meals,
      chat: FakeMealChat(),
      usage: FakeUsage()..answer = Ok(aiOff),
      location: AppRoutes.chat,
    );
    expect(find.textContaining('live AI is off'), findsOneWidget);
    expect(find.textContaining('go through our server'), findsNothing);
  });

  testWidgets('without AI a suggested question gets a marked answer', (
    tester,
  ) async {
    await tester.pumpMealdraft(
      meals: meals,
      chat: const SampleMealChat(),
      location: AppRoutes.chat,
    );
    await tester.tap(find.text(SuggestedQuestion.today.text));
    await tester.pumpAndSettle();
    expect(find.textContaining('not live AI'), findsOneWidget);
    expect(find.textContaining('Apple pie'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear this chat'));
    await tester.pumpAndSettle();
    expect(find.text('Ask about your meals'), findsWidgets);
    expect(find.textContaining('Apple pie'), findsNothing);
    // The message must not cover the field.
    expect(
      tester.getBottomLeft(find.byType(SnackBar)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField)).dy),
    );
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Apple pie'), findsOneWidget);
  });

  for (final (name, size, scale, theme) in [
    ('small phone, large text', smallPhone, 2.0, ThemeMode.light),
    ('phone', phone, 1.0, ThemeMode.dark),
    ('desktop', desktop, 1.0, ThemeMode.light),
  ]) {
    testWidgets('fits on a $name', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpMealdraft(
        size: size,
        textScale: scale,
        themeMode: theme,
        meals: meals,
        chat: chat,
        location: AppRoutes.chat,
      );
      await send(tester, 'Tell me about every meal of this week, please?');
      await tester.runAsync(() => chat.write('A long answer. ' * 60));
      await tester.runAsync(() => chat.fail(const ServiceDown()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
