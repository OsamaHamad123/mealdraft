import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/app_theme.dart';
import 'package:mealdraft/core/theme/enamel_colors.dart';
import 'package:mealdraft/core/widgets/breakpoints.dart';
import 'package:mealdraft/core/widgets/calorie_text.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/core/widgets/enamel_plate.dart';
import 'package:mealdraft/core/widgets/page_frame.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/presentation/cubit/load_status.dart';
import 'package:mealdraft/features/journal/presentation/cubit/today_cubit.dart';
import 'package:mealdraft/features/journal/presentation/widgets/load_failed.dart';
import 'package:mealdraft/features/journal/presentation/widgets/meal_tile.dart';

class TodayPage extends StatefulWidget {
  const new({required this.onAddMeal, required this.onOpenMeal, super.key});

  final VoidCallback onAddMeal;
  final ValueChanged<String> onOpenMeal;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: context.read<TodayCubit>().refreshDay,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = context.watch<TodayCubit>().state;
    if (today.status != LoadStatus.ready) {
      return PageFrame(
        title: 'Today',
        subtitle: MaterialLocalizations.of(context).formatFullDate(today.day),
        centered: true,
        // Reading the device takes a moment. An empty plate would be a lie.
        child: today.status == LoadStatus.failed
            ? const LoadFailed()
            : const SizedBox.shrink(),
      );
    }

    final twoColumns = MediaQuery.sizeOf(context).width >= Breakpoints.desktop;
    final isEmpty = today.meals.isEmpty;
    final plateSize = switch ((twoColumns, isEmpty)) {
      (true, true) => 400.0,
      (true, false) => 340.0,
      (false, true) => 280.0,
      (false, false) => 220.0,
    };

    final plate = _TotalPlate(today.calories, size: plateSize);
    final side = isEmpty
        ? _EmptyDay(onAddMeal: widget.onAddMeal, alignStart: twoColumns)
        : _Meals(
            today,
            onAddMeal: widget.onAddMeal,
            onOpenMeal: widget.onOpenMeal,
          );

    return PageFrame(
      title: 'Today',
      subtitle: MaterialLocalizations.of(context).formatFullDate(today.day),
      centered: isEmpty,
      child: twoColumns
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: isEmpty
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                plate,
                const SizedBox(width: 56),
                Flexible(child: side),
              ],
            )
          : Column(children: [plate, const SizedBox(height: 32), side]),
    );
  }
}

class _TotalPlate extends StatelessWidget {
  const new(this.calories, {required this.size});

  final CalorieRange calories;
  final double size;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return EnamelPlate(
      size: size,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CalorieText(
            calories.low,
            calories.high,
            showUnit: false,
            style: text.displayLarge?.copyWith(
              fontFamily: AppTheme.headingFont,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
          Text('kcal today', style: text.titleLarge),
        ],
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const new({required this.onAddMeal, required this.alignStart});

  final VoidCallback onAddMeal;
  final bool alignStart;

  @override
  Widget build(BuildContext context) => EmptyMessage(
    alignment: alignStart
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center,
    title: 'Your plate is empty',
    body:
        'Take a photo of your meal. The AI writes a draft, '
        'and you correct it before saving.',
    action: _AddButton(onPressed: onAddMeal),
  );
}

class _Meals extends StatelessWidget {
  const new(this.today, {required this.onAddMeal, required this.onOpenMeal});

  final TodayState today;
  final VoidCallback onAddMeal;
  final ValueChanged<String> onOpenMeal;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TodayCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final meal in today.meals)
          MealTile(
            key: ValueKey(meal.id),
            meal: meal,
            loadPhoto: () => cubit.photoOf(meal.id),
            onTap: () => onOpenMeal(meal.id),
          ),
        const SizedBox(height: 16),
        _AddButton(onPressed: onAddMeal),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final enamel = EnamelColors.of(context);
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: enamel.yolk,
        foregroundColor: enamel.onYolk,
      ),
      icon: const Icon(Icons.add),
      label: const Text('Add a meal'),
    );
  }
}
