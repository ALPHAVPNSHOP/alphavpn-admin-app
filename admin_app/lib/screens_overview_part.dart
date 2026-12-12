part of 'main.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({required this.token, required this.onNavigate, super.key});
  final String token;
  final ValueChanged<int> onNavigate;
  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await AdminApi(widget.token).get('/api/admin/mobile/overview');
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
    if (_error != null) return ErrorBanner(message: _error!, onRetry: _load);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Операционный центр', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(_data == null ? 'Нет данных' : 'Данные overview загружены (${_data!.keys.length} ключей).',
            style: const TextStyle(color: _muted)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Обновить')),
        ],
      ),
    );
  }
}
