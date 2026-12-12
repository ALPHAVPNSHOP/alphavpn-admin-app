part of 'main.dart';

class MoneyPage extends StatefulWidget {
  const MoneyPage({required this.token, this.q, super.key});
  final String token;
  final String? q;
  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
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
  void didUpdateWidget(covariant MoneyPage old) {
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
      final p = <String, String>{'limit': '$_lim', 'offset': '$_off'};
      if (_c.text.trim().isNotEmpty) p['q_'] = _c.text.trim();
      final data = await Api(widget.token).get('/api/admin/mobile/orders?${Uri(queryParameters: p).query}');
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
          const Pill('ТОЛЬКО ПРОСМОТР', color: kWarn),
          const SizedBox(height: 10),
          TextField(
            controller: _c,
            decoration: InputDecoration(hintText: 'Поиск заказов', suffixIcon: IconButton(onPressed: () { _off = 0; _fetch(); }, icon: const Icon(Icons.search))),
            onSubmitted: (_) { _off = 0; _fetch(); },
          ),
          if (_load) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Нет заказов'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NeonCard(
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Заказ №${r['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${r['email'] ?? ''} · ${ruStatus(r['status'])}', style: const TextStyle(color: kFog, fontSize: 12)),
                ])),
                Text('${r['amount'] ?? r['sum'] ?? ''}', style: const TextStyle(color: kNeon, fontWeight: FontWeight.w700)),
              ]),
            ),
          )),
          if (_rows.isNotEmpty)
            Row(children: [
              TextButton(onPressed: _off <= 0 || _load ? null : () { setState(() => _off = (_off - _lim).clamp(0, 1 << 30)); _fetch(); }, child: const Text('Назад')),
              TextButton(onPressed: _load || _off + _rows.length >= _total ? null : () { setState(() => _off += _lim); _fetch(); }, child: const Text('Далее')),
            ]),
        ],
      ),
    );
  }
}
