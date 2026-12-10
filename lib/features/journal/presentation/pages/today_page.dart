import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/app_theme.dart';
import 'package:mealdraft/core/theme/enamel_colors.dart';
import 'package:mealdraft/core/widgets/breakpoints.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/core/widgets/enamel_plate.dart';
import 'package:mealdraft/core/widgets/page_frame.dart';

class TodayPage extends StatelessWidget {
  const new({required this.onAddMeal, super.key});

  final VoidCallback onAddMeal;

  @override
  Widget build(BuildContext context) {
    final twoColumns = MediaQuery.sizeOf(context).width >= Breakpoints.desktop;
    final text = Theme.of(context).textTheme;
    final enamel = EnamelColors.of(context);
    final date = MaterialLocalizations.of(context)
        .formatFullDate(DateTime.now());

    final plate = EnamelPlate(
      size: twoColumns ? 400 : 280,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '0',
            style: text.displayLarge?.copyWith(
              fontFamily: AppTheme.headingFont,
              fontWeight: FontWeight.w600,
              fontFeatures: AppTheme.numberFeatures,
              height: 1,
            ),
          ),
          Text('kcal today', style: text.titleMedium),
        ],
      ),
    );

    final message = EmptyMessage(
      alignment: twoColumns
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      title: 'Your plate is empty',
      body:
          'Take a photo of your meal. The AI writes a draft, '
          'and you correct it before saving.',
      action: FilledButton.icon(
        onPressed: onAddMeal,
        style: FilledButton.styleFrom(
          backgroundColor: enamel.yolk,
          foregroundColor: enamel.onYolk,
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add a meal'),
      ),
    );

    return PageFrame(
      title: 'Today',
      subtitle: date,
      centered: true,
      child: twoColumns
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                plate,
                const SizedBox(width: 64),
                Flexible(child: message),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [plate, const SizedBox(height: 32), message],
            ),
    );
  }
}
