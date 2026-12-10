import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/enamel_colors.dart';
import 'package:mealdraft/core/widgets/enamel_plate.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

/// The user's photo served on the plate, with a yolk ring while we wait.
class PhotoPlate extends StatelessWidget {
  const new({required this.isWaiting, this.photo, super.key});

  static const _size = 260.0;

  final MealPhoto? photo;
  final bool isWaiting;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const EnamelPlate(size: _size),
          if (photo case final photo?)
            ClipOval(
              child: Image.memory(
                photo.jpeg,
                width: _size * 0.8,
                height: _size * 0.8,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                semanticLabel: 'Your photo',
              ),
            ),
          if (isWaiting)
            SizedBox.square(
              dimension: _size * 0.88,
              child: CircularProgressIndicator(
                strokeWidth: 5,
                strokeCap: StrokeCap.round,
                color: EnamelColors.of(context).yolk,
              ),
            ),
        ],
      ),
    );
  }
}
