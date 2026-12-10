import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/journal/presentation/cubit/load_status.dart';

class TodayState extends Equatable {
  const new({
    required this.day,
    this.status = LoadStatus.loading,
    this.meals = const [],
  });

  final DateTime day;
  final LoadStatus status;
  final List<Meal> meals;

  CalorieRange get calories => meals.map((meal) => meal.calories).total;

  @override
  List<Object> get props => [day, status, meals];
}

class TodayCubit extends Cubit<TodayState> {
  new(this._meals, {this._now = DateTime.now})
    : super(TodayState(day: _now())) {
    _watch();
  }

  final MealRepository _meals;
  final DateTime Function() _now;
  StreamSubscription<List<Meal>>? _subscription;

  void _watch() {
    unawaited(_subscription?.cancel());
    _subscription = _meals
        .watchDay(state.day)
        .listen(
          (meals) => emit(
            TodayState(day: state.day, status: LoadStatus.ready, meals: meals),
          ),
          onError: (_) =>
              emit(TodayState(day: state.day, status: LoadStatus.failed)),
        );
  }

  /// Called when the app returns to the screen, perhaps on the next day.
  void refreshDay() {
    final now = _now();
    final day = state.day;
    if (now.year == day.year && now.month == day.month && now.day == day.day) {
      return;
    }
    emit(TodayState(day: now));
    _watch();
  }

  Future<Uint8List?> photoOf(String mealId) => _meals.photoOf(mealId);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
