part of 'main.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({required this.token, this.initialQuery, super.key});
  final String token;
  final String? initialQuery;
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final _search = TextEditingController();
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _rows = [];
  int _offset = 0;
  int _total = 0;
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
      final data = await AdminApi(widget.token).getData('/api/admin/mobile/orders?${Uri(queryParameters: params).query}');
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

  void _open(Map<String, dynamic> row) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _panel,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Заказ #${row['id'] ?? '—'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            ...row.entries.take(14).map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('${e.key}: ${e.value}', style: const TextStyle(color: _muted, fontSize: 13)),
            )),
            const SizedBox(height: 8),
            const Text('Платежи только для чтения', style: TextStyle(color: _warning, fontSize: 12)),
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
          const Text('Платежи', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            decoration: InputDecoration(hintText: 'Поиск заказа', suffixIcon: IconButton(onPressed: () { _offset = 0; _load(); }, icon: const Icon(Icons.search))),
            onSubmitted: (_) { _offset = 0; _load(); },
          ),
          if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBanner(message: _error!, onRetry: _load)),
          if (!_loading && _error == null && _rows.isEmpty)
            const EmptyStateView(icon: Icons.payments_outlined, title: 'Заказов нет'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassCard(
              onTap: () => _open(r),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Заказ #${r['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${r['email'] ?? ''} · ${r['status'] ?? ''}', style: const TextStyle(color: _muted, fontSize: 12)),
                ])),
                Text('${r['amount'] ?? r['sum'] ?? ''}', style: const TextStyle(color: _accent, fontWeight: FontWeight.w700)),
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

class AuditPage extends StatefulWidget {
  const AuditPage({required this.token, super.key});
  final String token;
  @override
  State<AuditPage> createState() => _AuditPageState();
}

class _AuditPageState extends State<AuditPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await AdminApi(widget.token).getData('/api/admin/mobile/audit?limit=50');
      final list = data is Map && data['items'] is List ? data['items'] as List : (data is List ? data : const []);
      if (mounted) setState(() => _rows = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList());
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text('Журнал действий', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) ErrorBanner(message: _error!, onRetry: _load),
          if (!_loading && _error == null && _rows.isEmpty)
            const EmptyStateView(icon: Icons.receipt_long_outlined, title: 'Журнал пуст'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r['action']?.toString() ?? r['event']?.toString() ?? 'Событие', style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${r['actor'] ?? r['admin'] ?? ''} · ${r['created_at'] ?? r['time'] ?? ''}', style: const TextStyle(color: _muted, fontSize: 12)),
              ]),
            ),
          )),
        ],
      ),
    );
  }
}
