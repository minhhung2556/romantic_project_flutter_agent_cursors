import 'package:flutter_agent_cursors/src/utils/motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CursorMotion', () {
    test('unitHash is stable and within [0, 1)', () {
      final a = CursorMotion.unitHash('agent-1', 3);
      expect(CursorMotion.unitHash('agent-1', 3), a);
      expect(a, inInclusiveRange(0, 0.99999));
      expect(CursorMotion.unitHash('agent-2', 3), isNot(a));
    });

    test('pointAt starts at from and ends at to', () {
      const from = Offset(10, 20);
      const to = Offset(210, 120);
      const control = Offset(80, 10);
      expect(CursorMotion.pointAt(from, control, to, 0), from);
      expect(CursorMotion.pointAt(from, control, to, 1), to);
    });

    test('control stays on the line for a straight side value', () {
      const from = Offset.zero;
      const to = Offset(100, 0);
      expect(CursorMotion.control(from, to, 0.5), const Offset(50, 0));
      expect(CursorMotion.control(from, to, 0.9).dy, isNot(0));
    });

    test('control of a zero length move is the point itself', () {
      expect(
        CursorMotion.control(const Offset(5, 5), const Offset(5, 5), 0.1),
        const Offset(5, 5),
      );
    });

    test('duration is clamped and divided by speed', () {
      expect(CursorMotion.duration(0), const Duration(milliseconds: 350));
      expect(CursorMotion.duration(100000), const Duration(milliseconds: 1800));
      expect(
        CursorMotion.duration(100000, speed: 2),
        const Duration(milliseconds: 900),
      );
      expect(CursorMotion.duration(0, speed: 0), const Duration(milliseconds: 350));
    });

    test('angleAt follows the direction of a straight move', () {
      const from = Offset.zero;
      const to = Offset(100, 0);
      expect(
        CursorMotion.angleAt(from, const Offset(50, 0), to, 0.5),
        closeTo(0, 1e-9),
      );
    });
  });
}
