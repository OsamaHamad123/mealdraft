import 'package:equatable/equatable.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_draft.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

sealed class DraftState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

final class ChoosingPhoto extends DraftState {
  const new({this.problem});

  final Failure? problem;

  @override
  List<Object?> get props => [problem];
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

final class EditingDraft extends DraftState {
  const new(
    this.draft, {
    this.photo,
    this.isSample = false,
    this.showErrors = false,
    this.isSaving = false,
    this.saveFailed = false,
    this.isChanged = false,
  });

  final MealDraft draft;
  final MealPhoto? photo;
  final bool isSample;

  /// Off until the first save, so nobody is scolded while still typing.
  final bool showErrors;
  final bool isSaving;
  final bool saveFailed;

  /// True once the user typed something worth a warning before leaving.
  final bool isChanged;

  EditingDraft copyWith({
    MealDraft? draft,
    bool? showErrors,
    bool? isSaving,
    bool? saveFailed,
    bool? isChanged,
  }) => EditingDraft(
    draft ?? this.draft,
    photo: photo,
    isSample: isSample,
    showErrors: showErrors ?? this.showErrors,
    isSaving: isSaving ?? this.isSaving,
    saveFailed: saveFailed ?? this.saveFailed,
    isChanged: isChanged ?? this.isChanged,
  );

  @override
  List<Object?> get props => [
    draft,
    photo,
    isSample,
    showErrors,
    isSaving,
    saveFailed,
    isChanged,
  ];
}

final class DraftSaved extends DraftState {
  const new();
}
