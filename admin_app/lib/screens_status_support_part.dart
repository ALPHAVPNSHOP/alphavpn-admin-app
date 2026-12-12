part of 'main.dart';

class _StatusPage extends StatefulWidget {
  const _StatusPage({required this.section, required this.token, super.key});
  final AdminSection section;
  final String token;
  @override
  State<_StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<_StatusPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  String get _endpoint {
    switch (widget.section.keyName) {
      case 'servers':
        return '/api/admin/mobile/servers';
      case 'notifications':
        return '/api/admin/mobile/notifications';
      default:
        return '/api/admin/mobile/settings';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AdminApi(widget.token).get(_endpoint);
      if (mounted) setState(() => _data = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSetting(Map<String, dynamic> item) async {
    final key = item['key']?.toString();
    if (key == null) return;
    final controller = TextEditingController(text: '${item['value'] ?? ''}');
    final value = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Изменить $key'),
        content: TextField(controller: controller, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
          FilledButton(
            onPressed: () => Navigator.pop(d, int.tryParse(controller.text.trim())),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (value == null) return;
    final min = (item['min'] as num?)?.toInt();
    final max = (item['max'] as num?)?.toInt();
    if (min != null && max != null && (value < min || value > max)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Диапазон $min–$max')),
      );
      return;
    }
    try {
      final result = await AdminApi(widget.token).patchData('/api/admin/mobile/settings', {key: value});
      if (!mounted) return;
      if (result is Map) {
        setState(() => _data = Map<String, dynamic>.from(result));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сохранено')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: ErrorBanner(message: _error!, onRetry: _load),
      );
    }
    final data = _data ?? {};
    final entries = data.entries.where((e) => e.key != 'editable').toList();
    final editable = data['editable'] is List
        ? (data['editable'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.section.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          ...entries.map((e) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(title: Text(e.key), subtitle: Text('${e.value}')),
              )),
          if (widget.section.keyName == 'settings' && editable.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Редактируемые параметры', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ...editable.map((item) {
              final key = item['key']?.toString() ?? 'param';
              final min = item['min'];
              final max = item['max'];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(key),
                  subtitle: Text('Сейчас: ${item['value']} · диапазон $min–$max'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _saveSetting(item),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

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

  String get _listPath =>
      '/api/admin/mobile/support/tickets?limit=50${_filter == 'all' ? '' : '&status=$_filter'}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AdminApi(widget.token).get(_listPath);
      final raw = result['items'];
      if (mounted) {
        setState(() => _tickets = raw is List
            ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
            : []);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openTicket(Map<String, dynamic> ticket) async {
    final id = ticket['id']?.toString();
    if (id == null || id.isEmpty) return;
    final path = '/api/admin/mobile/support/tickets/${Uri.encodeComponent(id)}';
    try {
      final data = await AdminApi(widget.token).get(path);
      final messages = data['messages'] is List ? data['messages'] as List : const [];
      if (!mounted) return;
      final replyCtrl = TextEditingController();
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _panel,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ticket['subject']?.toString() ?? 'Обращение',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ...messages.whereType<Map>().map((m) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${m['author']}: ${m['body']}', style: const TextStyle(color: _muted)),
                    )),
                TextField(
                  controller: replyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'Ответ администратора'),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () async {
                    final msg = replyCtrl.text.trim();
                    if (msg.isEmpty) return;
                    try {
                      await AdminApi(widget.token).postData('$path/reply', {'message': msg});
                      if (ctx.mounted) Navigator.pop(ctx);
                      await _load();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                  child: const Text('Ответить'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: const Text('Закрыть обращение?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Отмена')),
                          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Закрыть')),
                        ],
                      ),
                    );
                    if (ok != true) return;
                    try {
                      await AdminApi(widget.token).postData('$path/close', {});
                      if (ctx.mounted) Navigator.pop(ctx);
                      await _load();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                  child: const Text('Закрыть тикет'),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Поддержка', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('Все')),
              ButtonSegment(value: 'open', label: Text('Открытые')),
              ButtonSegment(value: 'answered', label: Text('Ответили')),
              ButtonSegment(value: 'closed', label: Text('Закрытые')),
            ],
            selected: {_filter},
            onSelectionChanged: (v) {
              setState(() => _filter = v.first);
              _load();
            },
          ),
          if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBanner(message: _error!, onRetry: _load)),
          if (!_loading && _error == null && _tickets.isEmpty)
            EmptyStateView(
              icon: Icons.support_agent_outlined,
              title: 'Обращений нет',
              actionLabel: 'Обновить',
              onAction: _load,
            ),
          ..._tickets.map((t) => Card(
                margin: const EdgeInsets.only(top: 8),
                child: ListTile(
                  onTap: () => _openTicket(t),
                  leading: const Icon(Icons.support_agent, color: _accent),
                  title: Text(t['subject']?.toString() ?? 'Обращение'),
                  subtitle: Text('${t['email'] ?? ''} · ${t['status'] ?? ''}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              )),
        ],
      ),
    );
  }
}
