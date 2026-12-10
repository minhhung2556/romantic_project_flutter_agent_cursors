## [1.0.0] - 10/12/2026

* Initial release.
* `AgentCursorOverlay`: shows the cursors of many agents moving over any widget, with labels, status badges, click ripples, links to the target and a selection box around the target widget.
* Cursors are real widgets: `cursorBuilder` accepts any widget such as an SVG, a GIF or a bubble with its own actions, and `cursorAnchor` sets the point placed on the target.
* `AgentCursorsController`: `add`, `remove`, `setCount`, `moveTo`, `click`, `setStatus`, `setTask`, `play` and `stop`.
* `AgentScript` and `AgentStep` to play a sequence of moves, clicks and status changes, in order or in parallel, with optional looping.
* `AgentCursorOverlay.swarm` generates and moves a configurable number of agents, with a seed for repeatable results.
* Targets: a point, a fraction of the overlay or a widget found through a `GlobalKey`.
* Example: a design canvas with script, swarm and bubble demos for Android, iOS and web.
