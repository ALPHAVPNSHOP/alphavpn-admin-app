part of 'main.dart';

/// Editing of the public plan catalogue. Mirrors the web panel: change price,
/// duration and device limit, hide a plan from the storefront, reset or delete.
class PlansPage extends StatefulWidget {
  const PlansPage({required this.token, super.key});
  final String token;
  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  bool _load = false;
  String? _err;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v3/plans');
      if (mounted) setState(() => _rows = asMaps(data));
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  Future<void> _edit(Map<String, dynamic> plan) async {
    final id = '${plan['id'] ?? ''}';
    final api = Api(widget.token);
    final name = TextEditingController(text: '${plan['name'] ?? ''}');
    final price = TextEditingController(text: '${plan['price'] ?? 0}');
    final days = TextEditingController(text: '${plan['days'] ?? 0}');
    final devices = TextEditingController(text: '${plan['device_limit'] ?? 1}');
    final discount = TextEditingController(text: '${plan['discount'] ?? ''}');
    final description = TextEditingController(text: '${plan['description'] ?? ''}');
    var active = plan['active'] != false;
    var busy = false;
    String? error;
    var done = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      builder: (c) => StatefulBuilder(builder: (c, setSheet) {
        Future<void> run(Future<void> Function() action, String ok) async {
          setSheet(() { busy = true; error = null; });
          try {
            await action();
            if (!c.mounted) return;
            done = true;
            Navigator.pop(c);
            if (mounted) {
              toast(context, ok);
              _fetch();
            }
          } catch (e) {
            if (c.mounted) setSheet(() { busy = false; error = '$e'; });
          }
        }

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 18 + MediaQuery.viewInsetsOf(c).bottom),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Тариф $id', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                Text('${plan['price'] ?? 0} ₽ · ${plan['days'] ?? 0} дней · ${plan['device_limit'] ?? 1} устройств',
                    style: const TextStyle(color: kFog, fontSize: 12)),
                const SizedBox(height: 14),
                _field(name, 'Название'),
                Row(children: [
                  Expanded(child: _field(price, 'Цена, ₽', number: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _field(days, 'Дней', number: true)),
                ]),
                Row(children: [
                  Expanded(child: _field(devices, 'Устройств', number: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _field(discount, 'Скидка, %', number: true)),
                ]),
                _field(description, 'Описание'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: active,
                  onChanged: busy ? null : (v) => setSheet(() => active = v),
                  title: const Text('Показывать в витрине', style: TextStyle(fontSize: 13)),
                ),
                if (error != null) Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(error!, style: const TextStyle(color: kHot, fontSize: 12)),
                ),
                FilledButton(
                  onPressed: busy ? null : () => run(() async {
                    await api.patch('/api/admin/mobile/v3/plans/$id', {
                      'name': name.text.trim(),
                      'price': int.tryParse(price.text.trim()) ?? 0,
                      'days': int.tryParse(days.text.trim()) ?? 0,
                      'device_limit': int.tryParse(devices.text.trim()) ?? 1,
                      'discount': discount.text.trim(),
                      'description': description.text.trim(),
                      'active': active,
                    });
                  }, 'Тариф сохранён'),
                  child: Text(busy ? 'Сохраняю…' : 'Сохранить'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: busy ? null : () => run(
                    () => api.post('/api/admin/mobile/v3/plans/$id/reset'),
                    'Тариф сброшен к стандарту',
                  ),
                  child: const Text('Сбросить к стандарту'),
                ),
                TextButton(
                  onPressed: busy ? null : () async {
                    if (!await ask(c, 'Удалить тариф $id?', body: 'Если по нему есть заказы, сервер откажет.')) return;
                    if (!c.mounted) return;
                    await run(
                      () => Api(widget.token).delete('/api/admin/mobile/v3/plans/$id'),
                      'Тариф удалён',
                    );
                  },
                  child: const Text('Удалить тариф', style: TextStyle(color: kHot)),
                ),
              ]),
            ),
          ),
        );
      }),
    );
    if (!done) return;
    name.dispose();
    price.dispose();
    days.dispose();
    devices.dispose();
    discount.dispose();
    description.dispose();
  }

  Widget _field(TextEditingController c, String label, {bool number = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const Pill('ВИТРИНА ТАРИФОВ'),
          const SizedBox(height: 10),
          if (_load) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Тарифы не получены'),
          ..._rows.map((p) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: NeonCard(
                  onTap: () => _edit(p),
                  accent: p['active'] == false ? kWarn : null,
                  pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${p['name'] ?? p['id']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${p['days'] ?? 0} дней · ${p['device_limit'] ?? 1} устройств · ${p['description'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: kFog, fontSize: 11)),
                      ]),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${p['price'] ?? 0} ₽', style: const TextStyle(color: kNeon, fontWeight: FontWeight.w800)),
                      if (p['active'] == false)
                        const Text('скрыт', style: TextStyle(color: kWarn, fontSize: 10)),
                    ]),
                    const Icon(Icons.chevron_right, color: kFog),
                  ]),
                ),
              )),
        ],
      ),
    );
  }
}
