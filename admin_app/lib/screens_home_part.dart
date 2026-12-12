part of 'main.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({required this.token, required this.onLogout, super.key});
  final String token;
  final Future<void> Function() onLogout;

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _index = 0;
  final Map<String, String> _sectionQueries = <String, String>{};
  static const _sections = [
    AdminSection('Обзор', Icons.grid_view_rounded, 'overview'),
    AdminSection('Пользователи', Icons.people_alt_outlined, 'users'),
    AdminSection('Подписки', Icons.card_membership_outlined, 'subscriptions'),
    AdminSection('Платежи', Icons.payments_outlined, 'payments'),
    AdminSection('VPN-серверы', Icons.dns_outlined, 'servers'),
    AdminSection('Поддержка', Icons.support_agent, 'support'),
    AdminSection('Уведомления', Icons.notifications_none, 'notifications'),
    AdminSection('Журнал действий', Icons.receipt_long_outlined, 'audit'),
    AdminSection('Настройки приложения', Icons.tune, 'settings'),
  ];

  int get _mobileSelectedIndex {
    if (_index == 0) return 0;
    if (_index == 1) return 1;
    if (_index == 2) return 2;
    if (_index == 4) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final section = _sections[_index];
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_accent, Color(0xFF75A7FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(color: _accent.withValues(alpha: .18), blurRadius: 18, spreadRadius: 1),
                ],
              ),
              child: const Icon(Icons.shield_rounded, color: Color(0xFF07130F), size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ALPHA VPN', style: TextStyle(
                    fontSize: 10, letterSpacing: 2.2, color: _accent, fontWeight: FontWeight.w900,
                  )),
                  Text(section.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Выйти из панели',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: Text(
          'Модуль «${section.title}» — полная версия screens_home подключается следующим коммитом.',
          textAlign: TextAlign.center,
        ),
      ),
      bottomNavigationBar: !wide
          ? NavigationBar(
              height: 70,
              selectedIndex: _mobileSelectedIndex,
              onDestinationSelected: (value) {
                if (value == 4) {
                  setState(() => _index = 3);
                } else {
                  const indexes = [0, 1, 2, 4];
                  setState(() => _index = indexes[value]);
                }
              },
              destinations: const [
                NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Обзор'),
                NavigationDestination(icon: Icon(Icons.people_alt_outlined), selectedIcon: Icon(Icons.people_alt), label: 'Клиенты'),
                NavigationDestination(icon: Icon(Icons.vpn_key_outlined), selectedIcon: Icon(Icons.vpn_key), label: 'Подписки'),
                NavigationDestination(icon: Icon(Icons.dns_outlined), selectedIcon: Icon(Icons.dns), label: 'Узлы'),
                NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Ещё'),
              ],
            )
          : null,
    );
  }
}
