import 'package:flutter/widgets.dart';

/// A line from a moving cursor to its target.
class CursorLink {
  /// Creates a link.
  const CursorLink(this.from, this.to, this.color);

  /// The cursor position.
  final Offset from;

  /// The target position.
  final Offset to;

  /// The line color.
  final Color color;
}

/// A ripple left by a click.
class CursorRipple {
  /// Creates a ripple that starts at [start] on the overlay clock.
  const CursorRipple(this.position, this.color, this.start);

  /// Where the click happened.
  final Offset position;

  /// The ripple color.
  final Color color;

  /// The time the ripple started.
  final Duration start;

  /// How long a ripple lasts.
  static const Duration lifetime = Duration(milliseconds: 650);
}

/// A selection box around a target widget.
class CursorSelection {
  /// Creates a selection box.
  const CursorSelection(this.rect, this.color);

  /// The rectangle of the target.
  final Rect rect;

  /// The box color.
  final Color color;
}

/// Paints the effects under the cursors: links, selection boxes and click
/// ripples.
class EffectsPainter extends CustomPainter {
  /// Creates the painter. It repaints when [repaint] notifies.
  EffectsPainter({
    required this.links,
    required this.ripples,
    required this.selections,
    required this.clock,
    required Listenable repaint,
  }) : super(repaint: repaint);

  /// The links to draw.
  final List<CursorLink> links;

  /// The ripples to draw.
  final List<CursorRipple> ripples;

  /// The selection boxes to draw.
  final List<CursorSelection> selections;

  /// Returns the current time of the overlay clock.
  final Duration Function() clock;

  @override
  void paint(Canvas canvas, Size size) {
    for (final link in links) {
      canvas.drawLine(
        link.from,
        link.to,
        Paint()
          ..color = link.color.withValues(alpha: 0.35)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final selection in selections) {
      _paintSelection(canvas, selection);
    }
    final now = clock();
    for (final ripple in ripples) {
      final t = ((now - ripple.start).inMicroseconds /
              CursorRipple.lifetime.inMicroseconds)
          .clamp(0.0, 1.0);
      final eased = Curves.easeOut.transform(t);
      final radius = 6 + 24 * eased;
      final alpha = (1 - t) * 0.6;
      canvas.drawCircle(
        ripple.position,
        radius,
        Paint()..color = ripple.color.withValues(alpha: alpha * 0.25),
      );
      canvas.drawCircle(
        ripple.position,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ripple.color.withValues(alpha: alpha),
      );
    }
  }

  void _paintSelection(Canvas canvas, CursorSelection selection) {
    final rect = selection.rect.inflate(2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = selection.color;
    canvas.drawRect(rect, line);
    final handleFill = Paint()..color = const Color(0xFFFFFFFF);
    for (final corner in <Offset>[
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      final handle = Rect.fromCenter(center: corner, width: 7, height: 7);
      canvas.drawRect(handle, handleFill);
      canvas.drawRect(handle, line);
    }
  }

  @override
  bool shouldRepaint(EffectsPainter oldDelegate) => true;
}
