import 'package:flutter/widgets.dart';

/// Where a cursor goes.
///
/// All coordinates are resolved against the [AgentCursorOverlay] that shows
/// the cursor, so a target keeps working when the overlay is moved on screen.
abstract class CursorTarget {
  /// Creates a target.
  const CursorTarget();

  /// A fixed point in the coordinate space of the overlay, in logical pixels.
  const factory CursorTarget.point(Offset point) = PointCursorTarget;

  /// A point given as a fraction of the overlay size, where `Offset(0.5, 0.5)`
  /// is the center. It follows the overlay when the overlay is resized.
  const factory CursorTarget.fraction(Offset fraction) = FractionCursorTarget;

  /// A point on a widget, found through its [key].
  ///
  /// [alignment] picks the point inside the widget, the center by default.
  /// When the widget is not mounted the cursor stays where it is.
  factory CursorTarget.widget(
    GlobalKey key, {
    Alignment alignment,
  }) = WidgetCursorTarget;

  /// The point in the coordinate space of [overlay], or `null` when the target
  /// cannot be found.
  Offset? resolve(RenderBox overlay);

  /// The rectangle of the target in the coordinate space of [overlay], or
  /// `null` when the target is a plain point. It is used to draw the
  /// selection box.
  Rect? resolveRect(RenderBox overlay) => null;
}

/// A [CursorTarget] at a fixed point of the overlay.
class PointCursorTarget extends CursorTarget {
  /// Creates a target at [point].
  const PointCursorTarget(this.point);

  /// The point in logical pixels.
  final Offset point;

  @override
  Offset? resolve(RenderBox overlay) => point;

  @override
  bool operator ==(Object other) =>
      other is PointCursorTarget && other.point == point;

  @override
  int get hashCode => Object.hash(PointCursorTarget, point);
}

/// A [CursorTarget] given as a fraction of the overlay size.
class FractionCursorTarget extends CursorTarget {
  /// Creates a target at [fraction] of the overlay size.
  const FractionCursorTarget(this.fraction);

  /// The fraction of the overlay width and height.
  final Offset fraction;

  @override
  Offset? resolve(RenderBox overlay) {
    if (!overlay.hasSize) return null;
    return Offset(
      overlay.size.width * fraction.dx,
      overlay.size.height * fraction.dy,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FractionCursorTarget && other.fraction == fraction;

  @override
  int get hashCode => Object.hash(FractionCursorTarget, fraction);
}

/// A [CursorTarget] on a widget found through a [GlobalKey].
class WidgetCursorTarget extends CursorTarget {
  /// Creates a target on the widget of [key].
  const WidgetCursorTarget(this.key, {this.alignment = Alignment.center});

  /// The key of the target widget.
  final GlobalKey key;

  /// The point inside the target widget the cursor goes to.
  final Alignment alignment;

  RenderBox? _box() {
    final object = key.currentContext?.findRenderObject();
    if (object is RenderBox && object.attached && object.hasSize) {
      return object;
    }
    return null;
  }

  @override
  Offset? resolve(RenderBox overlay) {
    final box = _box();
    if (box == null || !overlay.attached) return null;
    final global = box.localToGlobal(alignment.alongSize(box.size));
    return overlay.globalToLocal(global);
  }

  @override
  Rect? resolveRect(RenderBox overlay) {
    final box = _box();
    if (box == null || !overlay.attached) return null;
    final topLeft = overlay.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  @override
  bool operator ==(Object other) =>
      other is WidgetCursorTarget &&
      other.key == key &&
      other.alignment == alignment;

  @override
  int get hashCode => Object.hash(WidgetCursorTarget, key, alignment);
}
