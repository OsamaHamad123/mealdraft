import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';

/// Belongs below every live AI answer. Sample answers need no report.
class ReportButton extends StatelessWidget {
  const new({required this.isReported, required this.onReport, super.key});

  final bool isReported;
  final Future<Result<void>> Function(ReportReason reason) onReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quiet = theme.colorScheme.onSurfaceVariant;
    if (isReported) {
      return Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            'Reported. Thank you.',
            style: theme.textTheme.bodySmall?.copyWith(color: quiet),
          ),
        ),
      );
    }
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: quiet,
        padding: const EdgeInsets.only(right: 12),
        textStyle: theme.textTheme.bodySmall,
      ),
      onPressed: () => unawaited(_ask(context)),
      icon: const Icon(Icons.flag_outlined, size: 18),
      label: const Text('Report this answer'),
    );
  }

  Future<void> _ask(BuildContext context) async {
    // Taken now: the page may be closed before the server answers.
    final messenger = ScaffoldMessenger.of(context);
    final reason = await showDialog<ReportReason>(
      context: context,
      builder: (_) => const _ReasonDialog(),
    );
    if (reason == null) return;
    if (await onReport(reason) case Err(:final failure)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_explain(failure))));
    }
  }

  static String _explain(Failure failure) => switch (failure) {
    Offline() => 'Not sent. Check your internet connection.',
    LimitReached() => 'Not sent. Too many reports today, try again tomorrow.',
    _ => 'Not sent. Try again later.',
  };
}

class _ReasonDialog extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SimpleDialog(
      title: const Text('What is wrong with this answer?'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(
            "Your choice sends the AI's text to our server, without your "
            'name, question or photo. We keep it for about 90 days.',
            style: text.bodyMedium,
          ),
        ),
        for (final reason in ReportReason.values)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(context, reason),
            child: Text(
              reason.text,
              style: text.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ),
        ),
      ],
    );
  }
}
