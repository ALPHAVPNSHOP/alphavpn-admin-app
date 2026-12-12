part of 'main.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({required this.token, this.q, super.key});
  final String token;
  final String? q;
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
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
  void didUpdateWidget(covariant UsersPage old) {
    super.didUpdateWidget(old);
    if (widget.q != old.q && widget.q != null) {
      _c.text = widget.q!;
      _off = 0;
      _fetch();
    }
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final p = <String, String>{'limit': '$_lim', 'offset': '$_off', 'status': 'all'};
      if (_c.text.trim().isNotEmpty) p['q_'] = _c.text.trim();
      final data = await Api(widget.token).get('/api/admin/mobile/users?${Uri(queryParameters: p).query}');
      if (mounted) {
        setState(() {
          _rows = asMaps(data);
          _total = asTotal(data, _off + _rows.length);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  Future<void> _act(String id, String action, {bool confirm = false}) async {
    if (confirm && !await ask(context, 'Подтвердить действие: ${ruAction(action)}?')) return;
    try {
      await Api(widget.token).post('/api/admin/mobile/users/$id/$action');
      if (mounted) toast(context, 'Выполнено: ${ruAction(action)}');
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
            Text(r['email']?.toString() ?? 'Пользователь $id', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            Text('Статус: ${ruStatus(r['status'])}', style: const TextStyle(color: kFog)),
            const SizedBox(height: 14),
            FilledButton(onPressed: () { Navigator.pop(c); _act(id, 'verify'); }, child: const Text('Подтвердить email')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () { Navigator.pop(c); _act(id, 'block', confirm: true); }, child: const Text('Заблокировать')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () { Navigator.pop(c); _act(id, 'unblock'); }, child: const Text('Разблокировать')),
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
            decoration: InputDecoration(
              hintText: 'Поиск клиентов',
              suffixIcon: IconButton(onPressed: () { _off = 0; _fetch(); }, icon: const Icon(Icons.search)),
            ),
            onSubmitted: (_) { _off = 0; _fetch(); },
          ),
          if (_load) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Нет пользователей'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NeonCard(
              onTap: () => _sheet(r),
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                CircleAvatar(backgroundColor: kNeon.withValues(alpha: .12), child: const Icon(Icons.person, color: kNeon, size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r['email']?.toString() ?? r['username']?.toString() ?? '#${r['id']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(ruStatus(r['status']), style: const TextStyle(color: kFog, fontSize: 12)),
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
