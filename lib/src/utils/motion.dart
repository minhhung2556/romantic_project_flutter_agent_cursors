import 'dart:math' as math;
import 'dart:ui';

/// Helpers for the movement of a cursor along a slightly curved path.
class CursorMotion {
  const CursorMotion._();

  /// A stable hash of [text] and [salt] in the range `[0, 1)`.
  ///
  /// It does not change between runs, so a cursor always takes the same curve.
  static double unitHash(String text, [int salt = 0]) {
    var hash = 0x811C9DC5 ^ salt;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7FFFFFFF;
    }
    hash = (hash ^ (hash >> 15)) & 0x7FFFFFFF;
    return (hash % 100000) / 100000;
  }

  /// The time a move of [distance] logical pixels takes, divided by [speed].
  static Duration duration(double distance, {double speed = 1}) {
    final safeSpeed = speed <= 0 ? 1.0 : speed;
    final ms = (350 + distance * 1.1).clamp(350.0, 1800.0) / safeSpeed;
    return Duration(milliseconds: ms.round());
  }

  /// The control point of the curve from [from] to [to].
  ///
  /// The point sits to one side of the straight line. [side] in `[0, 1)`
  /// picks the side and the amount of the bend.
  static Offset control(Offset from, Offset to, double side) {
    final delta = to - from;
    final distance = delta.distance;
    final middle = Offset.lerp(from, to, 0.5)!;
    if (distance < 1) return middle;
    final normal = Offset(-delta.dy, delta.dx) / distance;
    final bend = (side - 0.5) * 2 * distance * 0.22;
    return middle + normal * bend;
  }

  /// The point at [t] of the quadratic curve `from -> control -> to`.
  static Offset pointAt(Offset from, Offset control, Offset to, double t) {
    final u = 1 - t;
    return from * (u * u) + control * (2 * u * t) + to * (t * t);
  }

  /// The direction of the curve at [t], as an angle in radians.
  static double angleAt(Offset from, Offset control, Offset to, double t) {
    final u = 1 - t;
    final tangent = (control - from) * (2 * u) + (to - control) * (2 * t);
    if (tangent.distanceSquared == 0) return 0;
    return math.atan2(tangent.dy, tangent.dx);
  }
}
