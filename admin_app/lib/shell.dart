part of 'main.dart';

class CommandShell extends StatefulWidget {
  const CommandShell({required this.token, required this.onLogout, super.key});
  final String token;
  final Future<void> Function() onLogout;
  @override
  State<CommandShell> createState() => _CommandShellState();
}

class _CommandShellState extends State<CommandShell> {
  int _tab = 0;
  String? _uq, _sq, _oq;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashPage(token: widget.token, go: (i) => setState(() => _tab = i)),
      UsersPage(token: widget.token, q: _uq),
      SubsPage(token: widget.token, q: _sq),
      MoneyPage(token: widget.token, q: _oq),
      HelpPage(token: widget.token),
      MiscPage(token: widget.token, kind: 'servers'),
      MiscPage(token: widget.token, kind: 'notifications'),
      MiscPage(token: widget.token, kind: 'audit'),
      MiscPage(token: widget.token, kind: 'settings'),
    ];
    final titles = ['Dashboard', 'Users', 'Subs', 'Orders', 'Support', 'Nodes', 'Alerts', 'Audit', 'Config'];

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kHot, kLilac]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.bolt, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('ALPHA ADMIN', style: TextStyle(fontSize: 10, letterSpacing: 2, color: kHot, fontWeight: FontWeight.w900)),
                Text(titles[_tab], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ])),
              IconButton(onPressed: _search, icon: const Icon(Icons.search)),
              IconButton(onPressed: widget.onLogout, icon: const Icon(Icons.logout)),
            ]),
          ),
          Expanded(child: pages[_tab]),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: kSurface,
        indicatorColor: kNeon.withValues(alpha: .15),
        selectedIndex: _tab > 3 ? 4 : _tab,
        onDestinationSelected: (v) async {
          if (v == 4) {
            final i = await showModalBottomSheet<int>(
              context: context,
              backgroundColor: kSurface,
              builder: (c) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final e in {4: 'Support', 5: 'Nodes', 6: 'Alerts', 7: 'Audit', 8: 'Config'}.entries)
                    ListTile(title: Text(e.value), onTap: () => Navigator.pop(c, e.key)),
                ]),
              ),
            );
            if (i != null && mounted) setState(() => _tab = i);
          } else {
            setState(() => _tab = v);
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dash'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Users'),
          NavigationDestination(icon: Icon(Icons.key_outlined), selectedIcon: Icon(Icons.key), label: 'Subs'),
          NavigationDestination(icon: Icon(Icons.payments_outlined), selectedIcon: Icon(Icons.payments), label: 'Pay'),
          NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }

  Future<void> _search() async {
    final c = TextEditingController();
    final q = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        title: const Text('Поиск'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'email / id')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('OK')),
        ],
      ),
    );
    c.dispose();
    if (q == null || q.isEmpty || !mounted) return;
    setState(() {
      _tab = 1;
      _uq = q;
      _sq = q;
      _oq = q;
    });
  }
}
