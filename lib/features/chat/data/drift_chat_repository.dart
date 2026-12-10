import 'package:drift/drift.dart';
import 'package:mealdraft/core/database/app_database.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/chat_repository.dart';

class DriftChatRepository implements ChatRepository {
  const new(this._db);

  final AppDatabase _db;

  @override
  Future<Result<List<ChatExchange>>> readAll() => _guard(() async {
    // By insertion, because two questions can have the same second.
    final query = _db.select(_db.chatExchanges)
      ..orderBy([(row) => OrderingTerm.asc(row.rowId)]);
    return [
      for (final row in await query.get())
        ChatExchange(
          id: row.id,
          question: row.question,
          askedAt: row.askedAt,
          answer: row.answer,
          status: row.stopped ? AnswerStatus.stopped : AnswerStatus.done,
          isSample: row.isSample,
        ),
    ];
  });

  @override
  Future<Result<void>> add(List<ChatExchange> exchanges) => _guard(
    () => _db.batch(
      (batch) => batch.insertAllOnConflictUpdate(_db.chatExchanges, [
        for (final exchange in exchanges)
          ChatExchangesCompanion.insert(
            id: exchange.id,
            question: exchange.question,
            answer: exchange.answer,
            stopped: exchange.status == AnswerStatus.stopped,
            isSample: exchange.isSample,
            askedAt: exchange.askedAt,
          ),
      ]),
    ),
  );

  @override
  Future<Result<void>> clear() =>
      _guard(() => _db.delete(_db.chatExchanges).go());

  Future<Result<T>> _guard<T>(Future<T> Function() work) async {
    try {
      return Ok(await work());
    } on Exception {
      return const Err(Unexpected());
    }
  }
}
