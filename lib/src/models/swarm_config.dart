import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'agent_cursor.dart';

/// The default colors used for generated agents.
const List<Color> kDefaultAgentPalette = <Color>[
  Color(0xFFE91E63),
  Color(0xFFFF9800),
  Color(0xFF2196F3),
  Color(0xFF9C27B0),
  Color(0xFF00BCD4),
  Color(0xFF4CAF50),
  Color(0xFFFFC107),
  Color(0xFF795548),
];

const List<String> _defaultTasks = <String>[
  'refactor the layout',
  'fix the failing test',
  'add a loading state',
  'review the pull request',
  'update the theme colors',
  'write the unit tests',
  'optimize the list view',
  'translate the strings',
];

/// Describes how a swarm of agents is generated and how it behaves.
///
/// Pass it to [AgentCursorOverlay.swarm] through its named parameters.
@immutable
class SwarmConfig {
  /// Creates a swarm configuration.
  ///
  /// [count] is limited to [maxCount].
  const SwarmConfig({
    this.count = 8,
    this.maxCount = 50,
    this.seed,
    this.palette = kDefaultAgentPalette,
    this.nameBuilder,
    this.taskBuilder,
    this.wanderInterval = const Duration(milliseconds: 1800),
    this.churn = false,
  })  : assert(count >= 0, 'count must not be negative'),
        assert(maxCount >= 1, 'maxCount must be at least 1');

  /// The number of agents to generate.
  final int count;

  /// The upper limit of [count].
  final int maxCount;

  /// The seed of the random generator. The same seed gives the same colors,
  /// names and moves, which makes demos and tests repeatable.
  final int? seed;

  /// The colors used in turn for the generated agents.
  final List<Color> palette;

  /// Builds the name of the agent at an index. Defaults to `worker·1`,
  /// `worker·2`, and so on.
  final String Function(int index)? nameBuilder;

  /// Builds the task of the agent at an index. Defaults to a built-in list.
  final String? Function(int index)? taskBuilder;

  /// The pause between two moves of the swarm.
  final Duration wanderInterval;

  /// Whether agents leave and join while the swarm runs.
  final bool churn;

  @override
  bool operator ==(Object other) =>
      other is SwarmConfig &&
      other.count == count &&
      other.maxCount == maxCount &&
      other.seed == seed &&
      listEquals(other.palette, palette) &&
      other.nameBuilder == nameBuilder &&
      other.taskBuilder == taskBuilder &&
      other.wanderInterval == wanderInterval &&
      other.churn == churn;

  @override
  int get hashCode => Object.hash(
        count,
        maxCount,
        seed,
        Object.hashAll(palette),
        nameBuilder,
        taskBuilder,
        wanderInterval,
        churn,
      );

  /// The number of agents after applying [maxCount].
  int get effectiveCount => count > maxCount ? maxCount : count;

  /// Generates the agent at [index].
  AgentCursor agentAt(int index) {
    final colors = palette.isEmpty ? kDefaultAgentPalette : palette;
    return AgentCursor(
      id: 'agent-$index',
      name: nameBuilder?.call(index) ?? 'worker·${index + 1}',
      color: colors[index % colors.length],
      task: taskBuilder != null
          ? taskBuilder!(index)
          : _defaultTasks[index % _defaultTasks.length],
    );
  }
}
