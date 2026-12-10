import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_state.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/choose_photo_view.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/draft_form.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/stopped_view.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/waiting_view.dart';

class AddMealPage extends StatelessWidget {
  const new({required this.onClose, super.key});

  /// Leaves this page. The router decides where to go.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DraftCubit, DraftState>(
      listenWhen: (_, state) => state is DraftSaved,
      listener: (context, _) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Meal saved')));
        onClose();
      },
      builder: (context, state) => PopScope(
        canPop: !(state is EditingDraft && state.isChanged),
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final leave = await showDialog<bool>(
            context: context,
            builder: (_) => const _LeaveDialog(),
          );
          if (leave ?? false) onClose();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Add a meal'),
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
            DraftSaved() => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}

class _LeaveDialog extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Discard this meal?'),
    content: const Text('Your changes are not saved.'),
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
