import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/breakpoints.dart';

/// Shared page layout: title, readable width and scrolling.
///
/// With [centered], short content sits in the middle of the free space and
/// long content (or very large text) simply scrolls.
class PageFrame extends StatelessWidget {
  const new({
    required this.title,
    required this.child,
    this.subtitle,
    this.centered = false,
    this.maxWidth = 960,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final bool centered;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.rail;
    final padding = EdgeInsets.symmetric(
      horizontal: wide ? 40 : 20,
      vertical: wide ? 32 : 20,
    );

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - padding.vertical,
                maxWidth: maxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                // Three children with space between puts the middle one in
                // the centre of the free space, without measuring it first.
                mainAxisAlignment: centered
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.start,
                children: [
                  _Header(title: title, subtitle: subtitle),
                  if (centered) Center(child: child) else child,
                  const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const new({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.displaySmall),
          ),
          if (subtitle case final subtitle?)
            Text(
              subtitle,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
