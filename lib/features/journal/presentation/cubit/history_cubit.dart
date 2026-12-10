import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mealdraft/features/journal/domain/journal_day.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/journal/presentation/cubit/load_status.dart';

class HistoryState extends Equatable {
  const new({this.status = LoadStatus.loading, this.days = const []});

  final LoadStatus status;

  /// Newest first. Days without a meal are left out.
  final List<JournalDay> days;

  @override
  List<Object> get props => [status, days];
}

class HistoryCubit extends Cubit<HistoryState> {
  new(this._meals) : super(const HistoryState()) {
    _subscription = _meals.watchAll().listen(
      (meals) => emit(
        HistoryState(status: LoadStatus.ready, days: JournalDay.group(meals)),
      ),
      onError: (_) => emit(const HistoryState(status: LoadStatus.failed)),
    );
  }

  final MealRepository _meals;
  late final StreamSubscription<List<Meal>> _subscription;

  Future<Uint8List?> photoOf(String mealId) => _meals.photoOf(mealId);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
