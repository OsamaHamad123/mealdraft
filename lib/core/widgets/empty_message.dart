import 'package:material_ui/material_ui.dart';

class EmptyMessage extends StatelessWidget {
  const new({
    required this.title,
    required this.body,
    this.action,
    this.alignment = CrossAxisAlignment.center,
    super.key,
  });

  final String title;
  final String body;
  final Widget? action;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textAlign = alignment == CrossAxisAlignment.start
        ? TextAlign.start
        : TextAlign.center;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alignment,
        children: [
          Text(
            title,
            textAlign: textAlign,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: textAlign,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(height: 24),
            action,
          ],
        ],
      ),
    );
  }
}
