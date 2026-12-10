import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/journal_summary.dart';

abstract interface class MealChat {
  /// The longest question that the server accepts.
  static const maxQuestionLength = 500;

  /// True when questions and meals leave the device.
  bool get sendsMeals;

  /// Pieces of the answer as they are written. It ends with the stream, or
  /// with one [Err]. Cancelling stops the AI.
  Stream<Result<AnswerPiece>> ask(
    String question, {
    required JournalSummary journal,
    List<ChatExchange> history,
  });
}

typedef AnswerPiece = ({String text, bool isSample});
