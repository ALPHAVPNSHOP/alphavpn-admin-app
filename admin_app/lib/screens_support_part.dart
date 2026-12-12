part of 'main.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({required this.token, super.key});
  final String token;
  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _tickets = [];
  String _filter = 'all';

  String get _path => '/api/admin/mobile/support/tickets?limit=50${_filter == 'all' ? '' : '&status=$_filter'}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await AdminApi(widget.token).get(_path);
      final raw = data['items'];
      if (mounted) {
        setState(() => _tickets = raw is List ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : []);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Map<String, dynamic> t) async {
    final id = t['id']?.toString();
    if (id == null) return;
    final path = '/api/admin/mobile/support/tickets/${Uri.encodeComponent(id)}';
    try {
      final data = await AdminApi(widget.token).get(path);
      final messages = data['messages'] is List ? data['messages'] as List : const [];
      if (!mounted) return;
      final reply = TextEditingController();
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: _panel,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t['subject']?.toString() ?? 'Обращение', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              ...messages.whereType<Map>().map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('${m['author']}: ${m['body']}', style: const TextStyle(color: _muted, fontSize: 13)),
              )),
              TextField(controller: reply, maxLines: 3, decoration: const InputDecoration(hintText: 'Ответ администратора')),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  final msg = reply.text.trim();
                  if (msg.isEmpty) return;
                  try {
                    await AdminApi(widget.token).postData('$path/reply', {'message': msg});
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _load();
                  } catch (e) {
                    if (mounted) showSnack(context, '$e', error: true);
                  }
                },
                child: const Text('Ответить'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  if (!await confirmDialog(context, title: 'Закрыть обращение?')) return;
                  try {
                    await AdminApi(widget.token).postData('$path/close', {});
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _load();
                  } catch (e) {
                    if (mounted) showSnack(context, '$e', error: true);
                  }
                },
                child: const Text('Закрыть тикет'),
              ),
            ]),
          ),
        ),
      );
      reply.dispose();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text('Поддержка', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('Все')),
              ButtonSegment(value: 'open', label: Text('Открытые')),
              ButtonSegment(value: 'answered', label: Text('Ответ')),
              ButtonSegment(value: 'closed', label: Text('Закрытые')),
            ],
            selected: {_filter},
            onSelectionChanged: (v) { setState(() => _filter = v.first); _load(); },
          ),
          if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBanner(message: _error!, onRetry: _load)),
          if (!_loading && _error == null && _tickets.isEmpty)
            EmptyStateView(icon: Icons.support_agent_outlined, title: 'Обращений нет', onAction: _load, actionLabel: 'Обновить'),
          ..._tickets.map((t) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassCard(
              onTap: () => _open(t),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const Icon(Icons.support_agent, color: _accent),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t['subject']?.toString() ?? 'Обращение', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${t['email'] ?? ''} · ${t['status'] ?? ''}', style: const TextStyle(color: _muted, fontSize: 12)),
                ])),
                const Icon(Icons.chevron_right_rounded, color: _muted),
              ]),
            ),
          )),
        ],
      ),
    );
  }
}
