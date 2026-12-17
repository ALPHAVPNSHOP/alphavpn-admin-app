part of 'main.dart';

/// Cross-surface summary: funnel, money and activity per surface.
class EcosystemPage extends StatefulWidget {
  const EcosystemPage({required this.token, super.key});
  final String token;
  @override
  State<EcosystemPage> createState() => _EcosystemPageState();
}

class _EcosystemPageState extends State<EcosystemPage> {
  bool _load = false;
  String? _err;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v3/ecosystem');
      if (mounted) {
        setState(() => _data = data is Map ? Map<String, dynamic>.from(data) : {});
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  static const _labels = {
    'users': 'Пользователи',
    'orders': 'Заказы',
    'money': 'Деньги',
    'revenue': 'Выручка',
    'subs': 'Подписки',
    'subscriptions': 'Подписки',
    'trials': 'Пробные доступы',
    'support': 'Поддержка',
    'tickets': 'Обращения',
    'surfaces': 'Поверхности',
    'funnel': 'Воронка',
    'total': 'Всего',
    'verified': 'Подтверждено',
    'blocked': 'Заблокировано',
    'paid': 'Оплачено',
    'paid_users': 'Платящих',
    'active': 'Активных',
    'expired': 'Истекло',
    'open': 'Открыто',
    'closed': 'Закрыто',
    'today': 'Сегодня',
    'week': 'Неделя',
    'month': 'Месяц',
    'last30': '30 дней',
    'conversion': 'Конверсия',
  };

  String _label(String key) => _labels[key] ?? key.replaceAll('_', ' ');

  String _value(dynamic v) {
    if (v == null) return '—';
    if (v is num) {
      if (v == v.roundToDouble()) return '${v.toInt()}';
      return v.toStringAsFixed(2);
    }
    if (v is bool) return v ? 'да' : 'нет';
    return '$v';
  }

  Widget _rows(Map<String, dynamic> map, {int depth = 0}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in map.entries)
            if (entry.value is Map)
              Padding(
                padding: EdgeInsets.only(top: depth == 0 ? 10 : 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_label(entry.key),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kNeon)),
                    _rows(Map<String, dynamic>.from(entry.value as Map), depth: depth + 1),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Expanded(child: Text(_label(entry.key), style: const TextStyle(color: kFog, fontSize: 12))),
                  Text(_value(entry.value), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final scalar = <String, dynamic>{};
    final nested = <String, dynamic>{};
    for (final entry in _data.entries) {
      if (entry.value is Map) {
        nested[entry.key] = entry.value;
      } else {
        scalar[entry.key] = entry.value;
      }
    }
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const Pill('ЭКОСИСТЕМА'),
          if (_load) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (scalar.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: NeonCard(child: _rows(scalar)),
            ),
          for (final entry in nested.entries)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: NeonCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_label(entry.key), style: const TextStyle(fontWeight: FontWeight.w800)),
                  _rows(Map<String, dynamic>.from(entry.value as Map), depth: 1),
                ]),
              ),
            ),
          if (!_load && _err == null && _data.isEmpty) const EmptyBox('Нет данных'),
        ],
      ),
    );
  }
}
