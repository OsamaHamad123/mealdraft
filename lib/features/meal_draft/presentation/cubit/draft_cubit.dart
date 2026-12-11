import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_draft.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_state.dart';

class DraftCubit extends Cubit<DraftState> {
  new({
    required this._photos,
    required this._analyzer,
    required this._meals,
    required this._reporter,
    required this._newId,
    this._now = DateTime.now,
    UsageRepository? usage,
  }) : super(const ChoosingPhoto()) {
    if (usage != null) unawaited(_checkLiveAi(usage));
  }

  final MealPhotoSource _photos;
  final MealAnalyzer _analyzer;
  final MealRepository _meals;
  final AnswerReporter _reporter;
  final String Function() _newId;
  final DateTime Function() _now;

  /// Grows with every new start. An answer that belongs to an older run is
  /// ignored, for example when the user stopped waiting for the AI.
  int _run = 0;

  bool get hasCamera => _photos.hasCamera;

  bool _isLiveAiOff = false;

  bool get isLiveAiOff => _isLiveAiOff;

  /// False also while the live AI is switched off, so the screen doesn't
  /// promise that a photo goes to the AI.
  bool get sendsPhotos => _analyzer.sendsPhotos && !_isLiveAiOff;

  Future<void> _checkLiveAi(UsageRepository usage) async {
    if (await usage.read() case Ok(value: AiUsage(isAiOn: false))) {
      _isLiveAiOff = true;
      if (isClosed) return;
      if (state case ChoosingPhoto(:final problem)) {
        emit(ChoosingPhoto(problem: problem, isLiveAiOff: true));
      }
    }
  }

  Future<void> takePhoto() => _open(_photos.takePhoto);

  Future<void> chooseFromGallery() => _open(_photos.chooseFromGallery);

  Future<void> useSample(SamplePhoto sample) =>
      _open(() => _photos.openSample(sample));

  Future<void> _open(Future<Result<MealPhoto?>> Function() pick) async {
    final run = ++_run;
    emit(const PreparingPhoto());
    final result = await pick();
    if (isClosed || run != _run) return;
    switch (result) {
      case Ok(value: final photo?):
        await analyze(photo);
      case Ok():
        emit(const ChoosingPhoto());
      case Err(:final failure):
        emit(ChoosingPhoto(problem: failure));
    }
  }

  Future<void> analyze(MealPhoto photo) async {
    final run = ++_run;
    emit(AnalyzingPhoto(photo));
    final result = await _analyzer.analyze(photo);
    if (isClosed || run != _run) return;
    emit(switch (result) {
      Ok(value: MealFound(:final meal, :final isSample)) => EditingDraft(
        _draftFrom(meal, isSample ? MealOrigin.sample : MealOrigin.ai),
        photo: photo,
        isSample: isSample,
        aiAnswer: isSample ? null : meal,
      ),
      Ok(value: NotFood()) => AnalysisStopped(photo, StopReason.notFood),
      Ok(value: PhotoUnclear()) => AnalysisStopped(photo, StopReason.unclear),
      Err(:final failure) => _stopped(photo, failure),
    });
  }

  DraftState _stopped(MealPhoto photo, Failure failure) => switch (failure) {
    LimitReached(:final resetsAt) => AnalysisStopped(
      photo,
      StopReason.limitReached,
      resetsAt: resetsAt,
    ),
    Offline() => AnalysisStopped(photo, StopReason.offline),
    TimedOut() => AnalysisStopped(photo, StopReason.timedOut),
    ServiceDown() => AnalysisStopped(photo, StopReason.aiUnavailable),
    PhotoRejected() => ChoosingPhoto(problem: failure),
    PhotoAccessDenied() ||
    Unexpected() => AnalysisStopped(photo, StopReason.unexpected),
  };

  /// Opens a saved meal in the same form.
  Future<void> openMeal(String id) async {
    final run = ++_run;
    emit(const OpeningMeal());
    final result = await _meals.find(id);
    final photo = result is Ok<Meal?> ? await _readPhoto(id) : null;
    if (isClosed || run != _run) return;
    emit(switch (result) {
      Ok(value: final meal?) => EditingDraft(
        MealDraft.fromMeal(meal),
        mealId: id,
        photo: photo == null ? null : MealPhoto(photo),
        isSample: meal.origin == MealOrigin.sample,
      ),
      Ok() || Err() => const MealMissing(),
    });
  }

  /// A meal without its picture is still worth opening.
  Future<Uint8List?> _readPhoto(String id) async {
    try {
      return await _meals.photoOf(id);
    } on Exception {
      return null;
    }
  }

  MealDraft _draftFrom(SuggestedMeal meal, MealOrigin origin) {
    final now = _now();
    return MealDraft(
      name: meal.name,
      type: MealType.guessFor(now),
      eatenAt: now,
      origin: origin,
      items: [
        for (final item in meal.items) DraftItem.fromSuggestion(_newId(), item),
      ],
    );
  }

  Future<Result<void>> report(ReportReason reason) async {
    final answer = switch (state) {
      EditingDraft(:final aiAnswer?) => aiAnswer,
      _ => null,
    };
    if (answer == null) return const Err(Unexpected());

    final run = _run;
    final result = await _reporter.report(
      kind: ReportedKind.photo,
      reason: reason,
      // The text of the AI only. What the user typed stays here.
      answer: [
        answer.name,
        for (final item in answer.items) _describe(item),
      ].join('\n'),
    );
    // The user may have typed or left meanwhile.
    if (state case final EditingDraft editing
        when result is Ok && !isClosed && run == _run) {
      emit(editing.copyWith(isReported: true));
    }
    return result;
  }

  static String _describe(SuggestedItem item) {
    final SuggestedItem(:name, :portion, :calories, :doubt) = item;
    final line = '- $name, $portion, ${calories.low}–${calories.high} kcal';
    return doubt == null ? line : '$line ($doubt)';
  }

  /// Keeps the photo when there is one; it still belongs to the meal.
  void fillByHand() {
    _run++;
    final now = _now();
    final photo = switch (state) {
      AnalyzingPhoto(:final photo) => photo,
      // A photo of something else has no place next to a meal.
      AnalysisStopped(:final photo, :final reason)
          when reason != StopReason.notFood =>
        photo,
      _ => null,
    };
    emit(
      EditingDraft(
        MealDraft(
          name: '',
          type: MealType.guessFor(now),
          eatenAt: now,
          origin: MealOrigin.manual,
          items: [DraftItem(id: _newId())],
        ),
        photo: photo,
      ),
    );
  }

  void startOver() {
    _run++;
    emit(const ChoosingPhoto());
  }

  void rename(String name) => _edit((draft) => draft.copyWith(name: name));

  void changeType(MealType type) =>
      _edit((draft) => draft.copyWith(type: type));

  void changeTime(DateTime time) =>
      _edit((draft) => draft.copyWith(eatenAt: time));

  void changeNote(String note) => _edit((draft) => draft.copyWith(note: note));

  void addItem() => _edit(
    (draft) => draft.copyWith(
      items: [
        ...draft.items,
        DraftItem(id: _newId()),
      ],
    ),
  );

  void updateItem(DraftItem item) => _edit(
    (draft) => draft.copyWith(
      items: [
        for (final old in draft.items)
          if (old.id == item.id) item else old,
      ],
    ),
  );

  void removeItem(String id) => _edit(
    (draft) => draft.copyWith(
      items: [
        for (final item in draft.items)
          if (item.id != id) item,
      ],
    ),
  );

  void restoreItem(int index, DraftItem item) => _edit(
    (draft) => draft.copyWith(items: [...draft.items]..insert(index, item)),
  );

  void _edit(MealDraft Function(MealDraft draft) change) {
    if (state case final EditingDraft editing when !editing.isSaving) {
      emit(
        editing.copyWith(
          draft: change(editing.draft),
          isChanged: true,
          saveFailed: false,
        ),
      );
    }
  }

  Future<void> save() async {
    final editing = state;
    // A second tap while saving must not create the meal twice.
    if (editing is! EditingDraft || editing.isSaving) return;
    if (!editing.draft.isValid) {
      emit(editing.copyWith(showErrors: true));
      return;
    }

    final saving = editing.copyWith(isSaving: true, saveFailed: false);
    emit(saving);
    final result = await _meals.save(
      editing.draft.toMeal(editing.mealId ?? _newId()),
      // A saved meal keeps the photo it has.
      photo: editing.isNew ? editing.photo?.jpeg : null,
    );
    if (isClosed) return;
    emit(switch (result) {
      Ok() => DraftSaved(isNew: editing.isNew),
      Err() => saving.copyWith(isSaving: false, saveFailed: true),
    });
  }

  Future<void> delete() async {
    final editing = state;
    if (editing is! EditingDraft || editing.isSaving) return;
    final id = editing.mealId;
    if (id == null) return;

    final deleting = editing.copyWith(isSaving: true, saveFailed: false);
    emit(deleting);
    final result = await _meals.delete(id);
    if (isClosed) return;
    emit(switch (result) {
      Ok(value: final deleted) => DraftDeleted(deleted),
      Err() => deleting.copyWith(isSaving: false, saveFailed: true),
    });
  }

  /// Undo. It works after the page is closed, so it changes no state here.
  Future<bool> restore(DeletedMeal deleted) async {
    final result = await _meals.save(deleted.meal, photo: deleted.photo);
    return result is Ok;
  }
}
