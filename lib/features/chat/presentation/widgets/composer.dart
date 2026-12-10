import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';
import 'package:mealdraft/features/chat/presentation/cubit/chat_cubit.dart';

/// The question field. Its button sends, and stops while the AI writes.
class Composer extends StatefulWidget {
  const new({super.key});

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    // Enter while an answer is written keeps the text for the next question.
    if (context.read<ChatCubit>().ask(_text.text)) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWriting = context.select<ChatCubit, bool>(
      (cubit) => cubit.state.isWriting,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _text,
            minLines: 1,
            maxLines: 4,
            // Not the multiline keyboard, so Enter sends.
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [
              LengthLimitingTextInputFormatter(MealChat.maxQuestionLength),
            ],
            decoration: InputDecoration(
              hintText: 'Ask about your meals',
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerLowest,
              contentPadding: const EdgeInsets.all(14),
            ),
            // Without this, sending closes the keyboard.
            onEditingComplete: () {},
            onSubmitted: (_) => _send(),
          ),
        ),
        const SizedBox(width: 8),
        if (isWriting)
          IconButton.filledTonal(
            tooltip: 'Stop the answer',
            constraints: _buttonSize,
            onPressed: context.read<ChatCubit>().stop,
            icon: const Icon(Icons.stop),
          )
        else
          IconButton.filled(
            tooltip: 'Send',
            constraints: _buttonSize,
            onPressed: _send,
            icon: const Icon(Icons.arrow_upward),
          ),
      ],
    );
  }

  static const _buttonSize = BoxConstraints.tightFor(width: 48, height: 48);
}
