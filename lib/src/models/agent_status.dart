import 'package:flutter/widgets.dart';

/// The state an agent is in. It drives the badge on the label and the default
/// accent color of the status.
enum AgentStatus {
  /// The agent is waiting and has nothing to do.
  idle,

  /// The agent is working on its task.
  working,

  /// The agent finished its task.
  done,

  /// The agent failed once and is trying again.
  retried,

  /// The agent failed.
  error;

  /// A short lowercase text describing the status, shown in the label badge.
  String get label => name;

  /// The default color that represents the status.
  Color get color => switch (this) {
        AgentStatus.idle => const Color(0xFF9E9E9E),
        AgentStatus.working => const Color(0xFF2196F3),
        AgentStatus.done => const Color(0xFF4CAF50),
        AgentStatus.retried => const Color(0xFFFF9800),
        AgentStatus.error => const Color(0xFFF44336),
      };

  /// Whether the label of an agent with this status is shown when the label
  /// mode is [AgentLabelMode.onlyActive].
  bool get isActive =>
      this == AgentStatus.working ||
      this == AgentStatus.retried ||
      this == AgentStatus.error;
}

/// Controls which cursors show their label.
enum AgentLabelMode {
  /// Every cursor shows its label.
  all,

  /// No cursor shows its label.
  none,

  /// Only cursors whose [AgentStatus.isActive] is true show their label.
  onlyActive,
}
