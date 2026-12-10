import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/calorie_text.dart';
import 'package:mealdraft/core/widgets/notice.dart';
import 'package:mealdraft/core/widgets/report_button.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_draft.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_state.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/item_editor.dart';
import 'package:mealdraft/features/meal_draft/presentation/widgets/ticket.dart';

class DraftForm extends StatelessWidget {
  const new(this.state, {super.key});

  final EditingDraft state;

  @override
  Widget build(BuildContext context) {
    final ticket = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isSample) ...[
          const Notice('Sample answer, not live AI. You can edit everything.'),
          const SizedBox(height: 12),
        ],
        Ticket(child: _Fields(state)),
        if (state.aiAnswer != null)
          Align(
            alignment: Alignment.centerLeft,
            child: ReportButton(
              isReported: state.isReported,
              onReport: context.read<DraftCubit>().report,
            ),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 900;
              final photo = state.photo;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: twoColumns && photo != null ? 1080 : 600,
                    ),
                    child: twoColumns && photo != null
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 4,
                                child: _Photo(photo, aspectRatio: 4 / 3),
                              ),
                              const SizedBox(width: 32),
                              Expanded(flex: 5, child: ticket),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (photo != null) ...[
                                _Photo(photo, aspectRatio: 2),
                                const SizedBox(height: 12),
                              ],
                              ticket,
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
        _SaveBar(state),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const new(this.photo, {required this.aspectRatio});

  final MealPhoto photo;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: Image.memory(
        photo.jpeg,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        semanticLabel: 'Your photo',
      ),
    ),
  );
}

class _Fields extends StatelessWidget {
  const new(this.state);

  final EditingDraft state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DraftCubit>();
    final draft = state.draft;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          initialValue: draft.name,
          onChanged: cubit.rename,
          style: text.titleLarge,
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Meal',
            errorText: state.showErrors && !draft.hasName
                ? 'Give the meal a name'
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final type in MealType.values)
              ChoiceChip(
                label: Text(type.label),
                selected: type == draft.type,
                onSelected: (_) => cubit.changeType(type),
              ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: _TimeButton(draft.eatenAt, onChanged: cubit.changeTime),
        ),
        const SizedBox(height: 8),
        for (final (index, item) in draft.items.indexed) ...[
          const DottedLine(),
          ItemEditor(
            // The id keeps each field's text with its own item.
            key: ValueKey(item.id),
            item: item,
            showErrors: state.showErrors,
            onChanged: cubit.updateItem,
            onRemove: () => _remove(context, index, item),
          ),
        ],
        const DottedLine(),
        if (state.showErrors && draft.items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Add at least one item',
              style: text.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: cubit.addItem,
            icon: const Icon(Icons.add),
            label: const Text('Add an item'),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: draft.note,
          onChanged: cubit.changeNote,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Note (optional)'),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text('Total', style: text.titleLarge),
            CalorieText(
              draft.calories.low,
              draft.calories.high,
              style: text.headlineMedium,
            ),
          ],
        ),
        Text(
          'A rough estimate, not diet or medical advice.',
          style: text.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  void _remove(BuildContext context, int index, DraftItem item) {
    final cubit = context.read<DraftCubit>()..removeItem(item.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          // With a button it would stay until tapped, over the page.
          persist: false,
          duration: const Duration(seconds: 8),
          content: Text(
            item.hasName ? 'Removed ${item.name.trim()}' : 'Removed the item',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => cubit.restoreItem(index, item),
          ),
        ),
      );
  }
}

class _TimeButton extends StatelessWidget {
  const new(this.time, {required this.onChanged});

  final DateTime time;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    final date = words.formatMediumDate(time);
    final clock = words.formatTimeOfDay(TimeOfDay.fromDateTime(time));
    return TextButton.icon(
      onPressed: () => unawaited(_pick(context)),
      icon: const Icon(Icons.schedule),
      label: Text('$date, $clock'),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final lastYear = DateTime(now.year - 1);
    final date = await showDatePicker(
      context: context,
      initialDate: time,
      // The picker refuses a day outside its range, also an old saved one.
      firstDate: time.year < now.year ? DateTime(time.year - 1) : lastYear,
      lastDate: time.isAfter(now) ? time : now,
    );
    if (date == null || !context.mounted) return;
    final clock = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(time),
    );
    if (clock == null) return;
    onChanged(
      DateTime(date.year, date.month, date.day, clock.hour, clock.minute),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const new(this.state);

  final EditingDraft state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problem = state.saveFailed
        ? 'That did not work. Nothing was changed. Try again.'
        : state.showErrors && !state.draft.isValid
        ? 'Some fields above need your attention.'
        : null;

    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (problem != null)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      problem,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: state.isSaving
                        ? null
                        : context.read<DraftCubit>().save,
                    child: Text(switch ((state.isSaving, state.isNew)) {
                      (true, _) => 'Saving',
                      (_, true) => 'Save meal',
                      (_, false) => 'Save changes',
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
