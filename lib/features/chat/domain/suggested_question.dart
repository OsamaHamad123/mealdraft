import 'package:mealdraft/features/chat/domain/journal_summary.dart';
import 'package:mealdraft/features/journal/domain/journal_day.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';

/// Questions that the app can answer alone, from the saved meals. The chat
/// then works without the AI, with an honest label.
enum SuggestedQuestion {
  today('What did I eat today?'),
  highest('Which meal had the most calories this week?'),
  week('Show my last 7 days');

  new(this.text);

  final String text;

  static SuggestedQuestion? matching(String question) =>
      values.where((value) => value.text == question.trim()).firstOrNull;

  String answer(JournalSummary journal) => switch (this) {
    today => _today(journal),
    highest => _highest(journal),
    week => _week(journal),
  };

  static String _today(JournalSummary journal) {
    final today = journal.today;
    if (today == null) return 'No meals are saved for today yet.';
    String row(Meal meal) =>
        '- ${JournalSummary.clock(meal.eatenAt)}, ${meal.name}, '
        '${JournalSummary.kcal(meal.calories)}';
    return [
      'Today adds up to ${JournalSummary.kcal(today.calories)}:',
      ...today.meals.map(row),
    ].join('\n');
  }

  static String _highest(JournalSummary journal) {
    final meal = journal.highestOfWeek;
    if (meal == null) return 'No meals are saved for the last 7 days.';
    return '${meal.name} had the most, with '
        '${JournalSummary.kcal(meal.calories)} on '
        '${JournalSummary.date(meal.eatenAt)}.';
  }

  static String _week(JournalSummary journal) {
    final days = journal.lastWeek;
    if (days.isEmpty) return 'No meals are saved for the last 7 days.';
    final count = JournalSummary.mealsOn(
      journal.lastWeekMealCount,
      days.length,
    );
    final total = JournalSummary.kcal(journal.lastWeekCalories);
    String row(JournalDay day) =>
        '- ${JournalSummary.date(day.date)}: '
        '${JournalSummary.kcal(day.calories)}';
    return ['You saved $count, $total in total:', ...days.map(row)].join('\n');
  }
}
