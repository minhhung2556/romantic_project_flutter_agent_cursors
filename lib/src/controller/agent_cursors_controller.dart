import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/agent_cursor.dart';
import '../models/agent_script.dart';
import '../models/agent_status.dart';
import '../models/cursor_target.dart';
import '../models/swarm_config.dart';

class _Record {
  _Record(this.agent, {this.moveRevision = 0});

  AgentCursor agent;
  int moveRevision;
  int clickRevision = 0;
  Completer<void>? arrival;
}

/// Holds the agents shown by an [AgentCursorOverlay] and drives them.
///
/// Create one controller, give it to the overlay, then call [moveTo],
/// [click], [setStatus], [add], [remove] or [play] from anywhere.
class AgentCursorsController extends ChangeNotifier {
  /// Creates a controller with an optional list of starting [agents].
  ///
  /// [generator] builds the agents added by [setCount].
  AgentCursorsController({
    Iterable<AgentCursor> agents = const <AgentCursor>[],
    this.generator,
  }) {
    for (final agent in agents) {
      _records[agent.id] = _Record(
        agent,
        moveRevision: agent.target == null ? 0 : 1,
      );
    }
  }

  /// Builds the agent at an index for [setCount]. When `null`, a default
  /// generator is used.
  AgentCursor Function(int index)? generator;

  final LinkedHashMap<String, _Record> _records =
      LinkedHashMap<String, _Record>();
  int _nextIndex = 0;
  int _attached = 0;
  int _playToken = 0;
  bool _disposed = false;

  /// The agents, in the order they were added.
  List<AgentCursor> get agents =>
      List<AgentCursor>.unmodifiable(_records.values.map((r) => r.agent));

  /// The number of agents.
  int get count => _records.length;

  /// Returns the agent with [id], or `null`.
  AgentCursor? agentById(String id) => _records[id]?.agent;

  /// Adds [agent]. When an agent with the same id exists, it is replaced and
  /// keeps its place on screen.
  void add(AgentCursor agent) {
    final existing = _records[agent.id];
    if (existing == null) {
      _records[agent.id] = _Record(
        agent,
        moveRevision: agent.target == null ? 0 : 1,
      );
    } else {
      if (agent.target != null && agent.target != existing.agent.target) {
        existing.moveRevision++;
      }
      existing.agent = agent;
    }
    notifyListeners();
  }

  /// Removes the agent with [id]. Does nothing when it does not exist.
  void remove(String id) {
    final record = _records.remove(id);
    if (record == null) return;
    _complete(record);
    notifyListeners();
  }

  /// Removes every agent.
  void clear() {
    if (_records.isEmpty) return;
    for (final record in _records.values) {
      _complete(record);
    }
    _records.clear();
    notifyListeners();
  }

  /// Adds or removes agents until there are [n]. Agents already shown keep
  /// their state.
  void setCount(int n) {
    final wanted = n < 0 ? 0 : n;
    if (wanted == _records.length) return;
    while (_records.length < wanted) {
      var agent = _generate(_nextIndex++);
      while (_records.containsKey(agent.id)) {
        agent = _generate(_nextIndex++);
      }
      _records[agent.id] = _Record(agent);
    }
    while (_records.length > wanted) {
      final last = _records.keys.last;
      _complete(_records.remove(last)!);
    }
    notifyListeners();
  }

  AgentCursor _generate(int index) =>
      (generator ?? const SwarmConfig().agentAt)(index);

  /// Moves the cursor of [id] to [target].
  ///
  /// The returned future completes when the cursor arrives, when another move
  /// replaces this one, when the agent is removed, or at once when no overlay
  /// shows the controller.
  Future<void> moveTo(String id, CursorTarget target) {
    final record = _records[id];
    if (record == null) return Future<void>.value();
    record.arrival?.complete();
    record.arrival = null;
    record.agent = record.agent.copyWith(target: target);
    record.moveRevision++;
    Future<void> result = Future<void>.value();
    if (_attached > 0) {
      final completer = Completer<void>();
      record.arrival = completer;
      result = completer.future;
    }
    notifyListeners();
    return result;
  }

  /// Makes the cursor of [id] click where it stands, with a ripple.
  void click(String id) {
    final record = _records[id];
    if (record == null) return;
    record.clickRevision++;
    notifyListeners();
  }

  /// Sets the status of [id].
  void setStatus(String id, AgentStatus status) {
    final record = _records[id];
    if (record == null || record.agent.status == status) return;
    record.agent = record.agent.copyWith(status: status);
    notifyListeners();
  }

  /// Sets the task text of [id].
  void setTask(String id, String? task) {
    final record = _records[id];
    if (record == null || record.agent.task == task) return;
    final agent = record.agent;
    record.agent = AgentCursor(
      id: agent.id,
      name: agent.name,
      color: agent.color,
      status: agent.status,
      target: agent.target,
      icon: agent.icon,
      task: task,
    );
    notifyListeners();
  }

  /// Plays [script], stopping any script already playing.
  ///
  /// The future completes when the script ends or is stopped.
  Future<void> play(AgentScript script) async {
    final token = ++_playToken;
    do {
      for (final step in script.steps) {
        if (token != _playToken || _disposed) return;
        await step.run(this);
      }
      // Yield so a looping script that never waits cannot block the event loop.
      await Future<void>.delayed(Duration.zero);
    } while (script.loop && token == _playToken && !_disposed);
  }

  /// Stops the script started by [play].
  void stop() => _playToken++;

  /// The number of moves started for [id]. Used by the overlay to detect a
  /// new move.
  int moveRevisionOf(String id) => _records[id]?.moveRevision ?? 0;

  /// The number of clicks made for [id]. Used by the overlay to detect a new
  /// click.
  int clickRevisionOf(String id) => _records[id]?.clickRevision ?? 0;

  /// Called by the overlay when it starts showing this controller.
  void attach() => _attached++;

  /// Called by the overlay when it stops showing this controller.
  void detach() {
    if (_attached > 0) _attached--;
    if (_attached == 0) {
      for (final record in _records.values) {
        _complete(record);
      }
    }
  }

  /// Called by the overlay when the cursor of [id] reaches its target.
  void reportArrival(String id) {
    final record = _records[id];
    if (record == null) return;
    _complete(record);
  }

  void _complete(_Record record) {
    final completer = record.arrival;
    record.arrival = null;
    if (completer != null && !completer.isCompleted) completer.complete();
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _playToken++;
    for (final record in _records.values) {
      _complete(record);
    }
    super.dispose();
  }
}
