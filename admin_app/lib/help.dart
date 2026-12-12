part of 'main.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({required this.token, super.key});
  final String token;
  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  bool _load = true;
  String? _err;
  List<Map<String, dynamic>> _rows = [];
  String _f = 'all';
  final _search = TextEditingController();

  String get _path {
    final p = <String, String>{'limit': '50'};
    if (_f != 'all') p['status'] = _f;
    if (_search.text.trim().isNotEmpty) p['q_'] = _search.text.trim();
    return '/api/admin/mobile/v2/support/tickets?${Uri(queryParameters: p).query}';
  }

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final data = await Api(widget.token).get(_path);
      if (mounted) setState(() => _rows = asMaps(data));
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  Future<void> _open(Map<String, dynamic> t) async {
    final id = t['id']?.toString();
    if (id == null) return;
    final path = '/api/admin/mobile/v2/support/tickets/${Uri.encodeComponent(id)}';
    try {
      final data = await Api(widget.token).get(path);
      final msgs = data is Map && data['messages'] is List ? data['messages'] as List : const [];
      if (!mounted) return;
      final reply = TextEditingController();
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: kSurface,
        builder: (c) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.viewInsetsOf(c).bottom + 20),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t['subject']?.toString() ?? 'Обращение', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              Text('${t['email'] ?? ''} · ${ruStatus(t['status'])}', style: const TextStyle(color: kFog, fontSize: 12)),
              const SizedBox(height: 10),
              ...msgs.whereType<Map>().map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${m['author']}: ${m['body']}', style: const TextStyle(color: kFog, fontSize: 13)),
              )),
              TextField(controller: reply, maxLines: 3, decoration: const InputDecoration(hintText: 'Ответить')),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  final m = reply.text.trim();
                  if (m.isEmpty) return;
                  try {
                    await Api(widget.token).post('$path/reply', {'message': m});
                    if (c.mounted) Navigator.pop(c);
                    await _fetch();
                  } catch (e) {
                    if (mounted) toast(context, '$e', err: true);
                  }
                },
                child: const Text('Отправить'),
              ),
              const SizedBox(height: 8),
              if (t['status']?.toString() == 'closed')
                OutlinedButton(
                  onPressed: () async {
                    if (!await ask(context, 'Открыть обращение повторно?')) return;
                    try {
                      await Api(widget.token).post('$path/reopen');
                      if (c.mounted) Navigator.pop(c);
                      await _fetch();
                    } catch (e) {
                      if (mounted) toast(context, '$e', err: true);
                    }
                  },
                  child: const Text('Переоткрыть обращение'),
                )
              else
                OutlinedButton(
                  onPressed: () async {
                    if (!await ask(context, 'Закрыть обращение?')) return;
                    try {
                      await Api(widget.token).post('$path/close');
                      if (c.mounted) Navigator.pop(c);
                      await _fetch();
                    } catch (e) {
                      if (mounted) toast(context, '$e', err: true);
                    }
                  },
                  child: const Text('Закрыть'),
                ),
            ]),
          ),
        ),
      );
      reply.dispose();
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TextField(
            controller: _search,
            decoration: InputDecoration(
              hintText: 'Поиск по номеру, email или теме',
              suffixIcon: IconButton(
                onPressed: _fetch,
                icon: const Icon(Icons.search),
              ),
            ),
            onSubmitted: (_) => _fetch(),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('Все')),
              ButtonSegment(value: 'open', label: Text('Открытые')),
              ButtonSegment(value: 'answered', label: Text('Есть ответ')),
              ButtonSegment(value: 'closed', label: Text('Закрытые')),
            ],
            selected: {_f},
            onSelectionChanged: (v) { setState(() => _f = v.first); _fetch(); },
          ),
          if (_load) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Нет тикетов'),
          ..._rows.map((t) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NeonCard(
              onTap: () => _open(t),
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const Icon(Icons.support_agent, color: kHot),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t['subject']?.toString() ?? 'Обращение', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${t['email'] ?? ''} · ${ruStatus(t['status'])}', style: const TextStyle(color: kFog, fontSize: 12)),
                ])),
                const Icon(Icons.chevron_right, color: kFog),
              ]),
            ),
          )),
        ],
      ),
    );
  }
}
