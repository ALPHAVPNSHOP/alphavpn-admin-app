part of 'main.dart';

/// Счётчик непрочитанных событий для бейджа.
///
/// Опрос идёт, пока жива оболочка: бейдж должен быть виден и на других
/// вкладках, а не только на экране уведомлений.
class AlertsWatcher extends ChangeNotifier {
  AlertsWatcher(this.token);

  final String token;
  Timer? _timer;
  int unread = 0;
  int? _prev;

  /// Вызывается, когда число непрочитанных выросло: оболочка показывает
  /// всплывающее уведомление.
  void Function(int unread)? onGrow;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => refresh());
    refresh();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> refresh() async {
    try {
      final r = await Api(token).get('/api/admin/mobile/alerts/count');
      final n = r is Map && r['unread'] is num ? (r['unread'] as num).toInt() : 0;
      if (_prev != null && n > _prev!) onGrow?.call(n);
      _prev = n;
      if (n != unread) {
        unread = n;
        notifyListeners();
      }
    } catch (_) {
      // Без сети бейдж просто не обновляется: мешать работе он не должен.
    }
  }

  void set(int n) {
    _prev = n;
    if (n != unread) {
      unread = n;
      notifyListeners();
    }
  }
}

String alertsAgo(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final t = DateTime.tryParse(iso);
  if (t == null) return iso;
  final diff = DateTime.now().toUtc().difference(t.toUtc());
  if (diff.inMinutes < 1) return 'только что';
  if (diff.inMinutes < 60) return '${diff.inMinutes} мин назад';
  if (diff.inHours < 24) return '${diff.inHours} ч назад';
  if (diff.inDays < 7) return '${diff.inDays} дн назад';
  final local = t.toLocal();
  return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

class AlertsPage extends StatefulWidget {
  const AlertsPage({required this.token, this.watcher, super.key});
  final String token;
  final AlertsWatcher? watcher;
  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  bool _load = true;
  bool _onlyNew = false;
  String? _err;
  List<Map<String, dynamic>> _items = [];
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _fetch();
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && !_load) _fetch(silent: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _fetch({bool silent = false}) async {
    if (!silent) setState(() { _load = true; _err = null; });
    try {
      final r = await Api(widget.token).get('/api/admin/mobile/alerts?limit=80');
      if (!mounted) return;
      final items = asMaps(r);
      final unread = r is Map && r['unread'] is num ? (r['unread'] as num).toInt() : 0;
      widget.watcher?.set(unread);
      setState(() { _items = items; _load = false; _err = null; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _load = false; _err = '$e'; });
    }
  }

  Future<void> _read(Map<String, dynamic> item) async {
    if (item['read_at'] != null) return;
    try {
      await Api(widget.token).post('/api/admin/mobile/alerts/read', {
        'ids': [item['id']],
      });
      if (!mounted) return;
      setState(() => item['read_at'] = DateTime.now().toUtc().toIso8601String());
      final left = _items.where((e) => e['read_at'] == null).length;
      widget.watcher?.set(left);
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _readAll() async {
    try {
      await Api(widget.token).post('/api/admin/mobile/alerts/read', {'all': true});
      if (!mounted) return;
      final stamp = DateTime.now().toUtc().toIso8601String();
      setState(() {
        for (final item in _items) {
          item['read_at'] ??= stamp;
        }
      });
      widget.watcher?.set(0);
      toast(context, 'Все события отмечены прочитанными');
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Color _accent(String severity) => switch (severity) {
        'critical' => kHot,
        'warning' => kWarn,
        _ => kNeon,
      };

  IconData _icon(String kind) => switch (kind) {
        'node' => Icons.dns_outlined,
        'probe' => Icons.network_check,
        'ticket' => Icons.support_agent_outlined,
        'payment' => Icons.payments_outlined,
        _ => Icons.notifications_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final shown = _onlyNew ? _items.where((e) => e['read_at'] == null).toList() : _items;
    final unread = _items.where((e) => e['read_at'] == null).length;

    return RefreshIndicator(
      onRefresh: () => _fetch(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(children: [
            Expanded(
              child: Text(
                unread == 0 ? 'Новых событий нет' : 'Непрочитанных: $unread',
                style: const TextStyle(fontSize: 13, color: kFog, fontWeight: FontWeight.w700),
              ),
            ),
            if (unread > 0)
              TextButton(onPressed: _readAll, child: const Text('Прочитать все')),
            IconButton(
              tooltip: 'Обновить',
              onPressed: () => _fetch(silent: true),
              icon: const Icon(Icons.refresh),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(spacing: 8, children: [
              ChoiceChip(
                label: const Text('Все'),
                selected: !_onlyNew,
                onSelected: (_) => setState(() => _onlyNew = false),
              ),
              ChoiceChip(
                label: const Text('Только новые'),
                selected: _onlyNew,
                onSelected: (_) => setState(() => _onlyNew = true),
              ),
            ]),
          ),
          if (_load) const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          ) else if (_err != null)
            ErrBox(_err!, onRetry: _fetch)
          else if (shown.isEmpty)
            EmptyBox(_onlyNew ? 'Непрочитанных событий нет' : 'Событий пока нет')
          else
            for (final item in shown) ...[
              _alertCard(item),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _alertCard(Map<String, dynamic> item) {
    final accent = _accent('${item['severity']}');
    final fresh = item['read_at'] == null;
    final resolved = item['resolved_at'] != null;
    return NeonCard(
      accent: accent,
      onTap: () => _read(item),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(_icon('${item['kind']}'), color: accent, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              '${item['title']}',
              style: TextStyle(
                fontWeight: fresh ? FontWeight.w900 : FontWeight.w600,
                fontSize: 14,
                color: fresh ? Colors.white : Colors.white70,
              ),
            ),
            if ('${item['body'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('${item['body']}', style: const TextStyle(fontSize: 12, color: kFog)),
            ],
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              Text(alertsAgo('${item['ts']}'), style: const TextStyle(fontSize: 11, color: kFog)),
              if (resolved) const Pill('ЗАКРЫТО', color: kNeon),
              if (fresh) Pill('НОВОЕ', color: accent),
            ]),
          ]),
        ),
      ]),
    );
  }
}
