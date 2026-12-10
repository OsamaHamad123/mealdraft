import 'package:equatable/equatable.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';

class JournalDay extends Equatable {
  const new(this.date, this.meals);

  /// Midnight, local time.
  final DateTime date;

  /// Earliest first, like the day itself.
  final List<Meal> meals;

  CalorieRange get calories => meals.map((meal) => meal.calories).total;

  /// Newest day first. Expects [meals] with the earliest first.
  static List<JournalDay> group(List<Meal> meals) {
    final days = <DateTime, List<Meal>>{};
    for (final meal in meals) {
      final time = meal.eatenAt;
      final date = DateTime(time.year, time.month, time.day);
      (days[date] ??= []).add(meal);
    }
    return [
      for (final MapEntry(key: date, value: meals)
          in days.entries.toList().reversed)
        JournalDay(date, meals),
    ];
  }

  @override
  List<Object> get props => [date, meals];
}
