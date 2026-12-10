import 'dart:async';

import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/chat_repository.dart';
import 'package:mealdraft/features/chat/domain/journal_summary.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';

typedef AskedQuestion = ({
  String question,
  JournalSummary journal,
  List<ChatExchange> history,
});

/// The test writes the answer, piece by piece.
class FakeMealChat implements MealChat {
  final asked = <AskedQuestion>[];
  late StreamController<Result<AnswerPiece>> _answer;

  /// True after the app closed the connection of the last question.
  bool isCancelled = false;

  @override
  bool sendsMeals = true;

  @override
  Stream<Result<AnswerPiece>> ask(
    String question, {
    required JournalSummary journal,
    List<ChatExchange> history = const [],
  }) {
    asked.add((question: question, journal: journal, history: history));
    isCancelled = false;
    _answer = StreamController(onCancel: () => isCancelled = true);
    return _answer.stream;
  }

  Future<void> write(String text) async {
    _answer.add(Ok((text: text, isSample: false)));
    await pumpEventQueue();
  }

  Future<void> finish() async {
    await _answer.close();
    await pumpEventQueue();
  }

  Future<void> fail(Failure failure) async {
    _answer.add(Err(failure));
    await finish();
  }

  static Future<void> pumpEventQueue() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.value();
    }
  }
}

class InMemoryChatRepository implements ChatRepository {
  List<ChatExchange> saved = [];
  bool fails = false;

  @override
  Future<Result<List<ChatExchange>>> readAll() async =>
      fails ? const Err(Unexpected()) : Ok([...saved]);

  @override
  Future<Result<void>> add(List<ChatExchange> exchanges) async {
    if (fails) return const Err(Unexpected());
    for (final exchange in exchanges) {
      final index = saved.indexWhere((old) => old.id == exchange.id);
      index < 0 ? saved.add(exchange) : saved[index] = exchange;
    }
    return const Ok(null);
  }

  @override
  Future<Result<void>> clear() async {
    saved = [];
    return const Ok(null);
  }
}
