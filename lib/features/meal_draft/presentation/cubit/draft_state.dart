import 'package:equatable/equatable.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_draft.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

sealed class DraftState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

final class ChoosingPhoto extends DraftState {
  const new({this.problem, this.isLiveAiOff = false});

  final Failure? problem;

  /// The owner switched off the live AI on the server.
  final bool isLiveAiOff;

  @override
  List<Object?> get props => [problem, isLiveAiOff];
}

final class PreparingPhoto extends DraftState {
  const new();
}

final class AnalyzingPhoto extends DraftState {
  const new(this.photo);

  final MealPhoto photo;

  @override
  List<Object?> get props => [photo];
}

enum StopReason {
  notFood,
  unclear,
  limitReached,
  offline,
  timedOut,
  aiUnavailable,
  unexpected,
}

/// There is no draft from the AI. The user always has a way forward.
final class AnalysisStopped extends DraftState {
  const new(this.photo, this.reason, {this.resetsAt});

  final MealPhoto photo;
  final StopReason reason;

  /// Only for [StopReason.limitReached].
  final DateTime? resetsAt;

  @override
  List<Object?> get props => [photo, reason, resetsAt];
}

/// Reading a saved meal from the device.
final class OpeningMeal extends DraftState {
  const new();
}

/// An old link, or a meal that was deleted in another tab.
final class MealMissing extends DraftState {
  const new();
}

final class EditingDraft extends DraftState {
  const new(
    this.draft, {
    this.mealId,
    this.photo,
    this.isSample = false,
    this.aiAnswer,
    this.isReported = false,
    this.showErrors = false,
    this.isSaving = false,
    this.saveFailed = false,
    this.isChanged = false,
  });

  final MealDraft draft;

  /// Set when this meal is already saved.
  final String? mealId;
  final MealPhoto? photo;
  final bool isSample;

  /// What the live AI wrote, before any change by the user. Null for a
  /// sample, a saved meal and a form filled by hand.
  final SuggestedMeal? aiAnswer;
  final bool isReported;

  bool get isNew => mealId == null;

  /// Off until the first save, so nobody is scolded while still typing.
  final bool showErrors;
  final bool isSaving;
  final bool saveFailed;

  /// True once the user typed something worth a warning before leaving.
  final bool isChanged;

  EditingDraft copyWith({
    MealDraft? draft,
    bool? isReported,
    bool? showErrors,
    bool? isSaving,
    bool? saveFailed,
    bool? isChanged,
  }) => EditingDraft(
    draft ?? this.draft,
    mealId: mealId,
    photo: photo,
    isSample: isSample,
    aiAnswer: aiAnswer,
    isReported: isReported ?? this.isReported,
    showErrors: showErrors ?? this.showErrors,
    isSaving: isSaving ?? this.isSaving,
    saveFailed: saveFailed ?? this.saveFailed,
    isChanged: isChanged ?? this.isChanged,
  );

  @override
  List<Object?> get props => [
    draft,
    mealId,
    photo,
    isSample,
    aiAnswer,
    isReported,
    showErrors,
    isSaving,
    saveFailed,
    isChanged,
  ];
}

final class DraftSaved extends DraftState {
  const new({required this.isNew});

  final bool isNew;

  @override
  List<Object?> get props => [isNew];
}

final class DraftDeleted extends DraftState {
  const new(this.deleted);

  /// Kept so the user can undo. Null when the meal was already gone.
  final DeletedMeal? deleted;

  @override
  List<Object?> get props => [deleted];
}
