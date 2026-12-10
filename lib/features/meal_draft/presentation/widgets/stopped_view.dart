import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_state.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/photo_plate.dart';

class StoppedView extends StatelessWidget {
  const new({
    required this.photo,
    required this.reason,
    this.resetsAt,
    super.key,
  });

  final MealPhoto photo;
  final StopReason reason;
  final DateTime? resetsAt;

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
      StopReason.limitReached => (
        "Today's AI drafts are used up",
        '${_whenNew(context)} Until then, fill in the meal yourself, or try '
            'a sample photo.',
      ),
      StopReason.offline => (
        'We cannot reach the server',
        'Check your internet connection. Your photo is still here.',
      ),
      StopReason.timedOut => (
        'This is taking too long',
        'The AI did not answer in time. Your photo is still here.',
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
    final canRetry = switch (reason) {
      StopReason.offline ||
      StopReason.timedOut ||
      StopReason.aiUnavailable ||
      StopReason.unexpected => true,
      // The same photo would get the same answer.
      StopReason.notFood ||
      StopReason.unclear ||
      StopReason.limitReached => false,
    };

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

  /// The limit restarts at midnight UTC, so the user needs their own time.
  String _whenNew(BuildContext context) {
    final time = resetsAt?.toLocal();
    if (time == null) return 'New ones come tomorrow.';
    final clock = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(time));
    return 'New ones come at $clock.';
  }
}
