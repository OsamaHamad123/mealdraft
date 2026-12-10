import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/calorie_text.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/core/widgets/page_frame.dart';
import 'package:mealdraft/features/journal/domain/journal_day.dart';
import 'package:mealdraft/features/journal/presentation/cubit/history_cubit.dart';
import 'package:mealdraft/features/journal/presentation/cubit/load_status.dart';
import 'package:mealdraft/features/journal/presentation/widgets/load_failed.dart';
import 'package:mealdraft/features/journal/presentation/widgets/meal_tile.dart';

class HistoryPage extends StatelessWidget {
  const new({required this.onOpenMeal, super.key});

  final ValueChanged<String> onOpenMeal;

  @override
  Widget build(BuildContext context) {
    final HistoryState(:status, :days) = context.watch<HistoryCubit>().state;
    if (status == LoadStatus.ready && days.isNotEmpty) {
      return PageFrame.list(
        title: 'History',
        maxWidth: 720,
        itemCount: days.length,
        itemBuilder: (context, index) =>
            _Day(days[index], onOpenMeal: onOpenMeal),
      );
    }
    return PageFrame(
      title: 'History',
      centered: true,
      child: switch (status) {
        LoadStatus.loading => const SizedBox.shrink(),
        LoadStatus.failed => const LoadFailed(),
        LoadStatus.ready => const EmptyMessage(
          title: 'No meals yet',
          body: 'Meals you save appear here, newest day first.',
        ),
      },
    );
  }
}

class _Day extends StatelessWidget {
  const new(this.day, {required this.onOpenMeal});

  final JournalDay day;
  final ValueChanged<String> onOpenMeal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<HistoryCubit>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Semantics(
              header: true,
              // A wrap, so large text moves the total below the date.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 16,
                children: [
                  Text(
                    _name(context, day.date),
                    style: theme.textTheme.titleLarge,
                  ),
                  CalorieText(
                    day.calories.low,
                    day.calories.high,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          for (final meal in day.meals)
            MealTile(
              key: ValueKey(meal.id),
              meal: meal,
              loadPhoto: () => cubit.photoOf(meal.id),
              onTap: () => onOpenMeal(meal.id),
            ),
        ],
      ),
    );
  }

  static String _name(BuildContext context, DateTime date) {
    final now = DateTime.now();
    if (date == DateTime(now.year, now.month, now.day)) return 'Today';
    if (date == DateTime(now.year, now.month, now.day - 1)) return 'Yesterday';
    return MaterialLocalizations.of(context).formatFullDate(date);
  }
}
