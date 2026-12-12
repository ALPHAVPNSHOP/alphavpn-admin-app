part of 'main.dart';

class LocalToolsPage extends StatefulWidget {
  const LocalToolsPage({super.key});
  @override
  State<LocalToolsPage> createState() => _LocalToolsPageState();
}

class _LocalToolsPageState extends State<LocalToolsPage> {
  static const _store = FlutterSecureStorage();
  static const _notesKey = 'alpha_admin_local_notes_v1';
  static const _searchesKey = 'alpha_admin_saved_searches_v1';
  List<Map<String, dynamic>> _notes = [];
  List<String> _searches = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rawNotes = await _store.read(key: _notesKey);
      final rawSearches = await _store.read(key: _searchesKey);
      final notes = rawNotes == null ? <Map<String, dynamic>>[] :
          (jsonDecode(rawNotes) as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      final searches = rawSearches == null ? <String>[] :
          (jsonDecode(rawSearches) as List).map((e) => e.toString()).toList();
      if (mounted) setState(() { _notes = notes; _searches = searches; });
    } catch (e) {
      if (mounted) toast(context, 'Не удалось прочитать локальные данные: $e', err: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    await _store.write(key: _notesKey, value: jsonEncode(_notes));
    await _store.write(key: _searchesKey, value: jsonEncode(_searches));
  }

  Future<void> _addNote([Map<String, dynamic>? old]) async {
    final title = TextEditingController(text: old?['title']?.toString() ?? '');
    final body = TextEditingController(text: old?['body']?.toString() ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        title: Text(old == null ? 'Новая заметка' : 'Изменить заметку'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, autofocus: true, decoration: const InputDecoration(labelText: 'Заголовок')),
          const SizedBox(height: 10),
          TextField(controller: body, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Текст заметки')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Сохранить')),
        ],
      ),
    );
    if (result == true && title.text.trim().isNotEmpty) {
      final item = <String, dynamic>{
        'title': title.text.trim(),
        'body': body.text.trim(),
        'updated': DateTime.now().toIso8601String(),
      };
      setState(() {
        if (old == null) {
          _notes.insert(0, item);
        } else {
          final i = _notes.indexOf(old);
          if (i >= 0) _notes[i] = item;
        }
      });
      await _save();
    }
    title.dispose();
    body.dispose();
  }

  Future<void> _addSearch() async {
    final c = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        title: const Text('Сохранить поиск'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Email, ID, логин или запрос')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Сохранить')),
        ],
      ),
    );
    c.dispose();
    if (value != null && value.isNotEmpty && !_searches.contains(value)) {
      setState(() => _searches.insert(0, value));
      await _save();
    }
  }

  Future<void> _copyBackup() async {
    final data = const JsonEncoder.withIndent('  ').convert({
      'format': 'alpha-admin-local-v1',
      'exported_at': DateTime.now().toIso8601String(),
      'notes': _notes,
      'saved_searches': _searches,
    });
    await Clipboard.setData(ClipboardData(text: data));
    if (mounted) toast(context, 'Резервная копия скопирована в буфер обмена');
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) toast(context, 'Скопировано');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: kNeon));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        NeonCard(accent: kLilac, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ЛОКАЛЬНЫЙ ИНСТРУМЕНТАРИЙ', style: TextStyle(color: kLilac, fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('Работает без дополнительных API', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('Заметки и сохранённые поиски хранятся только в защищённом хранилище этого устройства. На сервер они не отправляются.', style: TextStyle(color: kFog, fontSize: 12)),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: _copyBackup, icon: const Icon(Icons.copy_all), label: const Text('Скопировать резервную копию')),
        ])),
        const SizedBox(height: 16),
        Row(children: [
          const Expanded(child: Text('Личные заметки', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17))),
          IconButton(onPressed: _addNote, icon: const Icon(Icons.add_circle, color: kNeon)),
        ]),
        if (_notes.isEmpty) const EmptyBox('Заметок пока нет'),
        ..._notes.map((n) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: NeonCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(n['title']?.toString() ?? 'Без названия', style: const TextStyle(fontWeight: FontWeight.w800))),
              IconButton(tooltip: 'Копировать', onPressed: () => _copy('${n['title']}\n${n['body']}'), icon: const Icon(Icons.copy, size: 18)),
              IconButton(tooltip: 'Изменить', onPressed: () => _addNote(n), icon: const Icon(Icons.edit, size: 18)),
              IconButton(tooltip: 'Удалить', onPressed: () async {
                if (await ask(context, 'Удалить заметку?')) {
                  setState(() => _notes.remove(n));
                  await _save();
                }
              }, icon: const Icon(Icons.delete_outline, color: kHot, size: 18)),
            ]),
            if ((n['body']?.toString() ?? '').isNotEmpty) Text(n['body'].toString(), style: const TextStyle(color: kFog)),
          ])),
        )),
        const SizedBox(height: 12),
        Row(children: [
          const Expanded(child: Text('Сохранённые поиски', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17))),
          IconButton(onPressed: _addSearch, icon: const Icon(Icons.add_circle, color: kNeon)),
        ]),
        if (_searches.isEmpty) const EmptyBox('Сохранённых запросов нет'),
        ..._searches.map((s) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: NeonCard(pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(children: [
            const Icon(Icons.manage_search, color: kLilac),
            const SizedBox(width: 10),
            Expanded(child: Text(s)),
            IconButton(tooltip: 'Копировать запрос', onPressed: () => _copy(s), icon: const Icon(Icons.copy, size: 18)),
            IconButton(tooltip: 'Удалить запрос', onPressed: () async {
              setState(() => _searches.remove(s));
              await _save();
            }, icon: const Icon(Icons.close, color: kHot, size: 18)),
          ])),
        )),
      ]),
    );
  }
}
