import 'package:equatable/equatable.dart';

/// A photo can't give one exact number, so calories are always a range.
class CalorieRange extends Equatable {
  const new(this.low, this.high);

  static const zero = CalorieRange(0, 0);

  final int low;
  final int high;

  CalorieRange operator +(CalorieRange other) =>
      CalorieRange(low + other.low, high + other.high);

  @override
  List<Object> get props => [low, high];
}

extension CalorieTotal on Iterable<CalorieRange> {
  CalorieRange get total =>
      fold(CalorieRange.zero, (sum, range) => sum + range);
}
