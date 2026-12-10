import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_state.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/photo_plate.dart';

class StoppedView extends StatelessWidget {
  const new({required this.photo, required this.reason, super.key});

  final MealPhoto photo;
  final StopReason reason;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DraftCubit>();
    final (title, body) = switch (reason) {
      StopReason.notFood => (
        'We see no meal here',
        'This photo does not seem to show food. Choose another one, or fill '
            'in the meal yourself.',
      ),
      StopReason.unclear => (
        'This photo is hard to read',
        'Try again with more light and the whole plate in view.',
      ),
      StopReason.aiUnavailable => (
        'The AI is not available now',
        'Your photo is fine. Fill in the meal yourself, or try a sample '
            'photo to see how a draft looks.',
      ),
      StopReason.unexpected => (
        'Something went wrong',
        'We could not write a draft. Your photo is still here.',
      ),
    };
    final canRetry =
        reason == StopReason.aiUnavailable || reason == StopReason.unexpected;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            PhotoPlate(photo: photo, isWaiting: false),
            const SizedBox(height: 32),
            Semantics(
              liveRegion: true,
              child: EmptyMessage(title: title, body: body),
            ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton(
                  onPressed: cubit.fillByHand,
                  child: const Text('Fill in by hand'),
                ),
                if (canRetry)
                  OutlinedButton(
                    onPressed: () => cubit.analyze(photo),
                    child: const Text('Try again'),
                  ),
                OutlinedButton(
                  onPressed: cubit.startOver,
                  child: const Text('Choose another photo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
