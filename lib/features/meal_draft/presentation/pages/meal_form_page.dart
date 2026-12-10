import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_state.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/choose_photo_view.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/draft_form.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/stopped_view.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/waiting_view.dart';

/// Writes a new meal, or changes a saved one.
class MealFormPage extends StatelessWidget {
  const new({required this.title, required this.onClose, super.key});

  final String title;

  /// Leaves this page. The router decides where to go.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DraftCubit, DraftState>(
      listener: (context, state) {
        switch (state) {
          case DraftSaved(:final isNew):
            _say(context, isNew ? 'Meal saved' : 'Changes saved');
            onClose();
          case DraftDeleted(:final deleted):
            _sayDeleted(context, deleted);
            onClose();
          case _:
        }
      },
      builder: (context, state) => PopScope(
        canPop: !(state is EditingDraft && state.isChanged),
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final leave = await showDialog<bool>(
            context: context,
            builder: (_) =>
                _LeaveDialog(isNew: state is EditingDraft && state.isNew),
          );
          if (leave ?? false) onClose();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              if (state is EditingDraft && !state.isNew)
                IconButton(
                  onPressed: state.isSaving
                      ? null
                      : context.read<DraftCubit>().delete,
                  tooltip: 'Delete this meal',
                  icon: const Icon(Icons.delete_outline),
                ),
              const SizedBox(width: 8),
            ],
            // A shared link to this page has nothing behind it.
            leading: Navigator.of(context).canPop()
                ? null
                : CloseButton(onPressed: onClose),
          ),
          body: switch (state) {
            ChoosingPhoto(:final problem) => ChoosePhotoView(problem: problem),
            PreparingPhoto() => const WaitingView(),
            AnalyzingPhoto(:final photo) => WaitingView(photo: photo),
            AnalysisStopped(:final photo, :final reason, :final resetsAt) =>
              StoppedView(photo: photo, reason: reason, resetsAt: resetsAt),
            EditingDraft() => DraftForm(state),
            MealMissing() => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: EmptyMessage(
                  title: 'This meal is not here',
                  body: 'It was deleted, or saved on another device.',
                  action: FilledButton(
                    onPressed: onClose,
                    child: const Text('Go back'),
                  ),
                ),
              ),
            ),
            OpeningMeal() ||
            DraftSaved() ||
            DraftDeleted() => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }

  static void _say(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  static void _sayDeleted(BuildContext context, DeletedMeal? deleted) {
    if (deleted == null) return _say(context, 'Meal deleted');
    final cubit = context.read<DraftCubit>();
    // Taken now: on undo this page is already gone.
    final messenger = ScaffoldMessenger.of(context);
    Future<void> undo() async {
      if (await cubit.restore(deleted)) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('The meal could not be brought back')),
      );
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          // With a button it would stay until tapped, over the page.
          persist: false,
          duration: const Duration(seconds: 8),
          content: Text('Deleted ${deleted.meal.name}'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => unawaited(undo()),
          ),
        ),
      );
  }
}

class _LeaveDialog extends StatelessWidget {
  const new({required this.isNew});

  final bool isNew;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(isNew ? 'Discard this meal?' : 'Discard your changes?'),
    content: Text(isNew ? 'It is not saved yet.' : 'The meal stays as it was.'),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Keep editing'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Discard'),
      ),
    ],
  );
}
