import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/photo_plate.dart';

class WaitingView extends StatelessWidget {
  const new({this.photo, super.key});

  /// Null while the photo itself is still being opened.
  final MealPhoto? photo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            PhotoPlate(photo: photo, isWaiting: true),
            const SizedBox(height: 32),
            Semantics(
              liveRegion: true,
              child: EmptyMessage(
                title: photo == null ? 'Opening the photo' : 'Writing a draft',
                body: photo == null
                    ? 'We make it smaller and remove its location data.'
                    : 'Looking for each item on the plate.',
              ),
            ),
            if (photo != null) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: context.read<DraftCubit>().fillByHand,
                child: const Text('Skip and fill in by hand'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
