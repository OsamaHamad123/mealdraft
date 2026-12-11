import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/chat_repository.dart';
import 'package:mealdraft/features/chat/domain/journal_summary.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';

class ChatState extends Equatable {
  const new({
    this.isLoading = true,
    this.hasMeals = false,
    this.isSaved = true,
    this.exchanges = const [],
    this.reported = const {},
    this.isLiveAiOff = false,
  });

  final bool isLoading;
  final bool hasMeals;

  /// False when this device could not read or save the chat. It still works
  /// until the app is closed.
  final bool isSaved;

  /// Oldest first.
  final List<ChatExchange> exchanges;

  /// The ids of answers that were reported since the app opened.
  final Set<String> reported;

  /// The owner switched off the live AI on the server.
  final bool isLiveAiOff;

  bool get isWriting => exchanges.lastOrNull?.status == AnswerStatus.writing;

  ChatState copyWith({
    bool? isLoading,
    bool? hasMeals,
    bool? isSaved,
    List<ChatExchange>? exchanges,
    Set<String>? reported,
    bool? isLiveAiOff,
  }) => ChatState(
    isLoading: isLoading ?? this.isLoading,
    hasMeals: hasMeals ?? this.hasMeals,
    isSaved: isSaved ?? this.isSaved,
    exchanges: exchanges ?? this.exchanges,
    reported: reported ?? this.reported,
    isLiveAiOff: isLiveAiOff ?? this.isLiveAiOff,
  );

  @override
  List<Object> get props => [
    isLoading,
    hasMeals,
    isSaved,
    exchanges,
    reported,
    isLiveAiOff,
  ];
}

class ChatCubit extends Cubit<ChatState> {
  new({
    required this._chat,
    required this._saved,
    required this._meals,
    required this._reporter,
    required this._newId,
    this._now = DateTime.now,
    UsageRepository? usage,
  }) : super(const ChatState()) {
    unawaited(_load());
    if (usage != null) unawaited(_checkLiveAi(usage));
  }

  final MealChat _chat;
  final ChatRepository _saved;
  final MealRepository _meals;
  final AnswerReporter _reporter;
  final String Function() _newId;
  final DateTime Function() _now;

  List<Meal> _journal = const [];
  StreamSubscription<List<Meal>>? _mealChanges;
  StreamSubscription<Result<AnswerPiece>>? _answer;

  /// False also while the live AI is switched off, so the screen doesn't
  /// promise that questions go to the AI.
  bool get sendsMeals => _chat.sendsMeals && !state.isLiveAiOff;

  Future<void> _checkLiveAi(UsageRepository usage) async {
    if (await usage.read() case Ok(value: AiUsage(isAiOn: false))) {
      if (!isClosed) emit(state.copyWith(isLiveAiOff: true));
    }
  }

  Future<void> _load() async {
    final saved = await _saved.readAll();
    if (isClosed) return;
    emit(switch (saved) {
      Ok(value: final exchanges) => state.copyWith(exchanges: exchanges),
      Err() => state.copyWith(isSaved: false),
    });
    _mealChanges = _meals.watchAll().listen((meals) {
      _journal = meals;
      emit(state.copyWith(isLoading: false, hasMeals: meals.isNotEmpty));
    }, onError: (_) => emit(state.copyWith(isLoading: false)));
  }

  /// Returns false when the question can't be asked now.
  bool ask(String text) => _ask(text, _newId());

  bool _ask(String text, String id) {
    final question = text.trim();
    if (state.isLoading || state.isWriting || question.isEmpty) return false;
    if (question.length > MealChat.maxQuestionLength) return false;

    final history = state.exchanges;
    final now = _now();
    emit(
      state.copyWith(
        exchanges: [
          ...history,
          ChatExchange(id: id, question: question, askedAt: now),
        ],
        // A new answer to the same question can be reported again.
        reported: {...state.reported}..remove(id),
      ),
    );

    _answer = _chat
        .ask(
          question,
          journal: JournalSummary(_journal, now: now),
          history: history,
        )
        .listen(_receive, onDone: () => _finish(AnswerStatus.done));
    return true;
  }

  void _receive(Result<AnswerPiece> result) {
    if (!state.isWriting) return;
    _changeLast(switch (result) {
      Ok(value: final piece) => (last) => last.copyWith(
        answer: last.answer + piece.text,
        isSample: piece.isSample,
      ),
      Err(:final failure) => (last) => last.copyWith(
        status: AnswerStatus.failed,
        failure: failure,
      ),
    });
  }

  void stop() {
    if (!state.isWriting) return;
    unawaited(_answer?.cancel());
    _finish(AnswerStatus.stopped);
  }

  /// Asks the last question again, in place of its failed or empty answer.
  void retry() {
    if (state.isWriting || state.exchanges.isEmpty) return;
    final last = state.exchanges.last;
    emit(state.copyWith(exchanges: _withoutLast));
    // With the same id, the new answer also replaces a saved half one.
    _ask(last.question, last.id);
  }

  /// Sample answers are our own text, so there is nothing to report.
  bool canReport(ChatExchange exchange) =>
      _reporter.isAvailable &&
      !exchange.isSample &&
      exchange.answer.trim().isNotEmpty &&
      exchange.status != AnswerStatus.writing;

  Future<Result<void>> report(
    ChatExchange exchange,
    ReportReason reason,
  ) async {
    final result = await _reporter.report(
      kind: ReportedKind.chat,
      reason: reason,
      answer: exchange.answer,
    );
    if (result is Ok && !isClosed) {
      emit(state.copyWith(reported: {...state.reported, exchange.id}));
    }
    return result;
  }

  /// Returns what was removed, for [restore].
  List<ChatExchange> clear() {
    stop();
    final removed = state.exchanges;
    emit(state.copyWith(exchanges: const []));
    unawaited(_saved.clear());
    return removed;
  }

  Future<void> restore(List<ChatExchange> removed) async {
    if (isClosed || state.isWriting) return;
    final all = [...removed, ...state.exchanges];
    emit(state.copyWith(exchanges: all));
    // Saved again from the start, so the old ones come first.
    await _saved.clear();
    await _save(all.where(_isKept).toList());
  }

  void _finish(AnswerStatus status) {
    if (!state.isWriting) return;
    _changeLast((last) => last.copyWith(status: status));
    final last = state.exchanges.last;
    if (_isKept(last)) unawaited(_save([last]));
  }

  Future<void> _save(List<ChatExchange> exchanges) async {
    final result = await _saved.add(exchanges);
    if (!isClosed) emit(state.copyWith(isSaved: result is Ok));
  }

  /// A failed or empty answer is worth another try now, but no place in the
  /// saved chat.
  static bool _isKept(ChatExchange exchange) =>
      exchange.status != AnswerStatus.failed && exchange.answer.isNotEmpty;

  List<ChatExchange> get _withoutLast =>
      state.exchanges.sublist(0, state.exchanges.length - 1);

  void _changeLast(ChatExchange Function(ChatExchange last) change) => emit(
    state.copyWith(exchanges: [..._withoutLast, change(state.exchanges.last)]),
  );

  @override
  Future<void> close() async {
    await _mealChanges?.cancel();
    await _answer?.cancel();
    await super.close();
  }
}
