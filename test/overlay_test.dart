import 'package:flutter/widgets.dart';
import 'package:flutter_agent_cursors/flutter_agent_cursors.dart';
import 'package:flutter_agent_cursors/src/painters/arrow_cursor_painter.dart';
import 'package:flutter_test/flutter_test.dart';

AgentCursor agent(
  String id, {
  String? task,
  AgentStatus status = AgentStatus.idle,
}) =>
    AgentCursor(
      id: id,
      name: 'name-$id',
      color: const Color(0xFFE91E63),
      task: task,
      status: status,
    );

Widget host(Widget child, {Size size = const Size(400, 400)}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: SizedBox.fromSize(size: size, child: child)),
  );
}

Widget probe(BuildContext context, AgentCursor a) =>
    SizedBox(key: ValueKey<String>('cursor-${a.id}'), width: 10, height: 10);

void main() {
  testWidgets('shows one cursor per agent and follows add/remove', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a'), agent('b')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(controller: controller, cursorBuilder: probe),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cursor-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('cursor-b')), findsOneWidget);

    controller.add(agent('c'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cursor-c')), findsOneWidget);

    controller.remove('a');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cursor-a')), findsNothing);
    expect(find.byType(AgentLabel), findsNWidgets(2));
  });

  testWidgets('draws the default arrow when no builder is given', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(AgentCursorOverlay(controller: controller)));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is ArrowCursorPainter,
      ),
      findsOneWidget,
    );
  });

  testWidgets('moveTo brings the cursor anchor onto the point target', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(controller: controller, cursorBuilder: probe),
    ));
    await tester.pumpAndSettle();
    final origin = tester.getTopLeft(find.byType(AgentCursorOverlay));

    var arrived = false;
    controller
        .moveTo('a', const CursorTarget.point(Offset(120, 80)))
        .then((_) => arrived = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(arrived, isFalse);
    await tester.pumpAndSettle();
    expect(arrived, isTrue);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('cursor-a'))),
      origin + const Offset(120, 80),
    );
  });

  testWidgets('cursorAnchor centers the widget on the target', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        cursorBuilder: probe,
        cursorAnchor: Alignment.center,
      ),
    ));
    await tester.pumpAndSettle();
    final origin = tester.getTopLeft(find.byType(AgentCursorOverlay));
    controller.moveTo('a', const CursorTarget.fraction(Offset(0.5, 0.5)));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byKey(const ValueKey('cursor-a'))),
      origin + const Offset(200, 200),
    );
  });

  testWidgets('a widget target is resolved in overlay coordinates', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        cursorBuilder: probe,
        child: Stack(children: [
          Positioned(
            left: 100,
            top: 200,
            child: SizedBox(key: key, width: 60, height: 40),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    controller.moveTo('a', CursorTarget.widget(key));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('cursor-a'))),
      tester.getCenter(find.byKey(key)),
    );
  });

  testWidgets('a missing widget target keeps the cursor and completes', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(controller: controller, cursorBuilder: probe),
    ));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.byKey(const ValueKey('cursor-a')));
    var arrived = false;
    controller.moveTo('a', CursorTarget.widget(GlobalKey())).then((_) => arrived = true);
    await tester.pumpAndSettle();
    expect(arrived, isTrue);
    expect(tester.getTopLeft(find.byKey(const ValueKey('cursor-a'))), before);
  });

  testWidgets('a custom widget cursor handles its own taps', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    var bubbleTaps = 0;
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        labelMode: AgentLabelMode.none,
        cursorBuilder: (context, a) => GestureDetector(
          key: ValueKey('bubble-${a.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => bubbleTaps++,
          child: const SizedBox(width: 40, height: 40),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bubble-a')));
    expect(bubbleTaps, 1);
  });

  testWidgets('onCursorTap fires for a cursor that ignores taps', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    AgentCursor? tapped;
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        labelMode: AgentLabelMode.none,
        cursorBuilder: (context, a) => const SizedBox(
          key: ValueKey('plain'),
          width: 40,
          height: 40,
          child: ColoredBox(color: Color(0xFF00FF00)),
        ),
        onCursorTap: (a) => tapped = a,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plain')));
    expect(tapped?.id, 'a');
  });

  testWidgets('a cursor moved far away still receives taps', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    var taps = 0;
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        labelMode: AgentLabelMode.none,
        cursorBuilder: (context, a) => GestureDetector(
          key: const ValueKey('far'),
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox(width: 30, height: 30),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    controller.moveTo('a', const CursorTarget.point(Offset(340, 340)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('far')));
    expect(taps, 1);
  });

  testWidgets('touches pass through the overlay to the content', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    var taps = 0;
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox.expand(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    // The cursor sits at a hashed point; tap the far corner where it is not.
    final box = tester.getRect(find.byType(AgentCursorOverlay));
    await tester.tapAt(box.bottomRight - const Offset(2, 2));
    expect(taps, 1);
  });

  testWidgets('AgentCursor.icon overrides the shared builder', (tester) async {
    final controller = AgentCursorsController(agents: [
      agent('a'),
      AgentCursor(
        id: 'b',
        name: 'b',
        color: const Color(0xFF000000),
        icon: (context, a) => const SizedBox(key: ValueKey('special'), width: 8, height: 8),
      ),
    ]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(controller: controller, cursorBuilder: probe),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cursor-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('special')), findsOneWidget);
    expect(find.byKey(const ValueKey('cursor-b')), findsNothing);
  });

  testWidgets('cursorSize forces the size of a custom widget', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        cursorSize: const Size(32, 24),
        cursorBuilder: (context, a) =>
            SizedBox.expand(key: ValueKey('cursor-${a.id}')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const ValueKey('cursor-a'))), const Size(32, 24));
  });

  testWidgets('labelMode controls which labels show', (tester) async {
    final controller = AgentCursorsController(agents: [
      agent('a', status: AgentStatus.working),
      agent('b'),
    ]);
    addTearDown(controller.dispose);
    Widget build(AgentLabelMode mode) => host(
          AgentCursorOverlay(controller: controller, labelMode: mode),
        );
    await tester.pumpWidget(build(AgentLabelMode.all));
    await tester.pumpAndSettle();
    expect(find.byType(AgentLabel), findsNWidgets(2));
    await tester.pumpWidget(build(AgentLabelMode.none));
    await tester.pumpAndSettle();
    expect(find.byType(AgentLabel), findsNothing);
    await tester.pumpWidget(build(AgentLabelMode.onlyActive));
    await tester.pumpAndSettle();
    expect(find.byType(AgentLabel), findsOneWidget);
    expect(find.text('name-a'), findsOneWidget);
  });

  testWidgets('labelBuilder replaces the default label', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        labelBuilder: (context, a) => Text('custom ${a.id}'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('custom a'), findsOneWidget);
    expect(find.byType(AgentLabel), findsNothing);
  });

  testWidgets('label shows the badge and truncates long text', (tester) async {
    final controller = AgentCursorsController(agents: [
      agent('a', task: 'x' * 400, status: AgentStatus.retried),
    ]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(AgentCursorOverlay(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('retried'), findsOneWidget);
    final task = tester.widget<Text>(find.text('x' * 400));
    expect(task.maxLines, 1);
    expect(task.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.byType(AgentLabel)).width, lessThanOrEqualTo(180));

    controller.setStatus('a', AgentStatus.working);
    await tester.pumpAndSettle();
    expect(find.text('retried'), findsNothing);
    controller.setStatus('a', AgentStatus.done);
    await tester.pumpAndSettle();
    expect(find.text('done'), findsOneWidget);
  });

  testWidgets('click and a working selection paint without errors', (tester) async {
    final controller = AgentCursorsController(
      agents: [agent('a', status: AgentStatus.working)],
    );
    addTearDown(controller.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(key: key, width: 80, height: 40),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    controller.moveTo('a', CursorTarget.widget(key));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    controller.click('a');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotateWithMotion rotates the cursor widget', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(
        controller: controller,
        rotateWithMotion: true,
        cursorBuilder: probe,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(Transform), findsWidgets);
    controller.moveTo('a', const CursorTarget.point(Offset(300, 300)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('swarm generates the count and wanders repeatably', (tester) async {
    final controller = AgentCursorsController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay.swarm(
        controller: controller,
        count: 6,
        seed: 7,
        labelMode: AgentLabelMode.none,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.count, 6);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
    expect(controller.agents.any((a) => a.target != null), isTrue);

    // Remove the widget so the swarm timer stops.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('swarm limits the count to maxCount', (tester) async {
    final controller = AgentCursorsController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay.swarm(
        controller: controller,
        count: 200,
        maxCount: 12,
        labelMode: AgentLabelMode.none,
      ),
    ));
    await tester.pump();
    expect(controller.count, 12);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('swarm with churn keeps the count', (tester) async {
    final controller = AgentCursorsController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay.swarm(
        controller: controller,
        count: 5,
        seed: 3,
        churn: true,
        wanderInterval: const Duration(milliseconds: 200),
        labelMode: AgentLabelMode.none,
      ),
    ));
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(controller.count, 5);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('swarm builds its own controller when none is given', (tester) async {
    await tester.pumpWidget(host(
      AgentCursorOverlay.swarm(count: 3, seed: 1, cursorBuilder: probe),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('cursor-agent-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('cursor-agent-2')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a play script moves two agents in turn', (tester) async {
    final controller = AgentCursorsController(agents: [agent('a'), agent('b')]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(
      AgentCursorOverlay(controller: controller, cursorBuilder: probe),
    ));
    await tester.pumpAndSettle();
    final origin = tester.getTopLeft(find.byType(AgentCursorOverlay));
    controller.play(AgentScript([
      AgentStep.move('a', const CursorTarget.point(Offset(50, 50))),
      AgentStep.click('a'),
      AgentStep.move('b', const CursorTarget.point(Offset(250, 150))),
    ]));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const ValueKey('cursor-a'))), origin + const Offset(50, 50));
    expect(tester.getTopLeft(find.byKey(const ValueKey('cursor-b'))), origin + const Offset(250, 150));
  });

  testWidgets('switching the controller rebinds the overlay', (tester) async {
    final first = AgentCursorsController(agents: [agent('a')]);
    final second = AgentCursorsController(agents: [agent('z')]);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    Widget build(AgentCursorsController c) =>
        host(AgentCursorOverlay(controller: c, cursorBuilder: probe));
    await tester.pumpWidget(build(first));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cursor-a')), findsOneWidget);
    await tester.pumpWidget(build(second));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cursor-a')), findsNothing);
    expect(find.byKey(const ValueKey('cursor-z')), findsOneWidget);
  });

  test('ArrowCursorPainter repaints only when the color changes', () {
    const a = ArrowCursorPainter(color: Color(0xFF000000));
    expect(a.shouldRepaint(const ArrowCursorPainter(color: Color(0xFF000000))), isFalse);
    expect(a.shouldRepaint(const ArrowCursorPainter(color: Color(0xFFFFFFFF))), isTrue);
  });
}
