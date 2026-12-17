part of 'main.dart';

/// Natural-language operations: the server turns a command into a plan, the
/// admin reviews the diff and confirms execution.
class AgentPage extends StatefulWidget {
  const AgentPage({required this.token, super.key});
  final String token;
  @override
  State<AgentPage> createState() => _AgentPageState();
}

class _AgentPageState extends State<AgentPage> {
  final _c = TextEditingController();
  bool _busy = false;
  String? _err;
  List<String> _commands = [];
  List<Map<String, dynamic>> _steps = [];
  List<Map<String, dynamic>> _reads = [];
  String? _planId;
  String? _report;

  @override
  void initState() {
    super.initState();
    _loadHelp();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Api get _api => Api(widget.token);

  Future<void> _loadHelp() async {
    try {
      final data = await _api.get('/api/admin/mobile/v3/agent/whoami');
      if (data is Map && data['commands'] is List && mounted) {
        setState(() => _commands = (data['commands'] as List).map((e) => '$e').toList());
      }
    } catch (_) {
      // Older servers have no agent endpoint; the screen simply stays empty.
    }
  }

  Future<void> _plan() async {
    final command = _c.text.trim();
    if (command.isEmpty) return;
    setState(() { _busy = true; _err = null; _steps = []; _reads = []; _planId = null; _report = null; });
    try {
      final data = await _api.post('/api/admin/mobile/v3/agent/plan', {'command': command});
      if (!mounted) return;
      final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      if (map['type'] == 'plan') {
        setState(() {
          _planId = map['plan_id']?.toString();
          _steps = (map['steps'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          _reads = (map['reads'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        });
      } else {
        setState(() {
          _reads = (map['results'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          _report = _reads.isEmpty ? 'Команда выполнена, изменений не требуется' : null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exec() async {
    final id = _planId;
    if (id == null) return;
    if (!await ask(context, 'Выполнить план?', body: 'Действия применятся сразу, отменить их нельзя.')) return;
    setState(() => _busy = true);
    try {
      final data = await _api.post('/api/admin/mobile/v3/agent/exec', {'plan_id': id});
      if (!mounted) return;
      final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      final results = (map['results'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      final failed = results.where((r) => r['ok'] == false).toList();
      setState(() {
        _steps = [];
        _planId = null;
        _report = failed.isEmpty
            ? 'Готово: ${results.length} действий выполнено'
            : 'Ошибка на шаге «${failed.first['op']}»: ${failed.first['error'] ?? 'без деталей'}';
      });
      toast(context, failed.isEmpty ? 'План выполнен' : 'План прерван', err: failed.isNotEmpty);
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _row(String label, dynamic value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 96, child: Text(label, style: const TextStyle(color: kFog, fontSize: 11))),
          Expanded(
            child: Text(
              value == null || '$value'.isEmpty ? '—' : '$value',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const Pill('АГЕНТ ОПЕРАЦИЙ'),
        const SizedBox(height: 8),
        const Text('Опиши задачу словами. Сервер покажет план и изменения до применения.',
            style: TextStyle(color: kFog, fontSize: 12)),
        const SizedBox(height: 10),
        TextField(
          controller: _c,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'например: продлить подписку 1042 на 7 дней',
            suffixIcon: Icon(Icons.auto_awesome),
          ),
          onSubmitted: (_) => _plan(),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _busy ? null : _plan,
          child: Text(_busy ? 'Думаю…' : 'Составить план'),
        ),
        if (_commands.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Что умеет', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _commands
                .take(12)
                .map((c) => ActionChip(
                      label: Text(c, style: const TextStyle(fontSize: 11)),
                      onPressed: () => setState(() => _c.text = c),
                    ))
                .toList(),
          ),
        ],
        if (_err != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrBox(_err!, onRetry: _plan)),
        if (_report != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: NeonCard(child: Text(_report!, style: const TextStyle(fontSize: 13))),
          ),
        if (_reads.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: NeonCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Данные', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final r in _reads)
                  _row('${r['op'] ?? ''}', jsonEncode(r['data'])),
              ]),
            ),
          ),
        if (_steps.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: NeonCard(
              accent: kWarn,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('План изменений', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final s in _steps) ...[
                  _row('операция', s['op']),
                  _row('объект', s['target']),
                  _row('риск', s['risk']),
                  _row('было', s['before'] is Map ? jsonEncode(s['before']) : s['before']),
                  _row('станет', s['after'] is Map ? jsonEncode(s['after']) : s['after']),
                  const Divider(color: kElev, height: 14),
                ],
                const SizedBox(height: 4),
                FilledButton(
                  onPressed: _busy ? null : _exec,
                  child: const Text('Выполнить'),
                ),
              ]),
            ),
          ),
        ],
      ],
    );
  }
}
