import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/app_theme.dart';
import 'package:mealdraft/core/widgets/local_clock.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';
import 'package:mealdraft/features/about/presentation/cubit/usage_cubit.dart';

/// How many AI answers are left today.
class UsageSection extends StatefulWidget {
  const new({super.key});

  @override
  State<UsageSection> createState() => _UsageSectionState();
}

class _UsageSectionState extends State<UsageSection> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A tab stays alive while another one is open, but its animations are
    // paused. So this runs each time the user comes back, and the numbers
    // are never old.
    if (TickerMode.valuesOf(context).enabled) {
      unawaited(context.read<UsageCubit>().load());
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<UsageCubit, UsageState>(
    builder: (context, state) {
      final text = Theme.of(context).textTheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('AI uses left today', style: text.titleLarge),
          const SizedBox(height: 4),
          switch (state) {
            UsageLoading() => Text('Counting…', style: text.bodyLarge),
            UsageWithoutServer() => Text(
              'This copy of the app has no live AI. It shows sample '
              'answers, marked as samples.',
              style: text.bodyLarge,
            ),
            UsageKnown(:final usage) when !usage.isAiOn => Text(
              'The live AI is switched off now. The sample photos and the '
              'suggested questions still work.',
              style: text.bodyLarge,
            ),
            UsageKnown(:final usage) => _Numbers(usage),
            UsageFailed() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'We cannot reach the server to count them. Your saved '
                  'meals still work.',
                  style: text.bodyLarge,
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.only(right: 12),
                  ),
                  onPressed: context.read<UsageCubit>().retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
            ),
          },
        ],
      );
    },
  );
}

class _Numbers extends StatelessWidget {
  const new(this.usage);

  final AiUsage usage;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 32,
          children: [
            _Number(usage.photosLeft, one: 'photo', many: 'photos'),
            _Number(usage.chatsLeft, one: 'question', many: 'questions'),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'New ones come at ${localClock(context, usage.resetsAt)}. The limit '
          'keeps this free demo from costing too much. People on the same '
          'network share a part of it.',
          style: text.bodyLarge,
        ),
      ],
    );
  }
}

class _Number extends StatelessWidget {
  const new(this.value, {required this.one, required this.many});

  final int value;
  final String one;
  final String many;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$value ',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontFeatures: AppTheme.numberFeatures,
            ),
          ),
          TextSpan(
            text: value == 1 ? one : many,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
