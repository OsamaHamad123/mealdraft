import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/journal_day.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';

/// What the chat knows about the saved meals.
///
/// All totals are calculated here. AI models make mistakes when they add up
/// numbers, so the AI only copies and explains them.
class JournalSummary {
  /// Expects [meals] with the earliest first.
  new(List<Meal> meals, {required this.now})
    : _days = JournalDay.group([
        for (final meal in meals)
          // A meal planned for tomorrow was not eaten yet.
          if (meal.eatenAt.isBefore(_midnight(now, 1))) meal,
      ]);

  static const maxMeals = 30;

  /// The server refuses a longer text.
  static const maxLength = 12000;

  final DateTime now;

  /// Newest first. Days without a meal are left out.
  final List<JournalDay> _days;

  /// Null when nothing is saved for today.
  JournalDay? get today =>
      _days.where((day) => day.date == _midnight(now)).firstOrNull;

  /// Today and the six days before it, newest first.
  List<JournalDay> get lastWeek => [
    for (final day in _days)
      if (!day.date.isBefore(_midnight(now, -6))) day,
  ];

  CalorieRange get lastWeekCalories =>
      lastWeek.map((day) => day.calories).total;

  int get lastWeekMealCount =>
      lastWeek.fold(0, (count, day) => count + day.meals.length);

  /// Compared by the middle of the range.
  Meal? get highestOfWeek => _pick((a, b) => a > b);

  Meal? get lowestOfWeek => _pick((a, b) => a < b);

  Meal? _pick(bool Function(int a, int b) isBetter) {
    int middle(Meal meal) => meal.calories.low + meal.calories.high;
    final meals = lastWeek.expand((day) => day.meals);
    if (meals.isEmpty) return null;
    return meals.reduce(
      (best, meal) => isBetter(middle(meal), middle(best)) ? meal : best,
    );
  }

  /// The text that the AI reads. `contracts/chat_journal.txt` shows one.
  late final String text = _write();

  String _write() {
    if (_days.isEmpty) return '${_heading()}\n\nNo meals are saved yet.';

    final all = [for (final day in _days) ...day.meals.reversed];
    var shown = all.take(maxMeals).toList();
    while (true) {
      final text = _writeWith(shown, all.length - shown.length);
      if (text.length <= maxLength || shown.isEmpty) return text;
      shown = shown.sublist(0, shown.length - 1);
    }
  }

  String _writeWith(List<Meal> shown, int left) {
    return [
      _heading(),
      '',
      ..._weekRows(),
      '',
      'Meals by day, newest first:',
      for (final day in _days)
        if (shown.where((meal) => _midnight(meal.eatenAt) == day.date)
            case final meals when meals.isNotEmpty) ...[
          _dayRow(day),
          for (final meal in meals) ...[
            _mealRow(meal),
            for (final item in meal.items) _itemRow(item),
            if (meal.note.trim().isNotEmpty)
              '    Note: ${_line(meal.note, 120)}',
          ],
        ],
      if (left > 0) '(${_count(left, 'older meal')} not shown)',
    ].join('\n');
  }

  List<String> _weekRows() {
    final highest = highestOfWeek;
    if (highest == null) return ['Last 7 days: no meals saved'];
    final count = mealsOn(lastWeekMealCount, lastWeek.length);
    return [
      'Last 7 days: $count, ${kcal(lastWeekCalories)} in total',
      'Highest meal of the last 7 days: ${_short(highest)}',
      'Lowest meal of the last 7 days: ${_short(lowestOfWeek!)}',
    ];
  }

  /// The meals follow below, so "(yesterday)" stands close to what it means.
  String _dayRow(JournalDay day) =>
      '${date(day.date)}${_relative(day.date)}: '
      '${_count(day.meals.length, 'meal')}, ${kcal(day.calories)}';

  String _mealRow(Meal meal) =>
      '- ${clock(meal.eatenAt)}, ${meal.type.name}: '
      '${_line(meal.name, 80)}, ${kcal(meal.calories)}';

  String _itemRow(MealItem item) {
    final portion = _line(item.portion, 60);
    return [
      '    ${_line(item.name, 60)}',
      if (portion.isNotEmpty) portion,
      kcal(item.calories),
    ].join(', ');
  }

  String _heading() => 'Now: ${date(now)}, ${clock(now)}';

  String _short(Meal meal) =>
      '${_line(meal.name, 80)}, ${kcal(meal.calories)}, '
      '${date(meal.eatenAt)}';

  String _relative(DateTime day) {
    if (day == _midnight(now)) return ' (today)';
    if (day == _midnight(now, -1)) return ' (yesterday)';
    return '';
  }

  static String mealsOn(int meals, int days) =>
      '${_count(meals, 'meal')} on ${_count(days, 'day')}';

  static String kcal(CalorieRange range) => range.low == range.high
      ? '${range.low} kcal'
      : '${range.low}–${range.high} kcal';

  static String date(DateTime time) =>
      '${_weekdays[time.weekday - 1]} ${time.day} '
      '${_months[time.month - 1]} ${time.year}';

  static String clock(DateTime time) =>
      '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';

  static String _count(int count, String word) =>
      '$count $word${count == 1 ? '' : 's'}';

  /// The user's text as one line, so it can't look like another row.
  static String _line(String text, int maxLength) {
    final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (line.runes.length <= maxLength) return line;
    return '${String.fromCharCodes(line.runes.take(maxLength))}…';
  }

  static DateTime _midnight(DateTime time, [int daysLater = 0]) =>
      DateTime(time.year, time.month, time.day + daysLater);

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
}
