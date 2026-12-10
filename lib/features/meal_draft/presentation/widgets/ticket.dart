import 'package:material_ui/material_ui.dart';

/// A kitchen order ticket: straight sides and a torn bottom edge.
class Ticket extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PhysicalShape(
      clipper: const _TornEdge(),
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      elevation: 2,
      shadowColor: const Color(0x66101C40),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: child,
      ),
    );
  }
}

class _TornEdge extends CustomClipper<Path> {
  const new();

  static const _tooth = 12.0;

  @override
  Path getClip(Size size) {
    final teeth = (size.width / _tooth).round().clamp(1, 1000);
    final width = size.width / teeth;
    final path = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - _tooth / 2);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo((i - 0.5) * width, size.height)
        ..lineTo((i - 1) * width, size.height - _tooth / 2);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdge oldClipper) => false;
}

class DottedLine extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 2),
    painter: _DotPainter(Theme.of(context).colorScheme.outlineVariant),
  );
}

class _DotPainter extends CustomPainter {
  const new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 1.0; x < size.width; x += 6) {
      canvas.drawCircle(Offset(x, size.height / 2), 1, paint);
    }
  }

  @override
  bool shouldRepaint(_DotPainter oldDelegate) => color != oldDelegate.color;
}
