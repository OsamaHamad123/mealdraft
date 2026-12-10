import 'package:equatable/equatable.dart';
import 'package:mealdraft/core/error/failure.dart';

enum AnswerStatus { writing, done, stopped, failed }

/// One question and its answer. Kept as a pair, because neither means much
/// without the other.
class ChatExchange extends Equatable {
  const new({
    required this.id,
    required this.question,
    required this.askedAt,
    this.answer = '',
    this.status = AnswerStatus.writing,
    this.isSample = false,
    this.failure,
  });

  final String id;
  final String question;
  final DateTime askedAt;
  final String answer;
  final AnswerStatus status;

  /// Written by the app from the saved meals, not by the live AI.
  final bool isSample;

  /// Why the answer [AnswerStatus.failed].
  final Failure? failure;

  ChatExchange copyWith({
    String? answer,
    AnswerStatus? status,
    bool? isSample,
    Failure? failure,
  }) => ChatExchange(
    id: id,
    question: question,
    askedAt: askedAt,
    answer: answer ?? this.answer,
    status: status ?? this.status,
    isSample: isSample ?? this.isSample,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [
    id,
    question,
    askedAt,
    answer,
    status,
    isSample,
    failure,
  ];
}
