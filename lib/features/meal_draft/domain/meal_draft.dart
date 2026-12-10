import 'package:equatable/equatable.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';

/// One editable line. Calories may be empty while the user is typing.
class DraftItem extends Equatable {
  const new({
    required this.id,
    this.name = '',
    this.portion = '',
    this.low,
    this.high,
    this.doubt,
  });

  factory fromSuggestion(String id, SuggestedItem item) => DraftItem(
    id: id,
    name: item.name,
    portion: item.portion,
    low: item.calories.low,
    high: item.calories.high,
    doubt: item.doubt,
  );

  /// More than this in one line is a typing mistake, not a meal.
  static const maxCalories = 5000;

  final String id;
  final String name;
  final String portion;
  final int? low;
  final int? high;
  final String? doubt;

  bool get hasName => name.trim().isNotEmpty;

  /// Null until both numbers are there and make sense.
  CalorieRange? get calories {
    final (low, high) = (this.low, this.high);
    if (low == null || high == null) return null;
    if (low < 0 || low > high || high > maxCalories) return null;
    return CalorieRange(low, high);
  }

  bool get isValid => hasName && calories != null;

  /// Any edit by the user answers the AI's doubt.
  DraftItem edit({
    String? name,
    String? portion,
    int? Function()? low,
    int? Function()? high,
  }) => DraftItem(
    id: id,
    name: name ?? this.name,
    portion: portion ?? this.portion,
    low: low == null ? this.low : low(),
    high: high == null ? this.high : high(),
  );

  DraftItem confirm() => edit();

  @override
  List<Object?> get props => [id, name, portion, low, high, doubt];
}

class MealDraft extends Equatable {
  const new({
    required this.name,
    required this.type,
    required this.eatenAt,
    required this.items,
    required this.origin,
    this.note = '',
  });

  /// A saved meal, opened again to change it.
  factory fromMeal(Meal meal) => MealDraft(
    name: meal.name,
    type: meal.type,
    eatenAt: meal.eatenAt,
    origin: meal.origin,
    note: meal.note,
    items: [
      for (final item in meal.items)
        DraftItem(
          id: item.id,
          name: item.name,
          portion: item.portion,
          low: item.calories.low,
          high: item.calories.high,
        ),
    ],
  );

  final String name;
  final MealType type;
  final DateTime eatenAt;
  final List<DraftItem> items;
  final MealOrigin origin;
  final String note;

  bool get hasName => name.trim().isNotEmpty;

  bool get isValid =>
      hasName && items.isNotEmpty && items.every((item) => item.isValid);

  /// Counts only complete lines, so the total never shows a wrong number.
  CalorieRange get calories =>
      items.map((item) => item.calories).nonNulls.total;

  MealDraft copyWith({
    String? name,
    MealType? type,
    DateTime? eatenAt,
    List<DraftItem>? items,
    String? note,
  }) => MealDraft(
    name: name ?? this.name,
    type: type ?? this.type,
    eatenAt: eatenAt ?? this.eatenAt,
    items: items ?? this.items,
    origin: origin,
    note: note ?? this.note,
  );

  Meal toMeal(String id) {
    assert(isValid, 'Only a valid draft can become a meal');
    return Meal(
      id: id,
      name: name.trim(),
      type: type,
      eatenAt: eatenAt,
      origin: origin,
      note: note.trim(),
      items: [
        for (final item in items)
          MealItem(
            id: item.id,
            name: item.name.trim(),
            portion: item.portion.trim(),
            calories: item.calories!,
          ),
      ],
    );
  }

  @override
  List<Object> get props => [name, type, eatenAt, items, origin, note];
}
