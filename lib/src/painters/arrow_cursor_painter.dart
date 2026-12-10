import 'package:flutter/widgets.dart';

/// Paints the default arrow cursor. Its tip is at the top left corner.
class ArrowCursorPainter extends CustomPainter {
  /// Creates a painter of an arrow filled with [color].
  const ArrowCursorPainter({required this.color});

  /// The fill color.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(0, h * 0.86)
      ..lineTo(w * 0.22, h * 0.68)
      ..lineTo(w * 0.38, h)
      ..lineTo(w * 0.54, h * 0.93)
      ..lineTo(w * 0.38, h * 0.62)
      ..lineTo(w * 0.68, h * 0.62)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(0, 1)),
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFFFFFFF),
    );
  }

  @override
  bool shouldRepaint(ArrowCursorPainter oldDelegate) =>
      oldDelegate.color != color;
}
