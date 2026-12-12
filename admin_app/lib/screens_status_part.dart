part of 'main.dart';

class StatusPage extends StatefulWidget {
  const StatusPage({required this.section, required this.token, super.key});
  final AdminSection section;
  final String token;
  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  String get _endpoint {
    switch (widget.section.keyName) {
      case 'servers': return '/api/admin/mobile/servers';
      case 'notifications': return '/api/admin/mobile/notifications';
      default: return '/api/admin/mobile/settings';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final r = await AdminApi(widget.token).get(_endpoint);
      if (mounted) setState(() => _data = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSetting(Map<String, dynamic> item) async {
    final key = item['key']?.toString();
    if (key == null) return;
    final c = TextEditingController(text: '${item['value'] ?? ''}');
    final value = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: _panel,
        title: Text('Изменить $key'),
        content: TextField(controller: c, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(d, int.tryParse(c.text.trim())), child: const Text('Сохранить')),
        ],
      ),
    );
    if (!mounted) return;
    if (value == null) return;
    final min = (item['min'] as num?)?.toInt();
    final max = (item['max'] as num?)?.toInt();
    if (min != null && max != null && (value < min || value > max)) {
      showSnack(context, 'Диапазон $min–$max', error: true);
      return;
    }
    try {
      final r = await AdminApi(widget.token).patchData('/api/admin/mobile/settings', {key: value});
      if (!mounted) return;
      if (r is Map) {
        setState(() => _data = Map<String, dynamic>.from(r));
        showSnack(context, 'Сохранено');
      }
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _accent));
    if (_error != null) return Padding(padding: const EdgeInsets.all(16), child: ErrorBanner(message: _error!, onRetry: _load));
    final data = _data ?? {};
    final entries = data.entries.where((e) => e.key != 'editable').toList();
    final editable = data['editable'] is List
        ? (data['editable'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(widget.section.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          ...entries.map((e) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.key, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${e.value}', style: const TextStyle(color: _muted, fontSize: 13)),
              ]),
            ),
          )),
          if (widget.section.keyName == 'settings' && editable.isNotEmpty) ...[
            const SectionHeader('Редактируемые параметры'),
            ...editable.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${item['key']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('Сейчас: ${item['value']} · ${item['min']}–${item['max']}', style: const TextStyle(color: _muted, fontSize: 12)),
                  ])),
                  IconButton(onPressed: () => _saveSetting(item), icon: const Icon(Icons.edit, color: _accent)),
                ]),
              ),
            )),
          ],
        ],
      ),
    );
  }
}
