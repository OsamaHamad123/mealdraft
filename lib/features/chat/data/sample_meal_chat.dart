import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/journal_summary.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';
import 'package:mealdraft/features/chat/domain/suggested_question.dart';

/// Answers the suggested questions without any AI.
class SampleMealChat implements MealChat {
  const new();

  @override
  bool get sendsMeals => false;

  @override
  Stream<Result<AnswerPiece>> ask(
    String question, {
    required JournalSummary journal,
    List<ChatExchange> history = const [],
  }) {
    final suggested = SuggestedQuestion.matching(question);
    return Stream.value(
      suggested == null
          ? const Err(ServiceDown())
          : Ok((text: suggested.answer(journal), isSample: true)),
    );
  }
}

/// Uses the real AI, and the app's own answer when the AI can't start on a
/// suggested question.
class SampleBackupChat implements MealChat {
  const new(this._live, this._samples);

  final MealChat _live;
  final MealChat _samples;

  @override
  bool get sendsMeals => _live.sendsMeals;

  @override
  Stream<Result<AnswerPiece>> ask(
    String question, {
    required JournalSummary journal,
    List<ChatExchange> history = const [],
  }) {
    final live = _live.ask(question, journal: journal, history: history);
    if (SuggestedQuestion.matching(question) == null) return live;

    var started = false;
    return live.asyncExpand((result) {
      // After the first words it stays an honest error: two answers in one
      // would be confusing.
      if (result is Err && !started) {
        return _samples.ask(question, journal: journal);
      }
      started = true;
      return Stream.value(result);
    });
  }
}
