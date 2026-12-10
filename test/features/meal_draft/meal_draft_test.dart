import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_draft.dart';

void main() {
  const rice = DraftItem(id: '1', name: 'Rice', low: 200, high: 260);

  group('an item is valid', () {
    for (final (why, item, valid) in [
      ('with a name and a range', rice, true),
      (
        'with two equal numbers',
        const DraftItem(id: '1', name: 'Egg', low: 70, high: 70),
        true,
      ),
      (
        'with zero calories',
        const DraftItem(id: '1', name: 'Water', low: 0, high: 0),
        true,
      ),
      (
        'not without a name',
        const DraftItem(id: '1', name: '  ', low: 1, high: 2),
        false,
      ),
      (
        'not with a missing number',
        const DraftItem(id: '1', name: 'Rice', low: 200),
        false,
      ),
      (
        'not with the numbers reversed',
        const DraftItem(id: '1', name: 'Rice', low: 260, high: 200),
        false,
      ),
      (
        'not with an impossible number',
        const DraftItem(id: '1', name: 'Rice', low: 1, high: 5001),
        false,
      ),
    ]) {
      test(why, () => expect(item.isValid, valid));
    }
  });

  test('an edit can clear a number and answers the doubt', () {
    const doubtful = DraftItem(
      id: '1',
      name: 'Sauce',
      low: 10,
      high: 20,
      doubt: 'Hidden oil',
    );
    final edited = doubtful.edit(low: () => null);
    expect(edited.low, isNull);
    expect(edited.high, 20);
    expect(edited.doubt, isNull);
  });

  MealDraft draftWith(List<DraftItem> items, {String name = 'Lunch box'}) =>
      MealDraft(
        name: name,
        type: MealType.lunch,
        eatenAt: DateTime(2026, 12, 10, 13),
        origin: MealOrigin.ai,
        items: items,
      );

  test('the total skips lines that are not complete', () {
    final draft = draftWith([rice, const DraftItem(id: '2', low: 500)]);
    expect(draft.calories, const CalorieRange(200, 260));
  });

  test('a draft needs a name and at least one valid item', () {
    expect(draftWith([rice]).isValid, isTrue);
    expect(draftWith([]).isValid, isFalse);
    expect(draftWith([rice], name: ' ').isValid, isFalse);
  });

  test('a saved meal has clean text', () {
    final meal = draftWith([
      rice.edit(name: ' Rice '),
    ], name: ' Box ').toMeal('m1');
    expect(meal.name, 'Box');
    expect(meal.items.single.name, 'Rice');
    expect(meal.calories, const CalorieRange(200, 260));
  });

  test('the meal type is guessed from the clock', () {
    MealType at(int hour) => MealType.guessFor(DateTime(2026, 1, 1, hour));
    expect(at(4), MealType.snack);
    expect(at(5), MealType.breakfast);
    expect(at(11), MealType.lunch);
    expect(at(16), MealType.snack);
    expect(at(18), MealType.dinner);
    expect(at(23), MealType.snack);
  });
}
