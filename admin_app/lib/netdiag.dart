part of 'main.dart';

/// Step-by-step network check. Operator filtering and broken "Private DNS"
/// settings look identical from the UI, so each layer is tested separately.
class NetDiagPage extends StatefulWidget {
  const NetDiagPage({super.key});
  @override
  State<NetDiagPage> createState() => _NetDiagPageState();
}

class _NetDiagPageState extends State<NetDiagPage> {
  bool _busy = true;
  final List<Map<String, dynamic>> _steps = [];

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _mark(String title, {bool? ok, String detail = ''}) {
    if (!mounted) return;
    setState(() => _steps.add({'title': title, 'ok': ok, 'detail': detail}));
  }

  Future<String?> _doh(String endpoint, String host) async {
    try {
      final r = await http
          .get(Uri.parse('$endpoint?name=$host&type=A'), headers: {'Accept': 'application/dns-json'})
          .timeout(const Duration(seconds: 6));
      final data = jsonDecode(r.body);
      final answers = data is Map ? (data['Answer'] as List? ?? []) : const [];
      for (final a in answers) {
        if (a is Map && a['type'] == 1) return '${a['data']}';
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _run() async {
    setState(() {
      _steps.clear();
      _busy = true;
    });
    const host = 'alphavpnshop.ru';

    try {
      final found = await InternetAddress.lookup(host).timeout(const Duration(seconds: 6));
      _mark('DNS телефона', ok: found.isNotEmpty, detail: found.isEmpty ? 'пусто' : found.map((a) => a.address).join(', '));
    } catch (e) {
      _mark('DNS телефона', ok: false, detail: '$e');
    }

    for (final entry in {
      'DoH Яндекс': 'https://common.dot.dns.yandex.net/dns-query',
      'DoH Cloudflare': 'https://1.1.1.1/dns-query',
      'DoH Google': 'https://8.8.8.8/resolve',
    }.entries) {
      final ip = await _doh(entry.value, host);
      _mark(entry.key, ok: ip != null, detail: ip ?? 'нет ответа');
    }

    final ip = await _Doh.resolve(host);
    if (ip == null) {
      _mark('Соединение', ok: false, detail: 'адрес неизвестен, подключаться некуда');
    } else {
      try {
        final sock = await Socket.connect(ip, 443, timeout: const Duration(seconds: 6));
        sock.destroy();
        _mark('TCP 443 до $ip', ok: true);
      } catch (e) {
        _mark('TCP 443 до $ip', ok: false, detail: '$e');
      }
      try {
        final r = await Api.fetch(Uri.parse('https://$host/api/health'));
        _mark('HTTPS /api/health', ok: r.statusCode == 200, detail: 'HTTP ${r.statusCode}');
      } catch (e) {
        _mark('HTTPS /api/health', ok: false, detail: '$e');
      }
    }

    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kSurface,
        title: const Text('Диагностика сети'),
        actions: [
          IconButton(onPressed: _busy ? null : _run, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (_busy) const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator()),
          for (final s in _steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NeonCard(
                accent: s['ok'] == true ? kNeon : kHot,
                pad: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(s['ok'] == true ? Icons.check_circle_outline : Icons.error_outline,
                      color: s['ok'] == true ? kNeon : kHot, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${s['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      if ((s['detail'] ?? '').toString().isNotEmpty)
                        Text('${s['detail']}',
                            style: const TextStyle(color: kFog, fontSize: 11, height: 1.3)),
                    ]),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            _busy
                ? 'Проверяю…'
                : 'Если «DNS телефона» отвечает, а HTTPS падает — блокируется соединение. '
                    'Если не отвечает ничего — проблема в интернете или в «Частном DNS».',
            style: const TextStyle(color: kFog, fontSize: 12, height: 1.35),
          ),
        ],
      ),
    );
  }
}
