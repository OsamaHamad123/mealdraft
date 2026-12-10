import 'dart:async';

import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/core/network/server_events.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/journal_summary.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';

/// Asks the real AI through our server.
class RemoteMealChat implements MealChat {
  const new(this._api);

  /// The server accepts six messages: three questions with their answers.
  static const maxHistory = 3;

  final ApiClient _api;

  @override
  bool get sendsMeals => true;

  @override
  Stream<Result<AnswerPiece>> ask(
    String question, {
    required JournalSummary journal,
    List<ChatExchange> history = const [],
  }) {
    final answered = [
      for (final exchange in history)
        if (exchange.answer.trim().isNotEmpty) exchange,
    ];
    final skipped = answered.length - maxHistory;
    final events = _api.postForEvents('/v1/chat', {
      'question': question,
      'history': [
        for (final exchange in answered.skip(skipped < 0 ? 0 : skipped)) ...[
          {'role': 'user', 'text': exchange.question},
          {'role': 'assistant', 'text': exchange.answer},
        ],
      ],
      'journal': journal.text,
    });

    var ended = false;
    return events.transform(
      StreamTransformer.fromHandlers(
        handleData: (result, sink) {
          switch (result) {
            case Err(:final failure):
              ended = true;
              sink.add(Err(failure));
            case Ok(value: (name: 'delta', data: {'text': final String text})):
              sink.add(Ok((text: text, isSample: false)));
            case Ok(value: (name: 'done', data: _)):
              ended = true;
            case Ok<ServerEvent>():
            // An event from a newer server. It can wait for an update.
          }
        },
        handleDone: (sink) {
          // A cut line can look like a normal end. Half an answer must not
          // pass for a whole one.
          if (!ended) sink.add(const Err(ServiceDown()));
          sink.close();
        },
      ),
    );
  }
}
