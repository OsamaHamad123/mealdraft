import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/app_theme.dart';

/// Shows a calorie range the same way everywhere, and reads it out well.
class CalorieText extends StatelessWidget {
  const new(this.low, this.high, {this.style, this.showUnit = true, super.key});

  final int low;
  final int high;
  final TextStyle? style;
  final bool showUnit;

  @override
  Widget build(BuildContext context) {
    final range = low == high ? '$low' : '$low–$high';
    final spoken = low == high ? '$low' : '$low to $high';
    return Text(
      showUnit ? '$range kcal' : range,
      semanticsLabel: '$spoken kilocalories',
      style: (style ?? Theme.of(context).textTheme.titleMedium)?.copyWith(
        fontFeatures: AppTheme.numberFeatures,
      ),
    );
  }
}
