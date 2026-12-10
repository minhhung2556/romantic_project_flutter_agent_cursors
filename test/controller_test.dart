import 'package:flutter/widgets.dart';

import 'package:flutter_agent_cursors/flutter_agent_cursors.dart';
import 'package:flutter_test/flutter_test.dart';

AgentCursor agent(String id, {AgentStatus status = AgentStatus.idle}) =>
    AgentCursor(id: id, name: id, color: const Color(0xFF2196F3), status: status);

void main() {
  group('AgentCursorsController', () {
    test('add, replace and remove', () {
      final controller = AgentCursorsController();
      var notified = 0;
      controller.addListener(() => notified++);
      controller.add(agent('a'));
      controller.add(agent('b'));
      expect(controller.count, 2);
      controller.add(agent('a', status: AgentStatus.working));
      expect(controller.count, 2);
      expect(controller.agentById('a')!.status, AgentStatus.working);
      controller.remove('b');
      controller.remove('missing');
      expect(controller.agents.map((a) => a.id), <String>['a']);
      expect(notified, 4);
      controller.dispose();
    });

    test('setStatus and setTask update the agent and skip no-ops', () {
      final controller = AgentCursorsController(agents: [agent('a')]);
      var notified = 0;
      controller.addListener(() => notified++);
      controller.setStatus('a', AgentStatus.retried);
      controller.setStatus('a', AgentStatus.retried);
      controller.setTask('a', 'write tests');
      controller.setTask('a', 'write tests');
      expect(controller.agentById('a')!.status, AgentStatus.retried);
      expect(controller.agentById('a')!.task, 'write tests');
      expect(notified, 2);
      controller.setTask('a', null);
      expect(controller.agentById('a')!.task, isNull);
      controller.dispose();
    });

    test('setCount adds and removes without touching the others', () {
      final controller = AgentCursorsController();
      controller.setCount(3);
      expect(controller.count, 3);
      final first = controller.agents.first;
      controller.setStatus(first.id, AgentStatus.working);
      controller.setCount(5);
      expect(controller.count, 5);
      expect(controller.agentById(first.id)!.status, AgentStatus.working);
      controller.setCount(1);
      expect(controller.agents.single.id, first.id);
      controller.setCount(-4);
      expect(controller.count, 0);
      controller.dispose();
    });

    test('setCount uses a custom generator', () {
      final controller = AgentCursorsController(
        generator: (index) => agent('custom-$index'),
      );
      controller.setCount(2);
      expect(controller.agents.map((a) => a.id), <String>['custom-0', 'custom-1']);
      controller.dispose();
    });

    test('moveTo completes at once when no overlay is attached', () async {
      final controller = AgentCursorsController(agents: [agent('a')]);
      await controller.moveTo('a', const CursorTarget.point(Offset(10, 10)));
      expect(controller.agentById('a')!.target,
          const CursorTarget.point(Offset(10, 10)));
      expect(controller.moveRevisionOf('a'), 1);
      controller.dispose();
    });

    test('moveTo waits for the arrival and a newer move releases it', () async {
      final controller = AgentCursorsController(agents: [agent('a')]);
      controller.attach();
      var first = false;
      var second = false;
      controller
          .moveTo('a', const CursorTarget.point(Offset(1, 1)))
          .then((_) => first = true);
      await Future<void>.delayed(Duration.zero);
      expect(first, isFalse);
      controller
          .moveTo('a', const CursorTarget.point(Offset(2, 2)))
          .then((_) => second = true);
      await Future<void>.delayed(Duration.zero);
      expect(first, isTrue);
      expect(second, isFalse);
      controller.reportArrival('a');
      await Future<void>.delayed(Duration.zero);
      expect(second, isTrue);
      controller.dispose();
    });

    test('detach and remove release pending moves', () async {
      final controller = AgentCursorsController(agents: [agent('a'), agent('b')]);
      controller.attach();
      var a = false;
      var b = false;
      controller.moveTo('a', const CursorTarget.point(Offset(1, 1))).then((_) => a = true);
      controller.moveTo('b', const CursorTarget.point(Offset(1, 1))).then((_) => b = true);
      controller.remove('b');
      await Future<void>.delayed(Duration.zero);
      expect(b, isTrue);
      expect(a, isFalse);
      controller.detach();
      await Future<void>.delayed(Duration.zero);
      expect(a, isTrue);
      controller.dispose();
    });

    test('click raises the click revision', () {
      final controller = AgentCursorsController(agents: [agent('a')]);
      expect(controller.clickRevisionOf('a'), 0);
      controller.click('a');
      expect(controller.clickRevisionOf('a'), 1);
      controller.click('missing');
      controller.dispose();
    });

    test('play runs the steps in order and stop cancels the script', () async {
      final controller = AgentCursorsController(agents: [agent('a')]);
      final log = <String>[];
      controller.addListener(() => log.add(controller.agentById('a')!.status.name));
      await controller.play(AgentScript([
        AgentStep.status('a', AgentStatus.working),
        AgentStep.move('a', const CursorTarget.point(Offset(5, 5))),
        AgentStep.status('a', AgentStatus.done),
      ]));
      expect(controller.agentById('a')!.status, AgentStatus.done);
      expect(log, <String>['working', 'working', 'done']);

      var plays = 0;
      controller.addListener(() => plays++);
      final looping = controller.play(AgentScript([
        AgentStep.click('a'),
        AgentStep.wait(const Duration(milliseconds: 1)),
      ], loop: true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      controller.stop();
      await looping;
      final after = plays;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(plays, after);
      expect(plays, greaterThan(1));
      controller.dispose();
    });

    test('parallel, add and remove steps', () async {
      final controller = AgentCursorsController();
      await controller.play(AgentScript([
        AgentStep.add(agent('a')),
        AgentStep.add(agent('b')),
        AgentStep.parallel([
          AgentStep.move('a', const CursorTarget.point(Offset(1, 1))),
          AgentStep.move('b', const CursorTarget.point(Offset(2, 2))),
        ]),
        AgentStep.task('a', 'hello'),
        AgentStep.remove('b'),
      ]));
      expect(controller.agents.single.task, 'hello');
      controller.dispose();
    });

    test('dispose stops a playing script without errors', () async {
      final controller = AgentCursorsController(agents: [agent('a')]);
      final running = controller.play(AgentScript([
        AgentStep.wait(const Duration(milliseconds: 5)),
        AgentStep.click('a'),
      ], loop: true));
      controller.dispose();
      await running;
    });
  });

  group('SwarmConfig', () {
    test('builds repeatable agents and limits the count', () {
      const config = SwarmConfig(count: 80, maxCount: 20, seed: 1);
      expect(config.effectiveCount, 20);
      final a = config.agentAt(0);
      expect(a.id, 'agent-0');
      expect(a.name, 'worker·1');
      expect(config.agentAt(1).color, isNot(a.color));
      expect(config.agentAt(0), config.agentAt(0));
    });

    test('uses the name and task builders', () {
      final config = SwarmConfig(
        nameBuilder: (i) => 'bot $i',
        taskBuilder: (i) => null,
      );
      expect(config.agentAt(2).name, 'bot 2');
      expect(config.agentAt(2).task, isNull);
    });

    test('equal configs compare equal', () {
      expect(const SwarmConfig(count: 3, seed: 1), const SwarmConfig(count: 3, seed: 1));
      expect(const SwarmConfig(count: 3), isNot(const SwarmConfig(count: 4)));
    });
  });

  test('AgentStatus helpers', () {
    expect(AgentStatus.working.isActive, isTrue);
    expect(AgentStatus.done.isActive, isFalse);
    expect(AgentStatus.retried.label, 'retried');
    expect(AgentStatus.error.color, isNot(AgentStatus.done.color));
  });
}
