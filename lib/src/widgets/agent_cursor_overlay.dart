import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../controller/agent_cursors_controller.dart';
import '../models/agent_cursor.dart';
import '../models/agent_status.dart';
import '../models/swarm_config.dart';
import '../painters/arrow_cursor_painter.dart';
import '../painters/effects_painter.dart';
import '../utils/motion.dart';
import '../utils/swarm_driver.dart';
import 'agent_label.dart';

/// Builds the label of a cursor.
typedef AgentLabelBuilder = Widget Function(
  BuildContext context,
  AgentCursor agent,
);

/// Shows the cursors of many agents moving over [child].
///
/// Each cursor is a real widget, so a custom cursor can be an image, a GIF or
/// a bubble with buttons and receives taps. The overlay lets touches through
/// everywhere except on the cursors themselves.
///
/// Give it a [controller] to drive the agents, or use
/// [AgentCursorOverlay.swarm] to generate them.
class AgentCursorOverlay extends StatefulWidget {
  /// Creates an overlay driven by [controller].
  ///
  /// When [child] is `null` the overlay fills the space it is given, so it
  /// needs bounded constraints.
  const AgentCursorOverlay({
    super.key,
    this.controller,
    this.child,
    this.cursorBuilder,
    this.cursorSize,
    this.cursorAnchor = Alignment.topLeft,
    this.rotateWithMotion = false,
    this.labelMode = AgentLabelMode.all,
    this.labelBuilder,
    this.labelOffset = const Offset(14, 16),
    this.showLinks = true,
    this.showSelection = true,
    this.showRipples = true,
    this.speed = 1,
    this.onCursorTap,
    this.clipBehavior = Clip.hardEdge,
  }) : swarm = null;

  /// Creates an overlay that generates [count] agents and makes them wander.
  ///
  /// The other swarm parameters are described in [SwarmConfig]. A [controller]
  /// may be given to read or change the generated agents.
  AgentCursorOverlay.swarm({
    super.key,
    this.controller,
    this.child,
    int count = 8,
    int maxCount = 50,
    int? seed,
    List<Color> palette = kDefaultAgentPalette,
    String Function(int index)? nameBuilder,
    String? Function(int index)? taskBuilder,
    Duration wanderInterval = const Duration(milliseconds: 1800),
    bool churn = false,
    this.cursorBuilder,
    this.cursorSize,
    this.cursorAnchor = Alignment.topLeft,
    this.rotateWithMotion = false,
    this.labelMode = AgentLabelMode.onlyActive,
    this.labelBuilder,
    this.labelOffset = const Offset(14, 16),
    this.showLinks = true,
    this.showSelection = true,
    this.showRipples = true,
    this.speed = 1,
    this.onCursorTap,
    this.clipBehavior = Clip.hardEdge,
  }) : swarm = SwarmConfig(
          count: count,
          maxCount: maxCount,
          seed: seed,
          palette: palette,
          nameBuilder: nameBuilder,
          taskBuilder: taskBuilder,
          wanderInterval: wanderInterval,
          churn: churn,
        );

  /// The controller that holds and drives the agents. When `null` the overlay
  /// creates its own, which is only useful together with [swarm].
  final AgentCursorsController? controller;

  /// The generated swarm, or `null`.
  final SwarmConfig? swarm;

  /// The content under the cursors.
  final Widget? child;

  /// Builds the cursor widget of an agent. It can return any widget, for
  /// example an SVG, a GIF or a bubble with buttons. When `null`, an arrow
  /// filled with the agent color is drawn.
  ///
  /// [AgentCursor.icon] overrides it for one agent.
  final AgentCursorBuilder? cursorBuilder;

  /// The size forced on the cursor widget. When `null`, the arrow is 20 x 20
  /// and a custom widget keeps its own size.
  final Size? cursorSize;

  /// The point of the cursor widget placed exactly on the target, such as the
  /// tip of an arrow. `Alignment.topLeft` is the top left corner and
  /// `Alignment.center` is the middle.
  final Alignment cursorAnchor;

  /// Whether the cursor widget turns to face the direction of the movement,
  /// with its right side pointing forward.
  final bool rotateWithMotion;

  /// Which cursors show a label.
  final AgentLabelMode labelMode;

  /// Builds the label. Defaults to [AgentLabel].
  final AgentLabelBuilder? labelBuilder;

  /// The position of the label from the top left of the cursor widget.
  final Offset labelOffset;

  /// Whether a line joins a moving cursor to its target.
  final bool showLinks;

  /// Whether a box with corner handles surrounds the target widget of a
  /// working agent.
  final bool showSelection;

  /// Whether a ripple shows when an agent clicks.
  final bool showRipples;

  /// The speed of the cursors. `2` is twice as fast.
  final double speed;

  /// Called when a cursor widget is tapped.
  final void Function(AgentCursor agent)? onCursorTap;

  /// How the content is clipped.
  final Clip clipBehavior;

  @override
  State<AgentCursorOverlay> createState() => _AgentCursorOverlayState();
}

class _Pose {
  const _Pose(this.position, this.angle);

  final Offset position;
  final double angle;
}

class _Track {
  _Track(this.position) : motion = ValueNotifier<_Pose>(_Pose(position, 0));

  final ValueNotifier<_Pose> motion;
  Offset position;
  double angle = 0;
  Offset from = Offset.zero;
  Offset control = Offset.zero;
  Offset to = Offset.zero;
  Duration start = Duration.zero;
  Duration duration = Duration.zero;
  bool moving = false;
  int moveRev = 0;
  int clickRev = 0;
}

class _AgentCursorOverlayState extends State<AgentCursorOverlay>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final EffectsPainter _painter;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final Map<String, _Track> _tracks = <String, _Track>{};
  final List<CursorLink> _links = <CursorLink>[];
  final List<CursorRipple> _ripples = <CursorRipple>[];
  final List<CursorSelection> _selections = <CursorSelection>[];

  AgentCursorsController? _own;
  AgentCursorsController? _bound;
  SwarmDriver? _driver;
  Duration _offset = Duration.zero;
  Duration _now = Duration.zero;

  AgentCursorsController get _controller =>
      widget.controller ?? (_own ??= AgentCursorsController());

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _painter = EffectsPainter(
      links: _links,
      ripples: _ripples,
      selections: _selections,
      clock: () => _now,
      repaint: _frame,
    );
    _bind();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startSwarm();
      _sync();
    });
  }

  @override
  void didUpdateWidget(AgentCursorOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _driver?.stop();
      _driver = null;
      _unbind();
      _bind();
      _startSwarm();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sync();
      });
    } else if (oldWidget.swarm != widget.swarm) {
      _driver?.stop();
      _driver = null;
      _startSwarm();
    }
  }

  void _bind() {
    final controller = _controller;
    _bound = controller;
    controller.attach();
    controller.addListener(_onControllerChanged);
  }

  void _unbind() {
    final controller = _bound;
    if (controller == null) return;
    controller.removeListener(_onControllerChanged);
    controller.detach();
    _bound = null;
  }

  void _startSwarm() {
    final config = widget.swarm;
    if (config == null) return;
    _driver = SwarmDriver(_controller, config)..start();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sync();
      });
    } else {
      _sync();
    }
  }

  Offset _spawnPoint(String id, Size size) => Offset(
        size.width * (0.1 + 0.8 * CursorMotion.unitHash(id, 1)),
        size.height * (0.1 + 0.8 * CursorMotion.unitHash(id, 2)),
      );

  void _sync() {
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.hasSize) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sync();
      });
      return;
    }
    final controller = _controller;
    final live = <String>{};
    for (final agent in controller.agents) {
      live.add(agent.id);
      var track = _tracks[agent.id];
      if (track == null) {
        track = _Track(_spawnPoint(agent.id, object.size))
          ..clickRev = controller.clickRevisionOf(agent.id);
        _tracks[agent.id] = track;
      }
      final moveRev = controller.moveRevisionOf(agent.id);
      if (moveRev != track.moveRev) {
        track.moveRev = moveRev;
        _startMove(agent, track, object);
      }
      final clickRev = controller.clickRevisionOf(agent.id);
      if (clickRev != track.clickRev) {
        track.clickRev = clickRev;
        if (widget.showRipples) {
          _ripples.add(CursorRipple(track.position, agent.color, _now));
          _ensureTicking();
        }
      }
    }
    final dead = <_Track>[];
    _tracks.removeWhere((id, track) {
      final remove = !live.contains(id);
      if (remove) dead.add(track);
      return remove;
    });
    if (dead.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final track in dead) {
          track.motion.dispose();
        }
      });
    }
    _refreshEffects(object);
    _frame.value++;
    setState(() {});
  }

  void _startMove(AgentCursor agent, _Track track, RenderBox box) {
    final controller = _controller;
    final destination = agent.target?.resolve(box);
    if (destination == null) {
      controller.reportArrival(agent.id);
      return;
    }
    final distance = (destination - track.position).distance;
    if (distance < 0.5) {
      track.position = destination;
      track.motion.value = _Pose(destination, track.angle);
      controller.reportArrival(agent.id);
      return;
    }
    track
      ..from = track.position
      ..to = destination
      ..control = CursorMotion.control(
        track.position,
        destination,
        CursorMotion.unitHash(agent.id, track.moveRev),
      )
      ..duration = CursorMotion.duration(distance, speed: widget.speed)
      ..start = _now
      ..moving = true;
    _ensureTicking();
  }

  void _ensureTicking() {
    if (_ticker.isActive) return;
    _offset = _now;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    _now = _offset + elapsed;
    var active = false;
    for (final entry in _tracks.entries) {
      final track = entry.value;
      if (!track.moving) continue;
      final progress = ((_now - track.start).inMicroseconds /
              track.duration.inMicroseconds)
          .clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(progress);
      track
        ..position = CursorMotion.pointAt(
          track.from,
          track.control,
          track.to,
          eased,
        )
        ..angle = CursorMotion.angleAt(
          track.from,
          track.control,
          track.to,
          eased,
        );
      track.motion.value = _Pose(track.position, track.angle);
      if (progress >= 1) {
        track.moving = false;
        _controller.reportArrival(entry.key);
      } else {
        active = true;
      }
    }
    _ripples.removeWhere(
      (ripple) => _now - ripple.start > CursorRipple.lifetime,
    );
    if (_ripples.isNotEmpty) active = true;
    final object = context.findRenderObject();
    if (object is RenderBox && object.hasSize) _refreshEffects(object);
    _frame.value++;
    if (!active && _ticker.isActive) _ticker.stop();
  }

  void _refreshEffects(RenderBox box) {
    _links.clear();
    _selections.clear();
    final controller = _controller;
    for (final entry in _tracks.entries) {
      final agent = controller.agentById(entry.key);
      if (agent == null) continue;
      final track = entry.value;
      if (widget.showLinks && track.moving) {
        _links.add(CursorLink(track.position, track.to, agent.color));
      }
      if (widget.showSelection &&
          !track.moving &&
          agent.status == AgentStatus.working) {
        final rect = agent.target?.resolveRect(box);
        if (rect != null) _selections.add(CursorSelection(rect, agent.color));
      }
    }
  }

  @override
  void dispose() {
    _driver?.stop();
    _unbind();
    _ticker.dispose();
    for (final track in _tracks.values) {
      track.motion.dispose();
    }
    _frame.dispose();
    _own?.dispose();
    super.dispose();
  }

  bool _showLabel(AgentCursor agent) => switch (widget.labelMode) {
        AgentLabelMode.all => true,
        AgentLabelMode.none => false,
        AgentLabelMode.onlyActive => agent.status.isActive,
      };

  @override
  Widget build(BuildContext context) {
    final agents = _controller.agents;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: widget.clipBehavior,
      children: <Widget>[
        if (widget.child != null) widget.child!,
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _painter),
            ),
          ),
        ),
        for (final agent in agents)
          if (_tracks[agent.id] case final track?)
            Positioned.fill(
              key: ValueKey<String>(agent.id),
              child: _CursorSlot(
                agent: agent,
                motion: track.motion,
                cursorBuilder: widget.cursorBuilder,
                cursorSize: widget.cursorSize,
                anchor: widget.cursorAnchor,
                rotate: widget.rotateWithMotion,
                showLabel: _showLabel(agent),
                labelBuilder: widget.labelBuilder,
                labelOffset: widget.labelOffset,
                onTap: widget.onCursorTap,
              ),
            ),
      ],
    );
  }
}

class _CursorSlot extends StatelessWidget {
  const _CursorSlot({
    required this.agent,
    required this.motion,
    required this.cursorBuilder,
    required this.cursorSize,
    required this.anchor,
    required this.rotate,
    required this.showLabel,
    required this.labelBuilder,
    required this.labelOffset,
    required this.onTap,
  });

  final AgentCursor agent;
  final ValueListenable<_Pose> motion;
  final AgentCursorBuilder? cursorBuilder;
  final Size? cursorSize;
  final Alignment anchor;
  final bool rotate;
  final bool showLabel;
  final AgentLabelBuilder? labelBuilder;
  final Offset labelOffset;
  final void Function(AgentCursor agent)? onTap;

  @override
  Widget build(BuildContext context) {
    final custom = agent.icon ?? cursorBuilder;
    Widget cursor;
    if (custom != null) {
      cursor = custom(context, agent);
      if (cursorSize != null) {
        cursor = SizedBox.fromSize(size: cursorSize, child: cursor);
      }
    } else {
      cursor = CustomPaint(
        size: cursorSize ?? const Size(20, 20),
        painter: ArrowCursorPainter(color: agent.color),
      );
    }
    if (rotate) {
      final child = cursor;
      cursor = ValueListenableBuilder<_Pose>(
        valueListenable: motion,
        child: child,
        builder: (context, pose, child) => Transform.rotate(
          angle: pose.angle,
          alignment: anchor,
          child: child,
        ),
      );
    }
    Widget content = FractionalTranslation(
      translation: Offset(-(anchor.x + 1) / 2, -(anchor.y + 1) / 2),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          cursor,
          if (showLabel)
            Positioned(
              left: labelOffset.dx,
              top: labelOffset.dy,
              child: IgnorePointer(
                child: labelBuilder?.call(context, agent) ??
                    AgentLabel(agent: agent),
              ),
            ),
        ],
      ),
    );
    final tap = onTap;
    if (tap != null) {
      content = GestureDetector(onTap: () => tap(agent), child: content);
    }
    // Transform stays outermost: it does not check its own bounds when hit
    // testing, so a cursor far from its layout position still receives taps.
    return Align(
      alignment: Alignment.topLeft,
      child: ValueListenableBuilder<_Pose>(
        valueListenable: motion,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 250),
          builder: (context, opacity, child) =>
              Opacity(opacity: opacity, child: child),
          child: RepaintBoundary(child: content),
        ),
        builder: (context, pose, child) =>
            Transform.translate(offset: pose.position, child: child),
      ),
    );
  }
}
