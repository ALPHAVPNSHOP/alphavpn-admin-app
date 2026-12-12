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
  bool _actionBusy = false;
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
          _total = result is Map && result['total'] is num
              ? (result['total'] as num).toInt()
              : (_offset + _records.length);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? const Color(0xFF5A2030) : _panel2,
    ));
  }

  Future<void> _openRecord(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    final key = widget.section.keyName;
    final api = AdminApi(widget.token);

    if (key == 'users') {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _panel,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(row['email']?.toString() ?? 'Пользователь #$id', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('ID: $id · ${row['status'] ?? '—'}', style: const TextStyle(color: _muted)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _actionBusy ? null : () async {
                  setState(() => _actionBusy = true);
                  try {
                    await api.postData('/api/admin/mobile/users/$id/verify', {});
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack('Email подтверждён');
                    await _load();
                  } catch (e) {
                    _snack('$e', error: true);
                  } finally {
                    if (mounted) setState(() => _actionBusy = false);
                  }
                },
                child: const Text('Подтвердить email'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _actionBusy ? null : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Заблокировать?'),
                      content: const Text('Активные сессии будут завершены.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Отмена')),
                        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Заблокировать')),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  setState(() => _actionBusy = true);
                  try {
                    await api.postData('/api/admin/mobile/users/$id/block', {});
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack('Пользователь заблокирован');
                    await _load();
                  } catch (e) {
                    _snack('$e', error: true);
                  } finally {
                    if (mounted) setState(() => _actionBusy = false);
                  }
                },
                child: const Text('Заблокировать'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _actionBusy ? null : () async {
                  setState(() => _actionBusy = true);
                  try {
                    await api.postData('/api/admin/mobile/users/$id/unblock', {});
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack('Пользователь разблокирован');
                    await _load();
                  } catch (e) {
                    _snack('$e', error: true);
                  } finally {
                    if (mounted) setState(() => _actionBusy = false);
                  }
                },
                child: const Text('Разблокировать'),
              ),
            ]),
          ),
        ),
      );
      return;
    }

    if (key == 'subscriptions') {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _panel,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Подписка #$id', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('${row['status'] ?? '—'}', style: const TextStyle(color: _muted)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _actionBusy ? null : () async {
                  final days = await showDialog<int>(
                    context: context,
                    builder: (d) {
                      final c = TextEditingController(text: '30');
                      return AlertDialog(
                        title: const Text('Продлить (дни)'),
                        content: TextField(controller: c, keyboardType: TextInputType.number),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
                          FilledButton(
                            onPressed: () => Navigator.pop(d, int.tryParse(c.text.trim())),
                            child: const Text('OK'),
                          ),
                        ],
                      );
                    },
                  );
                  if (days == null || days < 1 || days > 3650) return;
                  setState(() => _actionBusy = true);
                  try {
                    await api.postData('/api/admin/mobile/subscriptions/$id/extend', {'days': days});
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack('Подписка продлена');
                    await _load();
                  } catch (e) {
                    _snack('$e', error: true);
                  } finally {
                    if (mounted) setState(() => _actionBusy = false);
                  }
                },
                child: const Text('Продлить'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _actionBusy ? null : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Отозвать подписку?'),
                      content: const Text('Действие необратимо на стороне Remnawave.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Отмена')),
                        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Отозвать')),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  setState(() => _actionBusy = true);
                  try {
                    await api.postData('/api/admin/mobile/subscriptions/$id/revoke', {});
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack('Подписка отозвана');
                    await _load();
                  } catch (e) {
                    _snack('$e', error: true);
                  } finally {
                    if (mounted) setState(() => _actionBusy = false);
                  }
                },
                child: const Text('Отозвать'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _actionBusy ? null : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Сбросить трафик?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Отмена')),
                        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Сбросить')),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  setState(() => _actionBusy = true);
                  try {
                    await api.postData('/api/admin/mobile/subscriptions/$id/reset-traffic', {});
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack('Трафик сброшен');
                    await _load();
                  } catch (e) {
                    _snack('$e', error: true);
                  } finally {
                    if (mounted) setState(() => _actionBusy = false);
                  }
                },
                child: const Text('Сбросить трафик'),
              ),
            ]),
          ),
        ),
      );
      return;
    }

    // payments / audit — read-only detail
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _panel,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Запись #$id', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              ...row.entries.take(12).map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${e.key}: ${e.value}', style: const TextStyle(color: _muted, fontSize: 13)),
              )),
              if (key == 'payments')
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Платежи только для чтения.', style: TextStyle(color: _warning)),
                ),
            ],
          ),
        ),
      ),
    );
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
                suffixIcon: IconButton(
                  onPressed: () { _offset = 0; _load(); },
                  icon: const Icon(Icons.search),
                ),
              ),
              onSubmitted: (_) { _offset = 0; _load(); },
            ),
          if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBanner(message: _error!, onRetry: _load)),
          if (!_loading && _error == null && _records.isEmpty && _hasReadApi)
            EmptyStateView(
              icon: Icons.inbox_outlined,
              title: 'Записей пока нет',
              subtitle: 'Измените запрос или обновите список.',
              actionLabel: 'Обновить',
              onAction: _load,
            ),
          ..._records.map((row) => Card(
            margin: const EdgeInsets.only(top: 8),
            child: ListTile(
              onTap: () => _openRecord(row),
              title: Text(
                row['email']?.toString() ??
                    row['username']?.toString() ??
                    row['remnawave_username']?.toString() ??
                    row['id']?.toString() ??
                    'Запись',
              ),
              subtitle: Text(row['status']?.toString() ?? row['action']?.toString() ?? ''),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          )),
          if (_hasReadApi && _records.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Показано ${_records.length} из $_total', style: const TextStyle(color: _muted, fontSize: 12)),
            Row(children: [
              TextButton(
                onPressed: _offset <= 0 || _loading ? null : () {
                  setState(() => _offset = (_offset - _pageSize).clamp(0, 1 << 30));
                  _load();
                },
                child: const Text('Назад'),
              ),
              TextButton(
                onPressed: _loading || (_offset + _records.length) >= _total ? null : () {
                  setState(() => _offset += _pageSize);
                  _load();
                },
                child: const Text('Далее'),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}
