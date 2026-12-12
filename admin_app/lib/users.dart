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
      final p = <String, String>{'limit': '$_lim', 'offset': '$_off'};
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
              hintText: 'Поиск по email или ID',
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
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                CircleAvatar(backgroundColor: kNeon.withValues(alpha: .12), child: const Icon(Icons.person, color: kNeon, size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r['email']?.toString() ?? 'Пользователь #${r['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('ID: ${r['id'] ?? '—'} · Заказов: ${r['orders_count'] ?? 0}', style: const TextStyle(color: kFog, fontSize: 12)),
                  Text(r['email_verified'] == true || r['email_verified'] == 1 ? 'Email подтверждён' : 'Email не подтверждён',
                    style: TextStyle(color: r['email_verified'] == true || r['email_verified'] == 1 ? kNeon : kWarn, fontSize: 12)),
                ])),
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
