import 'package:equatable/equatable.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

abstract interface class MealAnalyzer {
  /// True when photos leave the device. The screen must say so before that.
  bool get sendsPhotos;

  Future<Result<MealAnalysis>> analyze(MealPhoto photo);
}

/// "Not food" and "can't tell" are honest answers, not errors.
sealed class MealAnalysis {
  const new();
}

final class MealFound extends MealAnalysis {
  const new(this.meal, {required this.isSample});

  final SuggestedMeal meal;

  /// True for a saved answer. The screen must say so.
  final bool isSample;
}

final class NotFood extends MealAnalysis {
  const new();
}

final class PhotoUnclear extends MealAnalysis {
  const new();
}

class SuggestedMeal extends Equatable {
  const new({required this.name, required this.items});

  final String name;
  final List<SuggestedItem> items;

  @override
  List<Object> get props => [name, items];
}

class SuggestedItem extends Equatable {
  const new({
    required this.name,
    required this.portion,
    required this.calories,
    this.doubt,
  });

  final String name;
  final String portion;
  final CalorieRange calories;

  /// Why the AI is unsure about this item, or null when it is confident.
  final String? doubt;

  @override
  List<Object?> get props => [name, portion, calories, doubt];
}
