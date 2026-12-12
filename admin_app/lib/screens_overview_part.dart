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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AdminApi(widget.token).get('/api/admin/mobile/overview');
      if (mounted) setState(() => _data = result);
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
    final totalOrders = num.tryParse('${orders['total'] ?? ''}') ?? 0;
    final paidOrders = num.tryParse('${orders['paid'] ?? ''}') ?? 0;
    final paidRatio = totalOrders > 0 ? (paidOrders / totalOrders).clamp(0.0, 1.0) : 0.0;
    final apiConnected = _data != null && _error == null;

    final cards = <(String, IconData, dynamic)>[
      ('Пользователи', Icons.people_alt_outlined, users['total']),
      ('Всего заказов', Icons.shopping_bag_outlined, orders['total']),
      ('Оплачено', Icons.verified_outlined, orders['paid']),
      ('Выручка', Icons.payments_outlined, orders['revenue']),
    ];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF173B42), Color(0xFF17243A), Color(0xFF211F3D)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _accent.withValues(alpha: .18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Expanded(
                    child: Text('ОПЕРАЦИОННЫЙ ЦЕНТР',
                      style: TextStyle(color: _accent, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900)),
                  ),
                  IconButton(
                    onPressed: _loading ? null : _load,
                    tooltip: 'Обновить',
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .08)),
                  ),
                ]),
                const SizedBox(height: 6),
                const Text('AlphaVPN Control', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                  apiConnected
                      ? 'Показатели получены из административного API.'
                      : _error != null
                          ? 'Нет соединения с API. Проверьте сеть и повторите.'
                          : 'Подключение к административному API…',
                  style: const TextStyle(color: Color(0xFFB7C7D9), height: 1.4),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Icon(
                    apiConnected ? Icons.shield_outlined : Icons.warning_amber_rounded,
                    size: 15,
                    color: apiConnected ? _accent : const Color(0xFFFFB36B),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    apiConnected ? 'API НА СВЯЗИ' : _error != null ? 'НЕТ СОЕДИНЕНИЯ' : 'ПОДКЛЮЧЕНИЕ',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w900,
                      color: apiConnected ? _accent : const Color(0xFFFFB36B),
                    ),
                  ),
                ]),
                if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  ErrorBanner(message: _error!, onRetry: _load),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            final cross = w >= 720 ? 4 : w >= 420 ? 2 : 1;
            return GridView.count(
              crossAxisCount: cross,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: cross == 1 ? 2.6 : 1.35,
              children: [
                for (final card in cards)
                  _StatCard(
                    title: card.$1,
                    icon: card.$2,
                    value: '${card.$3 ?? '—'}',
                  ),
              ],
            );
          }),
          const SizedBox(height: 18),
          const Text('Оплата', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: paidRatio.toDouble(),
              minHeight: 10,
              backgroundColor: _panel2,
              color: _accent,
            ),
          ),
          const SizedBox(height: 6),
          Text('${(paidRatio * 100).round()}% оплаченных заказов',
              style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 18),
          const Text('Быстрые действия', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          _QuickAction(
            icon: Icons.people_alt_outlined,
            title: 'Клиенты',
            subtitle: 'Поиск и управление',
            onTap: () => widget.onNavigate(1),
          ),
          const SizedBox(height: 8),
          _QuickAction(
            icon: Icons.vpn_key_outlined,
            title: 'Подписки',
            subtitle: 'Сроки и лимиты',
            onTap: () => widget.onNavigate(2),
          ),
          const SizedBox(height: 8),
          _QuickAction(
            icon: Icons.support_agent,
            title: 'Поддержка',
            subtitle: 'Обращения',
            onTap: () => widget.onNavigate(5),
          ),
          const SizedBox(height: 18),
          const Text('Последние заказы', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            const Text('Нет недавних заказов', style: TextStyle(color: _muted))
          else
            ...recent.take(8).whereType<Map>().map((raw) {
              final row = Map<String, dynamic>.from(raw);
              final id = row['id']?.toString() ?? '—';
              final email = row['email']?.toString() ?? '';
              final status = row['status']?.toString() ?? '—';
              final amount = row['amount']?.toString() ?? row['sum']?.toString() ?? '';
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text('Заказ #$id'),
                  subtitle: Text(email.isEmpty ? 'Статус: $status' : '$email · $status'),
                  trailing: Text(amount),
                ),
              );
            }),
        ],
      ),
    );
  }
}
