import 'package:equatable/equatable.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';

enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snack('Snack');

  new(this.label);

  final String label;

  /// A first guess from the clock. The user can change it.
  static MealType guessFor(DateTime time) => switch (time.hour) {
    >= 5 && < 11 => breakfast,
    >= 11 && < 16 => lunch,
    >= 18 && < 23 => dinner,
    _ => snack,
  };
}

/// Where the first version of a meal came from.
enum MealOrigin { ai, sample, manual }

class MealItem extends Equatable {
  const new({
    required this.id,
    required this.name,
    required this.portion,
    required this.calories,
  });

  final String id;
  final String name;
  final String portion;
  final CalorieRange calories;

  @override
  List<Object> get props => [id, name, portion, calories];
}

class Meal extends Equatable {
  const new({
    required this.id,
    required this.name,
    required this.type,
    required this.eatenAt,
    required this.items,
    required this.origin,
    this.note = '',
  });

  final String id;
  final String name;
  final MealType type;
  final DateTime eatenAt;
  final List<MealItem> items;
  final MealOrigin origin;
  final String note;

  CalorieRange get calories => items.map((item) => item.calories).total;

  @override
  List<Object> get props => [id, name, type, eatenAt, items, origin, note];
}
