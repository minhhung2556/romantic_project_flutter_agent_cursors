import 'package:flutter/widgets.dart';

import 'agent_status.dart';
import 'cursor_target.dart';

/// Builds the widget of one cursor.
typedef AgentCursorBuilder = Widget Function(
  BuildContext context,
  AgentCursor agent,
);

/// The data of one agent shown as a cursor.
@immutable
class AgentCursor {
  /// Creates an agent. [id] must be unique inside one controller.
  const AgentCursor({
    required this.id,
    required this.name,
    required this.color,
    this.task,
    this.status = AgentStatus.idle,
    this.target,
    this.icon,
  });

  /// The unique id used to address the agent in the controller.
  final String id;

  /// The name shown in the label.
  final String name;

  /// The accent color of the cursor, the label and the effects.
  final Color color;

  /// A short description of what the agent is doing, shown in the label.
  final String? task;

  /// The current status.
  final AgentStatus status;

  /// The target the agent moves to. Set through
  /// [AgentCursorsController.moveTo] while the agent is shown.
  final CursorTarget? target;

  /// A builder of the cursor widget for this agent only. It overrides
  /// [AgentCursorOverlay.cursorBuilder].
  final AgentCursorBuilder? icon;

  /// Returns a copy with the given fields replaced.
  AgentCursor copyWith({
    String? name,
    Color? color,
    String? task,
    AgentStatus? status,
    CursorTarget? target,
    AgentCursorBuilder? icon,
  }) {
    return AgentCursor(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
      task: task ?? this.task,
      status: status ?? this.status,
      target: target ?? this.target,
      icon: icon ?? this.icon,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AgentCursor &&
      other.id == id &&
      other.name == name &&
      other.color == color &&
      other.task == task &&
      other.status == status &&
      other.target == target &&
      other.icon == icon;

  @override
  int get hashCode =>
      Object.hash(id, name, color, task, status, target, icon);

  @override
  String toString() => 'AgentCursor($id, $name, $status)';
}
