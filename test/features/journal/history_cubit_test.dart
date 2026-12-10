import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/presentation/cubit/history_cubit.dart';
import 'package:mealdraft/features/journal/presentation/cubit/load_status.dart';
import 'package:mealdraft/features/journal/presentation/cubit/today_cubit.dart';

import '../../helpers/in_memory_meal_repository.dart';
import '../../helpers/meals.dart';

class _BrokenRepository extends InMemoryMealRepository {
  @override
  Stream<List<Meal>> watchAll() => Stream.error(Exception('no storage'));

  @override
  Stream<List<Meal>> watchDay(DateTime day) => watchAll();
}

void main() {
  test('groups by day, newest day first, with a total per day', () async {
    final meals = InMemoryMealRepository();
    await meals.save(aMeal('old', at: DateTime(2025, 12, 31, 23)));
    await meals.save(aMeal('dinner', at: DateTime(2026, 12, 9, 19)));
    await meals.save(aMeal('breakfast', at: DateTime(2026, 12, 9, 8)));
    final cubit = HistoryCubit(meals);
    expect(cubit.state.status, LoadStatus.loading);
    await pumpEventQueue();

    final days = cubit.state.days;
    expect(days.map((day) => day.date), [
      DateTime(2026, 12, 9),
      DateTime(2025, 12, 31),
    ]);
    expect(days.first.meals.map((meal) => meal.id), ['breakfast', 'dinner']);
    expect(days.first.calories, const CalorieRange(140, 200));
    await cubit.close();
  });

  test('unreadable storage is not shown as an empty day', () async {
    final history = HistoryCubit(_BrokenRepository());
    final today = TodayCubit(_BrokenRepository());
    await pumpEventQueue();
    expect(history.state.status, LoadStatus.failed);
    expect(today.state.status, LoadStatus.failed);
    await history.close();
    await today.close();
  });
}
