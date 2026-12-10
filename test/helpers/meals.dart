import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';

Meal aMeal(
  String id, {
  required DateTime at,
  String? name,
  MealOrigin origin = MealOrigin.manual,
  List<MealItem>? items,
}) => Meal(
  id: id,
  name: name ?? id,
  type: MealType.snack,
  eatenAt: at,
  origin: origin,
  items:
      items ??
      [
        MealItem(
          id: '$id-apple',
          name: 'Apple',
          portion: '1',
          calories: const CalorieRange(70, 100),
        ),
      ],
);
