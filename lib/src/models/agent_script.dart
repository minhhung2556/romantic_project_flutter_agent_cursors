import '../controller/agent_cursors_controller.dart';
import 'agent_cursor.dart';
import 'agent_status.dart';
import 'cursor_target.dart';

/// One step of an [AgentScript].
class AgentStep {
  AgentStep._(this._run);

  /// Moves the agent [id] to [target].
  ///
  /// When [wait] is true the next step starts after the cursor arrives.
  factory AgentStep.move(String id, CursorTarget target, {bool wait = true}) {
    return AgentStep._((controller) {
      final arrival = controller.moveTo(id, target);
      return wait ? arrival : Future<void>.value();
    });
  }

  /// Makes the agent [id] click where it stands.
  factory AgentStep.click(String id) {
    return AgentStep._((controller) async => controller.click(id));
  }

  /// Sets the status of the agent [id].
  factory AgentStep.status(String id, AgentStatus status) {
    return AgentStep._(
      (controller) async => controller.setStatus(id, status),
    );
  }

  /// Sets the task text of the agent [id].
  factory AgentStep.task(String id, String? task) {
    return AgentStep._((controller) async => controller.setTask(id, task));
  }

  /// Adds an agent.
  factory AgentStep.add(AgentCursor agent) {
    return AgentStep._((controller) async => controller.add(agent));
  }

  /// Removes the agent [id].
  factory AgentStep.remove(String id) {
    return AgentStep._((controller) async => controller.remove(id));
  }

  /// Pauses the script for [duration].
  factory AgentStep.wait(Duration duration) {
    return AgentStep._((controller) => Future<void>.delayed(duration));
  }

  /// Runs [steps] at the same time and continues when all of them finish.
  factory AgentStep.parallel(List<AgentStep> steps) {
    return AgentStep._(
      (controller) => Future.wait(steps.map((step) => step.run(controller))),
    );
  }

  final Future<void> Function(AgentCursorsController controller) _run;

  /// Runs the step on [controller].
  Future<void> run(AgentCursorsController controller) => _run(controller);
}

/// A list of steps played one after another by
/// [AgentCursorsController.play].
class AgentScript {
  /// Creates a script. When [loop] is true it starts over after the last step.
  const AgentScript(this.steps, {this.loop = false});

  /// The steps, played in order.
  final List<AgentStep> steps;

  /// Whether the script repeats until [AgentCursorsController.stop].
  final bool loop;
}
