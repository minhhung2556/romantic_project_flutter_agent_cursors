import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../controller/agent_cursors_controller.dart';
import '../models/agent_status.dart';
import '../models/cursor_target.dart';
import '../models/swarm_config.dart';

/// Makes the agents of a [SwarmConfig] wander over the overlay on their own.
class SwarmDriver {
  /// Creates a driver that fills [controller] as [config] describes.
  SwarmDriver(this.controller, this.config)
      : _random = math.Random(config.seed),
        _nextIndex = config.effectiveCount;

  /// The controller that holds the agents.
  final AgentCursorsController controller;

  /// The swarm configuration.
  final SwarmConfig config;

  final math.Random _random;
  int _nextIndex;
  Timer? _timer;
  bool _stopped = false;

  /// Generates the agents and starts the movement.
  void start() {
    controller.generator = config.agentAt;
    controller.setCount(config.effectiveCount);
    _timer = Timer.periodic(config.wanderInterval, (_) => _step());
    _step();
  }

  /// Stops the movement. The agents stay in the controller.
  void stop() {
    _stopped = true;
    _timer?.cancel();
    _timer = null;
  }

  void _step() {
    if (_stopped) return;
    if (config.churn && controller.count > 1 && _random.nextDouble() < 0.25) {
      final agents = controller.agents;
      controller.remove(agents[_random.nextInt(agents.length)].id);
      controller.add(config.agentAt(_nextIndex++));
    }
    for (final agent in controller.agents) {
      if (_random.nextDouble() < 0.7) _wander(agent.id);
    }
  }

  void _wander(String id) {
    controller.setStatus(id, AgentStatus.working);
    final target = CursorTarget.fraction(
      Offset(0.08 + 0.84 * _random.nextDouble(),
          0.08 + 0.84 * _random.nextDouble()),
    );
    controller.moveTo(id, target).then((_) {
      if (_stopped) return;
      if (_random.nextDouble() < 0.5) controller.click(id);
      final roll = _random.nextDouble();
      controller.setStatus(
        id,
        roll < 0.1
            ? AgentStatus.retried
            : roll < 0.55
                ? AgentStatus.done
                : AgentStatus.working,
      );
    });
  }
}
