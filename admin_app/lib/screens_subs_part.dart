part of 'main.dart';

class SubsPage extends StatefulWidget {
  const SubsPage({required this.token, this.initialQuery, super.key});
  final String token;
  final String? initialQuery;
  @override
  State<SubsPage> createState() => _SubsPageState();
}

class _SubsPageState extends State<SubsPage> {
  final _search = TextEditingController();
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _rows = [];
  int _offset = 0;
  int _total = 0;
  bool _busy = false;
  static const _limit = 50;

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery ?? '';
    _load();
  }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final q = _search.text.trim();
      final params = <String, String>{'limit': '$_limit', 'offset': '$_offset'};
      if (q.isNotEmpty) params['q_'] = q;
      final data = await AdminApi(widget.token).getData('/api/admin/mobile/subscriptions?${Uri(queryParameters: params).query}');
      final list = data is Map && data['items'] is List ? data['items'] as List : (data is List ? data : const []);
      if (mounted) {
        setState(() {
          _rows = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          _total = data is Map && data['total'] is num ? (data['total'] as num).toInt() : _offset + _rows.length;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _post(String id, String action, Map<String, dynamic> body) async {
    setState(() => _busy = true);
    try {
      await AdminApi(widget.token).postData('/api/admin/mobile/subscriptions/$id/$action', body);
      if (mounted) showSnack(context, 'Готово: $action');
      await _load();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    if (id == null) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: _panel,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Подписка #$id', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            Text('${row['status'] ?? ''} · ${row['email'] ?? row['remnawave_username'] ?? ''}', style: const TextStyle(color: _muted)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : () async {
                Navigator.pop(ctx);
                final days = await showDialog<int>(
                  context: context,
                  builder: (d) {
                    final c = TextEditingController(text: '30');
                    return AlertDialog(
                      backgroundColor: _panel,
                      title: const Text('Продлить (дни)'),
                      content: TextField(controller: c, keyboardType: TextInputType.number),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
                        FilledButton(onPressed: () => Navigator.pop(d, int.tryParse(c.text.trim())), child: const Text('OK')),
                      ],
                    );
                  },
                );
                if (days != null && days > 0 && days <= 3650) await _post(id, 'extend', {'days': days});
              },
              child: const Text('Продлить'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _busy ? null : () async {
                Navigator.pop(ctx);
                if (await confirmDialog(context, title: 'Сбросить трафик?')) await _post(id, 'reset-traffic', {});
              },
              child: const Text('Сбросить трафик'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _busy ? null : () async {
                Navigator.pop(ctx);
                if (await confirmDialog(context, title: 'Отозвать подписку?', body: 'Действие необратимо на стороне Remnawave.')) {
                  await _post(id, 'revoke', {});
                }
              },
              child: const Text('Отозвать', style: TextStyle(color: _danger)),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async { _offset = 0; await _load(); },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text('Подписки', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            decoration: InputDecoration(hintText: 'Поиск', suffixIcon: IconButton(onPressed: () { _offset = 0; _load(); }, icon: const Icon(Icons.search))),
            onSubmitted: (_) { _offset = 0; _load(); },
          ),
          if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBanner(message: _error!, onRetry: _load)),
          if (!_loading && _error == null && _rows.isEmpty)
            const EmptyStateView(icon: Icons.vpn_key_outlined, title: 'Подписки не найдены'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassCard(
              onTap: () => _open(r),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const Icon(Icons.vpn_key, color: _accent),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r['email']?.toString() ?? r['remnawave_username']?.toString() ?? '#${r['id']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${r['status'] ?? ''}', style: const TextStyle(color: _muted, fontSize: 12)),
                ])),
                const Icon(Icons.chevron_right_rounded, color: _muted),
              ]),
            ),
          )),
          if (_rows.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Показано ${_rows.length} из $_total', style: const TextStyle(color: _muted, fontSize: 12)),
            Row(children: [
              TextButton(onPressed: _offset <= 0 || _loading ? null : () { setState(() => _offset = (_offset - _limit).clamp(0, 1 << 30)); _load(); }, child: const Text('Назад')),
              TextButton(onPressed: _loading || (_offset + _rows.length) >= _total ? null : () { setState(() => _offset += _limit); _load(); }, child: const Text('Далее')),
            ]),
          ],
        ],
      ),
    );
  }
}
