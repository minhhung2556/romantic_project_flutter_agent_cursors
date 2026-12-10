import 'package:flutter/widgets.dart';

import '../models/agent_cursor.dart';
import '../models/agent_status.dart';

/// The default label next to a cursor: the name, the task and a status badge.
class AgentLabel extends StatelessWidget {
  /// Creates a label for [agent].
  const AgentLabel({super.key, required this.agent, this.maxWidth = 180});

  /// The agent described by the label.
  final AgentCursor agent;

  /// The widest the label may be. Longer texts end with an ellipsis.
  final double maxWidth;

  static const TextStyle _style = TextStyle(
    fontSize: 11,
    height: 1.25,
    fontWeight: FontWeight.w600,
    color: Color(0xFFFFFFFF),
    decoration: TextDecoration.none,
  );

  @override
  Widget build(BuildContext context) {
    final task = agent.task;
    final showBadge = agent.status == AgentStatus.retried ||
        agent.status == AgentStatus.error ||
        agent.status == AgentStatus.done;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: agent.color,
          borderRadius: BorderRadius.circular(6),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: DefaultTextStyle(
            style: _style,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        agent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (showBadge) ...<Widget>[
                      const SizedBox(width: 4),
                      _Badge(status: agent.status),
                    ],
                  ],
                ),
                if (task != null && task.isNotEmpty)
                  Text(
                    task,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: Color(0xE6FFFFFF),
                      decoration: TextDecoration.none,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.status});

  final AgentStatus status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Text(
          status.label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: status.color,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
