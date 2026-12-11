import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/theme/enamel_colors.dart';
import 'package:mealdraft/core/widgets/breakpoints.dart';
import 'package:mealdraft/core/widgets/notice.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';

class ChoosePhotoView extends StatelessWidget {
  const new({this.problem, super.key});

  final Failure? problem;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DraftCubit>();
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.rail;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (problem case final problem?) ...[
                Notice(_explain(problem), kind: NoticeKind.problem),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (cubit.hasCamera)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: EnamelColors.of(context).yolk,
                        foregroundColor: EnamelColors.of(context).onYolk,
                      ),
                      onPressed: cubit.takePhoto,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Take a photo'),
                    ),
                  FilledButton.icon(
                    onPressed: cubit.chooseFromGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Choose a photo'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 52),
                    ),
                    onPressed: cubit.fillByHand,
                    child: const Text('Fill in by hand'),
                  ),
                ],
              ),
              if (cubit.sendsPhotos || cubit.isLiveAiOff) ...[
                const SizedBox(height: 12),
                Text(
                  cubit.sendsPhotos
                      ? "Your photo goes to Google's AI to write the draft. "
                            'We remove its location first, and we do not keep '
                            'it.'
                      : 'The live AI is switched off now. The photos below '
                            'have saved answers, and you can fill in a meal by '
                            'hand.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 36),
              Text('No meal nearby?', style: theme.textTheme.titleLarge),
              Text(
                cubit.sendsPhotos
                    ? 'Try one of these photos.'
                    : 'Try one of these. They have saved answers, not live '
                          'AI.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: wide ? 4 : 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final sample in SamplePhoto.values)
                    _SampleTile(sample, onTap: () => cubit.useSample(sample)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _explain(Failure failure) => switch (failure) {
    PhotoRejected() =>
      'We could not read this file as a photo. Try a JPEG or PNG.',
    PhotoAccessDenied() =>
      'The app has no access to the camera or photos. You can allow it in '
          'your phone settings, or fill in the meal by hand.',
    Offline() ||
    TimedOut() ||
    LimitReached() ||
    ServiceDown() ||
    Unexpected() => 'The photo did not open. Try again, or choose another one.',
  };
}

class _SampleTile extends StatelessWidget {
  const new(this.sample, {required this.onTap});

  final SamplePhoto sample;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = switch (sample) {
      SamplePhoto.breakfast => 'Salmon and eggs on toast',
      SamplePhoto.curry => 'Curry with rice',
      SamplePhoto.spaghetti => 'Spaghetti',
      SamplePhoto.earbuds => 'Not a meal',
    };
    return Semantics(
      button: true,
      label: 'Try sample photo: $label',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(12),
        child: Ink.image(
          image: AssetImage('assets/samples/${sample.name}.jpg'),
          fit: BoxFit.cover,
          child: InkWell(onTap: onTap),
        ),
      ),
    );
  }
}
