part of 'main.dart';

/// Guest trials with their live Remnawave state.
class TrialsPage extends StatefulWidget {
  const TrialsPage({required this.token, super.key});
  final String token;
  @override
  State<TrialsPage> createState() => _TrialsPageState();
}

class _TrialsPageState extends State<TrialsPage> {
  bool _load = false;
  String? _err;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v3/trials');
      if (mounted) setState(() => _rows = asMaps(data));
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  String _gb(dynamic bytes) {
    final n = bytes is num ? bytes.toDouble() : double.tryParse('$bytes') ?? 0;
    if (n <= 0) return '0 ГБ';
    return '${(n / (1024 * 1024 * 1024)).toStringAsFixed(2)} ГБ';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const Pill('ПРОБНЫЕ ДОСТУПЫ'),
          const SizedBox(height: 10),
          if (_load) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Пробных доступов нет'),
          ..._rows.map((t) {
            final live = t['live'] is Map ? Map<String, dynamic>.from(t['live'] as Map) : null;
            final error = t['error']?.toString();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: NeonCard(
                accent: error != null ? kHot : null,
                pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text('${t['remnawave_username'] ?? t['install_hash'] ?? '—'}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Pill(ruStatus(live?['status'] ?? t['status'])),
                  ]),
                  const SizedBox(height: 6),
                  Text('создан: ${t['created_at'] ?? '—'} · до: ${live?['expireAt'] ?? t['expires_at'] ?? '—'}',
                      style: const TextStyle(color: kFog, fontSize: 11)),
                  if (live != null)
                    Text('трафик: ${_gb(live['usedTrafficBytes'])} из ${_gb(live['trafficLimitBytes'])} · устройств: ${live['hwidDeviceLimit'] ?? '—'}',
                        style: const TextStyle(color: kFog, fontSize: 11)),
                  if (error != null)
                    Text(error, style: const TextStyle(color: kHot, fontSize: 11)),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }
}
