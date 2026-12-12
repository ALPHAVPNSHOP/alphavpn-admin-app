part of 'main.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({required this.token, required this.onNavigate, super.key});
  final String token;
  final ValueChanged<int> onNavigate;
  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final r = await AdminApi(widget.token).get('/api/admin/mobile/overview');
      if (mounted) setState(() => _data = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = _data?['orders'] is Map ? Map<String, dynamic>.from(_data!['orders'] as Map) : <String, dynamic>{};
    final users = _data?['users'] is Map ? Map<String, dynamic>.from(_data!['users'] as Map) : <String, dynamic>{};
    final recent = _data?['recent_orders'] is List ? (_data!['recent_orders'] as List) : const [];
    final total = num.tryParse('${orders['total'] ?? 0}') ?? 0;
    final paid = num.tryParse('${orders['paid'] ?? 0}') ?? 0;
    final ratio = total > 0 ? (paid / total).clamp(0.0, 1.0) : 0.0;
    final online = _data != null && _error == null;

    return RefreshIndicator(
      onRefresh: _load,
      color: _accent,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('ОПЕРАЦИОННЫЙ ЦЕНТР', style: TextStyle(color: _accent, fontSize: 10, letterSpacing: 2.2, fontWeight: FontWeight.w900))),
                IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded), style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .06))),
              ]),
              const SizedBox(height: 4),
              const Text('AlphaVPN Control', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(online ? 'Показатели с production API' : (_error != null ? 'Нет связи с API' : 'Подключение…'), style: const TextStyle(color: _muted, height: 1.35)),
              const SizedBox(height: 12),
              StatusChip(online ? 'API ONLINE' : 'API OFFLINE', ok: online),
              if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
              if (_error != null) ...[const SizedBox(height: 12), ErrorBanner(message: _error!, onRetry: _load)],
            ]),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 700 ? 4 : c.maxWidth >= 400 ? 2 : 1;
            final tiles = [
              ('Пользователи', '${users['total'] ?? '—'}', Icons.people_alt_outlined, _accent),
              ('Заказы', '${orders['total'] ?? '—'}', Icons.shopping_bag_outlined, _accent2),
              ('Оплачено', '${orders['paid'] ?? '—'}', Icons.verified_outlined, _ok),
              ('Выручка', '${orders['revenue'] ?? '—'}', Icons.payments_outlined, _accent3),
            ];
            return GridView.count(
              crossAxisCount: cols, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: cols == 1 ? 2.8 : 1.35,
              children: [for (final t in tiles) StatTile(label: t.$1, value: t.$2, icon: t.$3, color: t.$4)],
            );
          }),
          const SizedBox(height: 18),
          const SectionHeader('Конверсия оплат'),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(value: ratio.toDouble(), minHeight: 10, backgroundColor: _panel2, color: _accent),
          ),
          const SizedBox(height: 6),
          Text('${(ratio * 100).round()}% оплаченных заказов', style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 18),
          const SectionHeader('Быстрые действия'),
          _qa(Icons.people_alt_outlined, 'Клиенты', 'Поиск и блокировки', () => widget.onNavigate(1)),
          const SizedBox(height: 8),
          _qa(Icons.vpn_key_outlined, 'Подписки', 'Продление / отзыв', () => widget.onNavigate(2)),
          const SizedBox(height: 8),
          _qa(Icons.support_agent, 'Поддержка', 'Тикеты и ответы', () => widget.onNavigate(5)),
          const SizedBox(height: 18),
          const SectionHeader('Последние заказы'),
          if (recent.isEmpty)
            const EmptyStateView(icon: Icons.inbox_outlined, title: 'Нет недавних заказов')
          else
            ...recent.take(8).whereType<Map>().map((raw) {
              final r = Map<String, dynamic>.from(raw);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Заказ #${r['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text('${r['email'] ?? ''} · ${r['status'] ?? ''}', style: const TextStyle(color: _muted, fontSize: 12)),
                    ])),
                    Text('${r['amount'] ?? r['sum'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, color: _accent)),
                  ]),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _qa(IconData icon, String title, String sub, VoidCallback onTap) => GlassCard(
    onTap: onTap,
    padding: const EdgeInsets.all(12),
    child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: _accent.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: _accent, size: 20),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(sub, style: const TextStyle(color: _muted, fontSize: 12)),
      ])),
      const Icon(Icons.chevron_right_rounded, color: _muted),
    ]),
  );
}
