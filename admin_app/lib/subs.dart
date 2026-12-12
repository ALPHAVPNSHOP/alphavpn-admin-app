part of 'main.dart';

class SubsPage extends StatefulWidget {
  const SubsPage({required this.token, this.q, super.key});
  final String token;
  final String? q;
  @override
  State<SubsPage> createState() => _SubsPageState();
}

class _SubsPageState extends State<SubsPage> {
  final _c = TextEditingController();
  bool _load = false;
  String? _err;
  List<Map<String, dynamic>> _rows = [];
  int _off = 0, _total = 0;
  static const _lim = 40;

  @override
  void initState() {
    super.initState();
    _c.text = widget.q ?? '';
    _fetch();
  }

  @override
  void didUpdateWidget(covariant SubsPage old) {
    super.didUpdateWidget(old);
    if (widget.q != old.q) {
      _c.text = widget.q ?? '';
      _off = 0;
      _fetch();
    }
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v2/subscriptions');
      final query = _c.text.trim().toLowerCase();
      final all = asMaps(data).where((row) {
        if (query.isEmpty) return true;
        return ['id', 'email', 'remnawave_username', 'status']
            .any((key) => (row[key] ?? '').toString().toLowerCase().contains(query));
      }).toList();
      if (mounted) {
        setState(() {
          _total = all.length;
          _rows = all.skip(_off).take(_lim).toList();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  Future<void> _post(String id, String act, [Map<String, dynamic>? body]) async {
    try {
      await Api(widget.token).post('/api/admin/mobile/v2/subscriptions/$id/$act', body);
      if (mounted) toast(context, 'Выполнено: ${ruAction(act)}');
      await _fetch();
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  void _sheet(Map<String, dynamic> r) {
    final id = r['id']?.toString();
    if (id == null) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: kSurface,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Подписка №$id', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            Text('${ruStatus(r['status'])} · ${r['email'] ?? ''}', style: const TextStyle(color: kFog)),
            Text('Remnawave: ${r['remnawave_username'] ?? '—'}', style: const TextStyle(color: kFog, fontSize: 12)),
            Text('Истекает: ${r['expires_at'] ?? '—'}', style: const TextStyle(color: kFog, fontSize: 12)),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                Navigator.pop(c);
                final days = await showDialog<int>(
                  context: context,
                  builder: (d) {
                    final x = TextEditingController(text: '30');
                    return AlertDialog(
                      backgroundColor: kSurface,
                      title: const Text('Количество дней'),
                      content: TextField(controller: x, keyboardType: TextInputType.number),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
                        FilledButton(onPressed: () => Navigator.pop(d, int.tryParse(x.text.trim())), child: const Text('OK')),
                      ],
                    );
                  },
                );
                if (days != null && days > 0) await _post(id, 'extend', {'days': days});
              },
              child: const Text('Продлить'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(c);
                if (await ask(context, 'Сбросить использованный трафик?')) await _post(id, 'reset-traffic');
              },
              child: const Text('Сбросить трафик'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(c);
                if (await ask(context, 'Отозвать подписку? Доступ будет прекращён.')) await _post(id, 'revoke');
              },
              child: const Text('Отозвать доступ', style: TextStyle(color: kHot)),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(c);
                final status = await showDialog<String>(
                  context: context,
                  builder: (d) => AlertDialog(
                    backgroundColor: kSurface,
                    title: const Text('Статус подписки'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
                      OutlinedButton(onPressed: () => Navigator.pop(d, 'DISABLED'), child: const Text('Отключить')),
                      FilledButton(onPressed: () => Navigator.pop(d, 'ACTIVE'), child: const Text('Активировать')),
                    ],
                  ),
                );
                if (!mounted || status == null) return;
                final confirmed = await ask(context, status == 'ACTIVE' ? 'Активировать доступ?' : 'Отключить доступ?');
                if (!mounted || !confirmed) return;
                await _post(id, 'status', {'status': status});
              },
              child: const Text('Изменить статус'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(c);
                final devices = TextEditingController(text: '1');
                final traffic = TextEditingController(text: '1');
                final limits = await showDialog<Map<String, int>>(
                  context: context,
                  builder: (d) => AlertDialog(
                    backgroundColor: kSurface,
                    title: const Text('Лимиты подписки'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(controller: devices, keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Устройства (от 1 до 100)')),
                      TextField(controller: traffic, keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Трафик, ГБ (от 1 до 100000)')),
                    ]),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
                      FilledButton(
                        onPressed: () {
                          final dCount = int.tryParse(devices.text.trim());
                          final tCount = int.tryParse(traffic.text.trim());
                          if (dCount == null || tCount == null) return;
                          Navigator.pop(d, {'devices': dCount, 'traffic_gb': tCount});
                        },
                        child: const Text('Сохранить'),
                      ),
                    ],
                  ),
                );
                devices.dispose();
                traffic.dispose();
                if (limits != null) {
                  if (limits['devices']! < 1 || limits['devices']! > 100 ||
                      limits['traffic_gb']! < 1 || limits['traffic_gb']! > 100000) {
                    if (mounted) toast(context, 'Лимиты вне допустимого диапазона', err: true);
                  } else {
                    await _post(id, 'limits', limits);
                  }
                }
              },
              child: const Text('Изменить лимиты'),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async { _off = 0; await _fetch(); },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TextField(
            controller: _c,
            decoration: InputDecoration(hintText: 'Поиск по email, ID или Remnawave', suffixIcon: IconButton(onPressed: () { _off = 0; _fetch(); }, icon: const Icon(Icons.search))),
            onSubmitted: (_) { _off = 0; _fetch(); },
          ),
          if (_load) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Нет подписок'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NeonCard(
              onTap: () => _sheet(r),
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const Icon(Icons.key, color: kLilac),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r['email']?.toString() ?? r['remnawave_username']?.toString() ?? '#${r['id']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${ruStatus(r['status'])} · до ${r['expires_at'] ?? '—'}', style: const TextStyle(color: kFog, fontSize: 12)),
                ])),
                const Icon(Icons.chevron_right, color: kFog),
              ]),
            ),
          )),
          if (_rows.isNotEmpty)
            Row(children: [
              TextButton(onPressed: _off <= 0 || _load ? null : () { setState(() => _off = (_off - _lim).clamp(0, 1 << 30)); _fetch(); }, child: const Text('Назад')),
              TextButton(onPressed: _load || _off + _rows.length >= _total ? null : () { setState(() => _off += _lim); _fetch(); }, child: const Text('Далее')),
              Text('Всего: $_total', style: const TextStyle(color: kFog, fontSize: 12)),
            ]),
        ],
      ),
    );
  }
}
