import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/core/database/app_database.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/chat/data/drift_chat_repository.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late DriftChatRepository chat;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    chat = DriftChatRepository(db);
  });
  tearDown(() => db.close());

  ChatExchange exchange(
    String id,
    AnswerStatus status, {
    bool sample = false,
  }) => ChatExchange(
    id: id,
    question: 'Question $id',
    answer: 'Answer 🍲 $id',
    status: status,
    isSample: sample,
    askedAt: DateTime(2026, 12, 10, 12),
  );

  test('keeps every field and the order of questions', () async {
    // The ids are not in order, and the times are all the same.
    final all = [
      exchange('b', AnswerStatus.done),
      exchange('c', AnswerStatus.stopped),
      exchange('a', AnswerStatus.done, sample: true),
    ];
    await chat.add([all.first]);
    await chat.add(all.sublist(1));
    expect((await chat.readAll() as Ok).value, all);
  });

  test('clear removes everything', () async {
    await chat.add([exchange('a', AnswerStatus.done)]);
    await chat.clear();
    expect((await chat.readAll() as Ok).value, isEmpty);
  });

  test('a broken database is a failure, not a crash', () async {
    await db.customStatement('DROP TABLE chat_exchanges');
    expect(await chat.readAll(), isA<Err<List<ChatExchange>>>());
  });
}
