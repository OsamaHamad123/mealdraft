import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';
import 'package:mealdraft/features/chat/presentation/cubit/chat_cubit.dart';

import '../../helpers/chat_fakes.dart';
import '../../helpers/fakes.dart';
import '../../helpers/in_memory_meal_repository.dart';
import '../../helpers/meals.dart';

void main() {
  late FakeMealChat chat;
  late InMemoryChatRepository saved;
  late InMemoryMealRepository meals;
  late ChatCubit cubit;
  late FakeAnswerReporter reporter;
  final now = DateTime(2026, 12, 10, 12);

  Future<ChatCubit> open() async {
    var id = 0;
    final cubit = ChatCubit(
      chat: chat,
      saved: saved,
      meals: meals,
      reporter: reporter,
      newId: () => 'id${id++}',
      now: () => now,
    );
    await pumpEventQueue();
    return cubit;
  }

  setUp(() async {
    chat = FakeMealChat();
    reporter = FakeAnswerReporter();
    saved = InMemoryChatRepository();
    meals = InMemoryMealRepository();
    await meals.save(aMeal('Apple pie', at: now));
    cubit = await open();
    addTearDown(() => cubit.close());
  });

  ChatExchange last() => cubit.state.exchanges.last;

  test('the answer grows and is saved when complete', () async {
    expect(cubit.ask('  What did I eat?  '), isTrue);
    expect(last().question, 'What did I eat?');
    expect(cubit.state.isWriting, isTrue);

    await chat.write('Apple ');
    expect(last().answer, 'Apple ');
    expect(saved.saved, isEmpty);

    await chat.write('pie.');
    await chat.finish();
    expect(last().answer, 'Apple pie.');
    expect(last().status, AnswerStatus.done);
    expect(saved.saved, [last()]);
  });

  test('a question sees meals that were saved a moment ago', () async {
    await meals.save(aMeal('Late soup', at: now));
    await pumpEventQueue();
    cubit.ask('What now?');
    expect(chat.asked.single.journal.text, contains('Late soup'));
  });

  test('a new question carries the earlier ones', () async {
    cubit.ask('First?');
    await chat.write('One.');
    await chat.finish();
    cubit.ask('Second?');
    expect(chat.asked.last.history.single.answer, 'One.');
  });

  test('empty, long and simultaneous questions are refused', () async {
    expect(cubit.ask('   '), isFalse);
    expect(cubit.ask('a' * (MealChat.maxQuestionLength + 1)), isFalse);
    expect(cubit.ask('a' * MealChat.maxQuestionLength), isTrue);
    expect(cubit.ask('Another one?'), isFalse);
    expect(chat.asked, hasLength(1));
  });

  test('stop keeps the words so far and ends the connection', () async {
    cubit.ask('Tell me everything');
    await chat.write('Well, ');
    cubit.stop();
    await pumpEventQueue();
    expect(chat.isCancelled, isTrue);
    expect(last().status, AnswerStatus.stopped);
    expect(saved.saved.single.answer, 'Well, ');
  });

  test('a stop before the first word is not saved', () async {
    cubit
      ..ask('Hello?')
      ..stop();
    await pumpEventQueue();
    expect(last().status, AnswerStatus.stopped);
    expect(saved.saved, isEmpty);
  });

  test('a failure can be tried again in the same place', () async {
    cubit.ask('Why?');
    await chat.write('Beca');
    await chat.fail(const Offline());
    expect(last().status, AnswerStatus.failed);
    expect(last().failure, isA<Offline>());
    expect(saved.saved, isEmpty);

    cubit.retry();
    expect(cubit.state.exchanges, hasLength(1));
    expect(last().answer, isEmpty);
    expect(last().failure, isNull);
    await chat.write('Because.');
    await chat.finish();
    expect(saved.saved.single.answer, 'Because.');
  });

  test('asking again after a stop does not save it twice', () async {
    cubit.ask('Why?');
    await chat.write('Beca');
    cubit
      ..stop()
      ..retry();
    await chat.write('Because.');
    await chat.finish();
    expect(saved.saved.map((exchange) => exchange.answer), ['Because.']);
  });

  test('the chat is still there after a restart', () async {
    cubit.ask('Why?');
    await chat.write('Because.');
    await chat.finish();
    final again = await open();
    expect(again.state.exchanges.single.answer, 'Because.');
    await again.close();
  });

  test('clear stops the answer, and undo brings the chat back', () async {
    cubit.ask('One?');
    await chat.write('1');
    await chat.finish();
    cubit.ask('Two?');
    await chat.write('2');

    final removed = cubit.clear();
    await pumpEventQueue();
    expect(chat.isCancelled, isTrue);
    expect(cubit.state.exchanges, isEmpty);
    expect(saved.saved, isEmpty);

    await cubit.restore(removed);
    expect(cubit.state.exchanges.map((exchange) => exchange.answer), [
      '1',
      '2',
    ]);
    expect(saved.saved, hasLength(2));
  });

  test('a chat that cannot be saved still works, and says so', () async {
    saved.fails = true;
    cubit.ask('Why?');
    await chat.write('Because.');
    await chat.finish();
    expect(last().answer, 'Because.');
    expect(cubit.state.isSaved, isFalse);

    final again = await open();
    expect(again.state.isLoading, isFalse);
    expect(again.state.isSaved, isFalse);
    await again.close();
  });

  test('leaving for good ends the connection', () async {
    cubit.ask('Why?');
    await cubit.close();
    expect(chat.isCancelled, isTrue);
  });

  test('only a live answer can be reported, once it has words', () async {
    cubit.ask('What did I eat?');
    expect(cubit.canReport(last()), isFalse);
    await chat.write('Apple pie.');
    expect(cubit.canReport(last()), isFalse);
    await chat.finish();
    expect(cubit.canReport(last()), isTrue);
    expect(cubit.canReport(last().copyWith(isSample: true)), isFalse);
    reporter.isAvailable = false;
    expect(cubit.canReport(last()), isFalse);
  });

  test('a report sends the answer without the question', () async {
    cubit.ask('What did I eat?');
    await chat.write('Apple pie.');
    cubit.stop();
    await cubit.report(last(), ReportReason.harmful);
    expect(reporter.sent.single, (
      kind: ReportedKind.chat,
      reason: ReportReason.harmful,
      answer: 'Apple pie.',
    ));
    expect(cubit.state.reported, {last().id});

    // The next try is a new answer.
    cubit.retry();
    expect(cubit.state.reported, isEmpty);
  });

  test('a report that was not sent is not marked as sent', () async {
    reporter.failure = const Offline();
    cubit.ask('What did I eat?');
    await chat.write('Apple pie.');
    await chat.finish();
    final result = await cubit.report(last(), ReportReason.wrong);
    expect(result, isA<Err<void>>());
    expect(cubit.state.reported, isEmpty);
  });
}
