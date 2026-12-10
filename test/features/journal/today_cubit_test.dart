import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/features/journal/data/in_memory_meal_repository.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/presentation/cubit/today_cubit.dart';

void main() {
  Meal meal(String id, DateTime time) => Meal(
    id: id,
    name: id,
    type: MealType.snack,
    eatenAt: time,
    origin: MealOrigin.manual,
    items: const [
      MealItem(
        id: 'i',
        name: 'Apple',
        portion: '1',
        calories: CalorieRange(70, 100),
      ),
    ],
  );

  test("shows only today's meals, earliest first, with the total", () async {
    final repository = InMemoryMealRepository();
    final cubit = TodayCubit(repository, now: () => DateTime(2026, 12, 10, 20));
    await pumpEventQueue();
    await repository.save(meal('late', DateTime(2026, 12, 10, 19)));
    await repository.save(meal('early', DateTime(2026, 12, 10, 8)));
    await repository.save(meal('yesterday', DateTime(2026, 12, 9, 23, 59)));
    await pumpEventQueue();

    expect(cubit.state.meals.map((meal) => meal.id), ['early', 'late']);
    expect(cubit.state.calories, const CalorieRange(140, 200));
    await cubit.close();
  });

  test('after midnight the page moves to the new day', () async {
    var now = DateTime(2026, 12, 10, 23);
    final repository = InMemoryMealRepository();
    final cubit = TodayCubit(repository, now: () => now);
    await repository.save(meal('dinner', now));
    await pumpEventQueue();
    expect(cubit.state.meals, hasLength(1));

    now = DateTime(2026, 12, 11, 7);
    cubit.refreshDay();
    await pumpEventQueue();
    expect(cubit.state.meals, isEmpty);
    expect(cubit.state.day, now);
    await cubit.close();
  });
}
