import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/core/widgets/notice.dart';
import 'package:mealdraft/core/widgets/page_frame.dart';
import 'package:mealdraft/features/chat/domain/suggested_question.dart';
import 'package:mealdraft/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:mealdraft/features/chat/presentation/widgets/composer.dart';
import 'package:mealdraft/features/chat/presentation/widgets/exchange_view.dart';

class ChatPage extends StatelessWidget {
  const new({required this.onAddMeal, super.key});

  final VoidCallback onAddMeal;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ChatCubit>().state;
    if (state.isLoading) {
      return const PageFrame(title: 'Chat', child: SizedBox.shrink());
    }
    if (!state.hasMeals && state.exchanges.isEmpty) {
      return PageFrame(
        title: 'Chat',
        centered: true,
        child: EmptyMessage(
          title: 'Nothing to talk about yet',
          body: 'Save a meal first, then ask questions about what you ate.',
          action: FilledButton(
            onPressed: onAddMeal,
            child: const Text('Add a meal'),
          ),
        ),
      );
    }

    final exchanges = state.exchanges;
    final padding = PageFrame.paddingOf(context);
    final side = EdgeInsets.symmetric(horizontal: padding.left);

    return SafeArea(
      child: LayoutBuilder(
        // Its own messenger, so a message appears above the field and not
        // over it.
        builder: (context, constraints) => ScaffoldMessenger(
          child: Scaffold(
            // Only the field is fixed. Everything else scrolls, so it also
            // fits above a keyboard and with very large text.
            bottomNavigationBar: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.6,
              ),
              child: Padding(
                padding: side.copyWith(top: 8, bottom: 12),
                child: const _Narrow(child: Composer()),
              ),
            ),
            // Starts at the top while short. Once it fills the page, the
            // newest words stay in view.
            body: Align(
              alignment: Alignment.topCenter,
              child: SelectionArea(
                child: ListView.builder(
                  reverse: true,
                  shrinkWrap: true,
                  padding: side.copyWith(top: padding.top, bottom: 8),
                  itemCount: exchanges.length + 2,
                  // Counted from the bottom of the page.
                  itemBuilder: (context, index) => _Narrow(
                    child: index == 0
                        ? _Footer(state)
                        : index <= exchanges.length
                        ? ExchangeView(
                            exchanges[exchanges.length - index],
                            isLast: index == 1,
                          )
                        : const _Top(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line of text is easier to read when it is not too wide.
class _Narrow extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// The title, and before the first question what this page does.
class _Top extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    // Rebuilds when the first question is asked or the switch is known.
    final (hasQuestions, _) = context.select<ChatCubit, (bool, bool)>(
      (cubit) => (cubit.state.exchanges.isNotEmpty, cubit.state.isLiveAiOff),
    );
    const header = PageHeader(title: 'Chat');
    if (hasQuestions) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(child: header),
          IconButton(
            tooltip: 'Clear this chat',
            onPressed: () => _clear(context),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        EmptyMessage(
          alignment: CrossAxisAlignment.start,
          title: 'Ask about your meals',
          body: cubit.sendsMeals
              ? 'Your question and a list of your latest meals go through our '
                    'server to Google, which writes the answer. Photos stay '
                    'here.'
              : 'The live AI is off, so only the questions below get an '
                    'answer. The app writes it from your saved meals.',
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  /// Like deleting a meal: no question first, but a way back.
  void _clear(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    final removed = cubit.clear();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 8),
          content: const Text('Chat cleared'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => unawaited(cubit.restore(removed)),
          ),
        ),
      );
  }
}

class _Footer extends StatelessWidget {
  const new(this.state);

  final ChatState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!state.isSaved)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            // The usual reason: a tab with an older version keeps the
            // database open, so it can't be updated.
            child: Notice(
              'This chat is not being saved. If Mealdraft is open in another '
              'tab, close that tab and reload this one.',
            ),
          ),
        if (!state.isWriting)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final question in SuggestedQuestion.values)
                  ActionChip(
                    label: Text(question.text),
                    // Desktop browsers make chips touch each other.
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    backgroundColor: theme.colorScheme.surfaceContainerLowest,
                    labelStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    onPressed: () =>
                        context.read<ChatCubit>().ask(question.text),
                  ),
              ],
            ),
          ),
        Text(
          'The AI can be wrong. Calories are rough estimates, not medical or '
          'diet advice.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
