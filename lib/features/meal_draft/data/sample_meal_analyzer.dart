import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

/// Answers without any AI. It knows only our own photos: inventing a result
/// for the user's photo would be a lie, so it says the AI is not available.
class SampleMealAnalyzer implements MealAnalyzer {
  const new({this.delay = const Duration(milliseconds: 1800)});

  /// Long enough to show the waiting state that the real AI will have.
  final Duration delay;

  @override
  bool get sendsPhotos => false;

  @override
  Future<Result<MealAnalysis>> analyze(MealPhoto photo) async {
    await Future<void>.delayed(delay);
    return switch (photo.sample) {
      SamplePhoto.breakfast => const Ok(MealFound(_breakfast, isSample: true)),
      SamplePhoto.curry => const Ok(MealFound(_curry, isSample: true)),
      SamplePhoto.spaghetti => const Ok(MealFound(_spaghetti, isSample: true)),
      SamplePhoto.earbuds => const Ok(NotFood()),
      null => const Err(ServiceDown()),
    };
  }
}

const _breakfast = SuggestedMeal(
  name: 'Smoked salmon and eggs on toast',
  items: [
    SuggestedItem(
      name: 'White toast',
      portion: '1 slice',
      calories: CalorieRange(80, 120),
    ),
    SuggestedItem(
      name: 'Scrambled eggs',
      portion: 'about 2 eggs',
      calories: CalorieRange(150, 230),
    ),
    SuggestedItem(
      name: 'Smoked salmon',
      portion: 'about 50 g',
      calories: CalorieRange(60, 100),
    ),
    SuggestedItem(
      name: 'Chopped nuts',
      portion: 'small handful',
      calories: CalorieRange(60, 140),
      doubt: 'These could be nuts, seeds or crumbs.',
    ),
  ],
);

const _curry = SuggestedMeal(
  name: 'Butter chicken with rice',
  items: [
    SuggestedItem(
      name: 'Butter chicken',
      portion: '1 small bowl',
      calories: CalorieRange(350, 550),
      doubt: 'The sauce hides how much butter and cream is inside.',
    ),
    SuggestedItem(
      name: 'Steamed rice',
      portion: 'about 1 cup',
      calories: CalorieRange(200, 260),
    ),
    SuggestedItem(
      name: 'Onion and tomato salad',
      portion: '1 small bowl',
      calories: CalorieRange(15, 40),
    ),
    SuggestedItem(
      name: 'Chilli sauce',
      portion: '1 small dish',
      calories: CalorieRange(5, 30),
    ),
  ],
);

const _spaghetti = SuggestedMeal(
  name: 'Spaghetti bolognese',
  items: [
    SuggestedItem(
      name: 'Cooked spaghetti',
      portion: 'about 1.5 cups',
      calories: CalorieRange(280, 360),
    ),
    SuggestedItem(
      name: 'Tomato meat sauce',
      portion: 'about 1 cup',
      calories: CalorieRange(180, 320),
      doubt: 'A photo cannot show if the sauce has meat or how oily it is.',
    ),
    SuggestedItem(
      name: 'Grated cheese',
      portion: 'small handful',
      calories: CalorieRange(80, 140),
    ),
  ],
);
