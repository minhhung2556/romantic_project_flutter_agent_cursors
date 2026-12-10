# Romantic Project - Flutter Agent Cursors

Animated cursors of many agents moving over your UI, with names, tasks, status badges, selection boxes and click ripples. The cursor is any widget you want: an arrow, an SVG, a GIF or a bubble with its own actions.

## Demo

![demo](https://raw.githubusercontent.com/minhhung2556/romantic_project_flutter_agent_cursors/master/demo.gif)

## Features

- Many cursors at once, each with a name, a task, a color and a status (`idle`, `working`, `done`, `retried`, `error`).
- Smooth curved movement to a point, a fraction of the screen or any widget found by a `GlobalKey`.
- Click ripples, lines to the target and a selection box with corner handles around the target widget.
- Custom cursor as a widget: SVG, GIF, image, or a bubble with buttons that receives taps.
- A controller to add, remove and drive agents from your own logic, and scripts to play a sequence of steps.
- A swarm mode that generates a configurable number of agents and makes them wander, with a seed for repeatable results.
- Touches pass through the overlay to your content, except on the cursors.
- No dependency other than Flutter.

## Platform setup

No setup is needed. The package works on Android, iOS, web and desktop.

## Usage samples

Drive agents from a controller and play a script:

```dart
final controller = AgentCursorsController(agents: [
  const AgentCursor(
    id: 'planner',
    name: 'planner·1',
    task: 'give cursors visible targets',
    color: Color(0xFFE91E63),
  ),
]);

AgentCursorOverlay(
  controller: controller,
  child: const MyScreen(),
);

controller.play(AgentScript([
  AgentStep.status('planner', AgentStatus.working),
  AgentStep.move('planner', CursorTarget.widget(buttonKey)),
  AgentStep.click('planner'),
  AgentStep.status('planner', AgentStatus.done),
]));
```

Use a custom widget as the cursor, for example an SVG with `flutter_svg` or an animated GIF:

```dart
AgentCursorOverlay(
  controller: controller,
  cursorBuilder: (context, agent) => SvgPicture.asset(
    'assets/my_cursor.svg',
    colorFilter: ColorFilter.mode(agent.color, BlendMode.srcIn),
  ),
  cursorSize: const Size(20, 20),
  child: const MyScreen(),
);
```

A bubble with its own action:

```dart
AgentCursorOverlay(
  controller: controller,
  labelMode: AgentLabelMode.none,
  cursorBuilder: (context, agent) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => debugPrint('tapped ${agent.name}'),
    child: MyBubble(agent: agent),
  ),
  child: const MyScreen(),
);
```

Generate a swarm of agents:

```dart
AgentCursorOverlay.swarm(
  count: 14,
  seed: 7,
  child: const MyScreen(),
);
```

## Customization

### AgentCursorOverlay

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `controller` | `AgentCursorsController?` | `null` | Holds and drives the agents. Optional with `.swarm`. |
| `child` | `Widget?` | `null` | Content under the cursors. Without it the overlay fills the space it is given. |
| `cursorBuilder` | `AgentCursorBuilder?` | `null` | Builds the cursor widget of an agent. Draws an arrow when `null`. |
| `cursorSize` | `Size?` | `null` | Forces the size of the cursor widget. The arrow is 20 x 20 when `null`. |
| `cursorAnchor` | `Alignment` | `Alignment.topLeft` | The point of the cursor widget placed on the target. |
| `rotateWithMotion` | `bool` | `false` | Turns the cursor widget toward the direction of the movement. |
| `labelMode` | `AgentLabelMode` | `all` (`onlyActive` for `.swarm`) | Which cursors show a label: `all`, `none` or `onlyActive`. |
| `labelBuilder` | `AgentLabelBuilder?` | `null` | Replaces the default label. |
| `labelOffset` | `Offset` | `Offset(14, 16)` | Position of the label from the top left of the cursor widget. |
| `showLinks` | `bool` | `true` | Draws a line from a moving cursor to its target. |
| `showSelection` | `bool` | `true` | Draws a selection box around the target widget of a working agent. |
| `showRipples` | `bool` | `true` | Draws a ripple on each click. |
| `speed` | `double` | `1` | Speed of the cursors. `2` is twice as fast. |
| `onCursorTap` | `void Function(AgentCursor)?` | `null` | Called when a cursor that does not handle taps itself is tapped. |
| `clipBehavior` | `Clip` | `Clip.hardEdge` | How the content is clipped. |

### AgentCursorOverlay.swarm

Takes the parameters above, plus:

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `count` | `int` | `8` | Number of agents to generate. |
| `maxCount` | `int` | `50` | Upper limit of `count`. |
| `seed` | `int?` | `null` | Seed of the random generator for repeatable results. |
| `palette` | `List<Color>` | built-in list | Colors used in turn. |
| `nameBuilder` | `String Function(int)?` | `worker·N` | Builds the name of an agent. |
| `taskBuilder` | `String? Function(int)?` | built-in list | Builds the task of an agent. |
| `wanderInterval` | `Duration` | `1800 ms` | Pause between two moves. |
| `churn` | `bool` | `false` | Agents leave and join while the swarm runs. |

### AgentCursor

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `id` | `String` | required | Unique id used by the controller. |
| `name` | `String` | required | Name shown in the label. |
| `color` | `Color` | required | Accent color of the cursor, label and effects. |
| `task` | `String?` | `null` | Short description shown in the label. |
| `status` | `AgentStatus` | `idle` | Current status. |
| `target` | `CursorTarget?` | `null` | Initial target. |
| `icon` | `AgentCursorBuilder?` | `null` | Cursor widget for this agent only. Overrides `cursorBuilder`. |

### AgentCursorsController

| Method | Description |
| --- | --- |
| `add(agent)` / `remove(id)` / `clear()` | Add, remove or clear agents. |
| `setCount(n)` | Adds or removes agents until there are `n`. |
| `moveTo(id, target)` | Moves a cursor. The future completes on arrival. |
| `click(id)` | Clicks where the cursor stands, with a ripple. |
| `setStatus(id, status)` / `setTask(id, task)` | Updates the badge and the task text. |
| `play(script)` / `stop()` | Plays a script or stops it. |

### CursorTarget

| Constructor | Description |
| --- | --- |
| `CursorTarget.point(offset)` | A point in the overlay, in logical pixels. |
| `CursorTarget.fraction(offset)` | A fraction of the overlay size. |
| `CursorTarget.widget(key, alignment: ...)` | A point on the widget of a `GlobalKey`. |

### AgentStep

`move(id, target, wait: true)`, `click(id)`, `status(id, status)`, `task(id, task)`, `add(agent)`, `remove(id)`, `wait(duration)` and `parallel(steps)`. Put steps in an `AgentScript(steps, loop: true)` to repeat them.

## Development environment

- Flutter >=3.47.0 and Dart ^3.13.0.
- The example uses `material_ui`.
- Run `flutter analyze` and `flutter test` in the package folder.
