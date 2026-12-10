import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/enamel_colors.dart';

/// The app's signature: an enamel plate seen from above.
class EnamelPlate extends StatelessWidget {
  const new({required this.size, this.child, super.key});

  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final well = size * 0.66;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _PlatePainter(
          EnamelColors.of(context),
          isDark: Theme.of(context).brightness == Brightness.dark,
        ),
        child: Center(
          child: SizedBox(
            width: well * 0.82,
            height: well * 0.7,
            // Large text shrinks to stay on the plate instead of spilling over.
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  const new(this.colors, {required this.isDark});

  final EnamelColors colors;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 4;
    final rimWidth = size.shortestSide * 0.028;

    canvas
      ..drawCircle(
        center.translate(0, radius * 0.05),
        radius * 0.98,
        Paint()
          ..color = Color.fromRGBO(10, 20, 60, isDark ? 0.5 : 0.16)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.07),
      )
      ..drawCircle(center, radius, Paint()..color = colors.plate)
      ..drawCircle(
        center,
        radius - rimWidth / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rimWidth
          ..color = colors.rim,
      )
      ..drawCircle(
        center,
        radius * 0.68,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colors.well,
      );
  }

  @override
  bool shouldRepaint(_PlatePainter oldDelegate) =>
      colors != oldDelegate.colors || isDark != oldDelegate.isDark;
}
