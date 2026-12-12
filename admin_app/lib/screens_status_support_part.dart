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
      final result = await AdminApi(widget.token).get(_endpoint);
      if (mounted) setState(() => _data = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Padding(padding: const EdgeInsets.all(20), child: ErrorBanner(message: _error!, onRetry: _load));
    final entries = (_data ?? {}).entries.where((e) => e.key != 'editable').toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.section.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          ...entries.map((e) => Card(
            child: ListTile(title: Text(e.key), subtitle: Text('${e.value}')),
          )),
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

  String get _listPath => '/api/admin/mobile/support/tickets?limit=50${_filter == 'all' ? '' : '&status=$_filter'}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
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

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Поддержка', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) ErrorBanner(message: _error!, onRetry: _load),
          if (!_loading && _error == null && _tickets.isEmpty)
            EmptyStateView(icon: Icons.support_agent_outlined, title: 'Обращений нет', onAction: _load, actionLabel: 'Обновить'),
          ..._tickets.map((t) => Card(
            child: ListTile(
              title: Text(t['subject']?.toString() ?? 'Обращение'),
              subtitle: Text('${t['email'] ?? ''} · ${t['status'] ?? ''}'),
            ),
          )),
        ],
      ),
    );
  }
}
