import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/widgets/local_clock.dart';
import 'package:mealdraft/core/widgets/notice.dart';
import 'package:mealdraft/core/widgets/report_button.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/presentation/cubit/chat_cubit.dart';

/// A question on the right and its answer below it.
class ExchangeView extends StatelessWidget {
  const new(this.exchange, {required this.isLast, super.key});

  final ChatExchange exchange;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final answer = exchange.answer.trim();
    final isWriting = exchange.status == AnswerStatus.writing;

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.only(left: 48, bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: const BorderRadius.all(Radius.circular(16))
                    .copyWith(bottomRight: const Radius.circular(4)),
              ),
              child: Text(
                exchange.question,
                textDirection: _directionOf(exchange.question),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (exchange.isSample)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'Sample answer from your saved meals, not live AI',
                style: small,
              ),
            ),
          if (answer.isNotEmpty)
            Semantics(
              // Read aloud once, when it is complete.
              liveRegion: isLast && !isWriting,
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  answer.replaceAll(RegExp('^- ', multiLine: true), '•  '),
                  textDirection: _directionOf(answer),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            )
          else if (isWriting)
            Row(
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Text('Reading your meals…', style: small),
              ],
            ),
          if (exchange.status == AnswerStatus.stopped)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('You stopped this answer.', style: small),
            ),
          if (exchange.failure case final failure?) ...[
            if (answer.isNotEmpty) const SizedBox(height: 12),
            Notice(
              _explain(context, failure, isCut: answer.isNotEmpty),
              kind: failure is LimitReached
                  ? NoticeKind.info
                  : NoticeKind.problem,
            ),
          ],
          if (cubit.canReport(exchange))
            ReportButton(
              isReported: cubit.state.reported.contains(exchange.id),
              onReport: (reason) => cubit.report(exchange, reason),
            ),
          if (isLast && _canRetry)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton.icon(
                onPressed: cubit.retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Ask again'),
              ),
            ),
        ],
      ),
    );
  }

  bool get _canRetry => switch (exchange.status) {
    AnswerStatus.failed => exchange.failure is! LimitReached,
    AnswerStatus.stopped => true,
    AnswerStatus.writing || AnswerStatus.done => false,
  };

  static String _explain(
    BuildContext context,
    Failure failure, {
    required bool isCut,
  }) {
    if (failure case LimitReached(:final resetsAt)) {
      final clock = localClock(context, resetsAt);
      return "Today's AI answers are used up. New ones come at $clock. The "
          'suggested questions still work.';
    }
    if (isCut) return 'The answer broke off here.';
    return switch (failure) {
      Offline() =>
        'We cannot reach the server. Check your internet connection.',
      TimedOut() => 'The AI did not answer in time.',
      ServiceDown() =>
        'The AI is not available now. The suggested questions still work.',
      _ => 'Something went wrong.',
    };
  }

  /// The app is English, but people also ask in Arabic or Hebrew.
  static TextDirection _directionOf(String text) =>
      RegExp('^[^A-Za-z\u0590-\u08ff]*[\u0590-\u08ff]').hasMatch(text)
      ? TextDirection.rtl
      : TextDirection.ltr;
}
