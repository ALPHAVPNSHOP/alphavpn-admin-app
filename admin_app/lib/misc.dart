part of 'main.dart';

class MiscPage extends StatefulWidget {
  const MiscPage({required this.token, required this.kind, super.key});
  final String token;
  final String kind;
  @override
  State<MiscPage> createState() => _MiscPageState();
}

class _MiscPageState extends State<MiscPage> {
  bool _load = true;
  String? _err;
  Map<String, dynamic>? _data;
  List<Map<String, dynamic>> _list = [];

  String get _path {
    switch (widget.kind) {
      case 'servers': return '/api/admin/mobile/v2/servers';
      case 'notifications': return '/api/admin/mobile/v2/notifications';
      case 'audit': return '/api/admin/mobile/audit?limit=50';
      default: return '/api/admin/mobile/v2/settings';
    }
  }

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final r = widget.kind == 'servers'
          ? await Future.wait([
              Api(widget.token).get(_path),
              Api(widget.token).get('/api/admin/mobile/v2/diagnostics'),
            ])
          : widget.kind == 'notifications'
              ? await Future.wait([
                  Api(widget.token).get(_path),
                  Api(widget.token).get('/api/admin/mobile/v2/reconciliation'),
                ])
              : await Api(widget.token).get(_path);
      if (!mounted) return;
      if (widget.kind == 'servers' && r is List && r.length == 2) {
        final server = r[0] is Map ? Map<String, dynamic>.from(r[0] as Map) : <String, dynamic>{};
        server['diagnostics'] = r[1] is Map ? Map<String, dynamic>.from(r[1] as Map) : <String, dynamic>{};
        setState(() { _data = server; _list = []; });
      } else if (widget.kind == 'notifications' && r is List && r.length == 2) {
        final items = asMaps(r[0]);
        final anomalies = asMaps(r[1]).map((item) => <String, dynamic>{...item, 'type': 'paid_unprovisioned'});
        setState(() { _list = [...items, ...anomalies]; _data = null; });
      } else if (widget.kind == 'audit') {
        setState(() { _list = asMaps(r); _data = null; });
      } else if (widget.kind == 'notifications') {
        setState(() { _list = asMaps(r); _data = null; });
      } else if (r is Map) {
        setState(() { _data = Map<String, dynamic>.from(r); _list = []; });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  Future<void> _save(Map<String, dynamic> item) async {
    final key = item['key']?.toString();
    if (key == null) return;
    final c = TextEditingController(text: '${item['value'] ?? ''}');
    final v = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        title: Text('Изменить: $key'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: InputDecoration(
            labelText: 'Значение',
            helperText: 'Допустимо: ${item['min'] ?? '—'} … ${item['max'] ?? '—'}',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(d, int.tryParse(c.text.trim())), child: const Text('Сохранить')),
        ],
      ),
    );
    c.dispose();
    if (!mounted || v == null) return;
    final min = item['min'] is num ? (item['min'] as num).toInt() : null;
    final max = item['max'] is num ? (item['max'] as num).toInt() : null;
    if ((min != null && v < min) || (max != null && v > max)) {
      toast(context, 'Допустимый диапазон: ${min ?? '—'} … ${max ?? '—'}', err: true);
      return;
    }
    toast(context, 'Настройки доступны только для просмотра', err: true);
  }

  @override
  Widget build(BuildContext context) {
    if (_load) return const Center(child: CircularProgressIndicator(color: kNeon));
    if (_err != null) return Padding(padding: const EdgeInsets.all(16), child: ErrBox(_err!, onRetry: _fetch));

    if (widget.kind == 'audit' || widget.kind == 'notifications') {
      return RefreshIndicator(
        onRefresh: _fetch,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (_list.isEmpty) EmptyBox(widget.kind == 'audit' ? 'Журнал пуст' : 'Новых уведомлений нет'),
            ..._list.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NeonCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    widget.kind == 'audit'
                      ? (r['action']?.toString() ?? 'Событие')
                      : (r['type'] == 'expiring'
                        ? 'Подписка скоро истекает'
                        : r['type'] == 'expired'
                            ? 'Подписка истекла'
                            : r['type'] == 'paid_unprovisioned'
                                ? 'Оплата прошла, VPN не выдан'
                                : 'Платёж ожидает обработки'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    widget.kind == 'audit'
                      ? '${r['username'] ?? ''} · ${r['ts'] ?? ''}'
                      : '${r['email'] ?? '—'} · заказ #${r['id'] ?? '—'}',
                    style: const TextStyle(color: kFog, fontSize: 12),
                  ),
                  if ((r['detail'] ?? '').toString().isNotEmpty)
                    Text('${r['detail']}', style: const TextStyle(color: kFog, fontSize: 12)),
                  if (widget.kind == 'notifications')
                    Text(
                      r['type'] == 'paid_unprovisioned'
                          ? 'Оплачен: ${r['paid_at'] ?? r['created_at'] ?? '—'} · Выдача: ${r['provisioning_status'] ?? 'не указана'}'
                          : '${r['expires_at'] ?? r['created_at'] ?? ''}',
                      style: const TextStyle(color: kFog, fontSize: 12),
                    ),
                ]),
              ),
            )),
          ],
        ),
      );
    }

    final data = _data ?? {};
    final editable = data['editable'] is List
        ? (data['editable'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];
    final diagnostics = data['diagnostics'] is Map
        ? Map<String, dynamic>.from(data['diagnostics'] as Map)
        : <String, dynamic>{};
    final checks = diagnostics['checks'] is Map
        ? Map<String, dynamic>.from(diagnostics['checks'] as Map)
        : <String, dynamic>{};
    final entries = data.entries.where((e) => e.key != 'editable' && e.key != 'diagnostics').toList();

    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          ...entries.map((e) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: NeonCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.key, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(e.value is Map ? '${(e.value as Map)['status'] ?? jsonEncode(e.value)}' : ruStatus(e.value),
                  style: const TextStyle(color: kFog, fontSize: 13)),
              ]),
            ),
          )),
          if (widget.kind == 'servers' && diagnostics.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Проверки компонентов', style: TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            ...checks.entries.map((entry) {
              final value = entry.value is Map ? Map<String, dynamic>.from(entry.value as Map) : <String, dynamic>{};
              final status = value['status']?.toString() ?? 'unknown';
              final color = status == 'online' ? kNeon : status == 'offline' || status == 'error' ? kHot : kWarn;
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: NeonCard(child: Row(children: [
                  Icon(status == 'online' ? Icons.check_circle : Icons.info_outline, color: color),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(value['detail']?.toString() ?? 'Статус: $status', style: const TextStyle(color: kFog, fontSize: 12)),
                  ])),
                  Pill(status.toUpperCase(), color: color),
                ])),
              );
            }),
            for (final key in ['host_metrics', 'backup_integrity'])
              if (diagnostics[key] is Map)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: NeonCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(key == 'host_metrics' ? 'Метрики VPS' : 'Целостность резервных копий',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${(diagnostics[key] as Map)['message'] ?? 'Проверка недоступна'}',
                      style: const TextStyle(color: kFog, fontSize: 12)),
                  ])),
                ),
            Text('Проверено: ${diagnostics['checked_at'] ?? '—'}',
              style: const TextStyle(color: kFog, fontSize: 11)),
          ],
          if (widget.kind == 'settings' && editable.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Доступно для изменения', style: TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            ...editable.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NeonCard(
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${item['key']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('Сейчас: ${item['value']} · диапазон ${item['min']}–${item['max']}', style: const TextStyle(color: kFog, fontSize: 12)),
                  ])),
                  IconButton(onPressed: () => _save(item), icon: const Icon(Icons.edit, color: kNeon)),
                ]),
              ),
            )),
          ],
        ],
      ),
    );
  }
}
