import 'package:flutter_agent_cursors/flutter_agent_cursors.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'flutter_agent_cursors',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const DemoPage(),
    );
  }
}

enum DemoMode { script, swarm, bubble }

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _titleKey = GlobalKey();
  final _imageKey = GlobalKey();
  final _buttonKey = GlobalKey();
  final _fieldKey = GlobalKey();

  final _controller = AgentCursorsController();
  DemoMode _mode = DemoMode.script;

  static const _photo =
      'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=800&q=70';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScript());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setMode(DemoMode mode) {
    _controller.stop();
    _controller.clear();
    setState(() => _mode = mode);
    if (mode != DemoMode.swarm) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startScript());
    }
  }

  void _startScript() {
    if (!mounted) return;
    _controller.clear();
    const colors = [Color(0xFFE91E63), Color(0xFF2196F3), Color(0xFFFF9800)];
    const names = ['planner·1', 'builder·2', 'tester·3'];
    const tasks = [
      'give cursors visible targets',
      'build the hero card',
      'verify the call to action',
    ];
    for (var i = 0; i < 3; i++) {
      _controller.add(AgentCursor(
        id: 'agent-$i',
        name: names[i],
        task: tasks[i],
        color: colors[i],
      ));
    }
    CursorTarget on(GlobalKey key) => CursorTarget.widget(key);
    _controller.play(AgentScript(loop: true, [
      for (var i = 0; i < 3; i++)
        AgentStep.status('agent-$i', AgentStatus.working),
      AgentStep.parallel([
        AgentStep.move('agent-0', on(_titleKey)),
        AgentStep.move('agent-1', on(_imageKey)),
        AgentStep.move('agent-2', on(_buttonKey)),
      ]),
      AgentStep.click('agent-0'),
      AgentStep.wait(const Duration(milliseconds: 700)),
      AgentStep.status('agent-2', AgentStatus.retried),
      AgentStep.click('agent-2'),
      AgentStep.wait(const Duration(milliseconds: 700)),
      AgentStep.status('agent-0', AgentStatus.done),
      AgentStep.status('agent-2', AgentStatus.working),
      AgentStep.parallel([
        AgentStep.move('agent-0', on(_fieldKey)),
        AgentStep.move('agent-2', CursorTarget.widget(
          _imageKey,
          alignment: const Alignment(0.3, 0.6),
        )),
      ]),
      AgentStep.click('agent-0'),
      AgentStep.click('agent-1'),
      AgentStep.wait(const Duration(milliseconds: 800)),
      for (var i = 0; i < 3; i++) AgentStep.status('agent-$i', AgentStatus.done),
      AgentStep.wait(const Duration(milliseconds: 900)),
    ]));
  }

  Widget _bubble(BuildContext context, AgentCursor agent) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hello from ${agent.name}')),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: agent.color,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(2),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.smart_toy, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                agent.name,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _canvas() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Design canvas',
          key: _titleKey,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        ClipRRect(
          key: _imageKey,
          borderRadius: BorderRadius.circular(16),
          child: Image.network(
            _photo,
            height: 180,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const SizedBox(height: 180, child: Placeholder()),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: _fieldKey,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Prompt',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: _buttonKey,
          onPressed: () {},
          child: const Text('Generate'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canvas = _canvas();
    final overlay = switch (_mode) {
      DemoMode.script => AgentCursorOverlay(
          controller: _controller,
          child: canvas,
        ),
      DemoMode.bubble => AgentCursorOverlay(
          controller: _controller,
          cursorBuilder: _bubble,
          cursorAnchor: Alignment.topLeft,
          labelMode: AgentLabelMode.none,
          child: canvas,
        ),
      DemoMode.swarm => AgentCursorOverlay.swarm(
          count: 14,
          seed: 7,
          child: canvas,
        ),
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agent cursors'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SegmentedButton<DemoMode>(
              segments: const [
                ButtonSegment(value: DemoMode.script, label: Text('Script')),
                ButtonSegment(value: DemoMode.swarm, label: Text('Swarm')),
                ButtonSegment(value: DemoMode.bubble, label: Text('Bubble')),
              ],
              selected: {_mode},
              onSelectionChanged: (value) => _setMode(value.first),
            ),
          ),
        ),
      ),
      body: overlay,
    );
  }
}
