part of 'main.dart';

class _ModulePage extends StatefulWidget {
  const _ModulePage({required this.section, required this.token, this.initialQuery, super.key});
  final AdminSection section;
  final String token;
  final String? initialQuery;
  @override
  State<_ModulePage> createState() => _ModulePageState();
}

class _ModulePageState extends State<_ModulePage> {
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _records = [];
  final _search = TextEditingController();
  int _offset = 0;
  int _total = 0;
  static const int _pageSize = 50;

  static const _readSections = {'users', 'subscriptions', 'payments', 'audit'};
  bool get _hasReadApi => _readSections.contains(widget.section.keyName);

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery ?? '';
    if (_hasReadApi) _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _endpoint() {
    final query = _search.text.trim();
    final params = <String, String>{'limit': '$_pageSize', 'offset': '$_offset'};
    switch (widget.section.keyName) {
      case 'users':
        if (query.isNotEmpty) params['q_'] = query;
        params['status'] = 'all';
        return '/api/admin/mobile/users?${Uri(queryParameters: params).query}';
      case 'payments':
        if (query.isNotEmpty) params['q_'] = query;
        return '/api/admin/mobile/orders?${Uri(queryParameters: params).query}';
      case 'subscriptions':
        if (query.isNotEmpty) params['q_'] = query;
        return '/api/admin/mobile/subscriptions?${Uri(queryParameters: params).query}';
      case 'audit':
        return '/api/admin/mobile/audit?limit=50';
      default:
        return '';
    }
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await AdminApi(widget.token).getData(_endpoint());
      final List<dynamic> rows;
      if (result is List) {
        rows = result;
      } else if (result is Map && result['items'] is List) {
        rows = result['items'] as List;
      } else {
        rows = const [];
      }
      if (mounted) {
        setState(() {
          _records = rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
          _total = result is Map && result['total'] is num ? (result['total'] as num).toInt() : (_offset + _records.length);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _hasReadApi ? _load : () async {},
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.section.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          if (_hasReadApi)
            TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Поиск',
                suffixIcon: IconButton(onPressed: () { _offset = 0; _load(); }, icon: const Icon(Icons.search)),
              ),
              onSubmitted: (_) { _offset = 0; _load(); },
            ),
          if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBanner(message: _error!, onRetry: _load)),
          if (!_loading && _error == null && _records.isEmpty && _hasReadApi)
            EmptyStateView(icon: Icons.inbox_outlined, title: 'Записей пока нет', onAction: _load, actionLabel: 'Обновить'),
          ..._records.map((row) => Card(
            child: ListTile(
              title: Text(row['email']?.toString() ?? row['username']?.toString() ?? row['id']?.toString() ?? 'Запись'),
              subtitle: Text(row['status']?.toString() ?? ''),
            ),
          )),
          if (_hasReadApi && _total > _records.length)
            Text('Показано ${_records.length} из $_total', style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      ),
    );
  }
}
