part of 'main.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({required this.child, this.padding = const EdgeInsets.all(16), this.onTap, super.key});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [_panel2.withValues(alpha: .95), _panel.withValues(alpha: .9)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: child,
    );
    if (onTap == null) return body;
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(20), child: body));
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {this.trailing, super.key});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: Row(children: [
      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: .2)),
      const Spacer(),
      if (trailing != null) trailing!,
    ]),
  );
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({required this.message, this.onRetry, super.key});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.all(14),
    child: Row(children: [
      const Icon(Icons.error_outline, color: _danger),
      const SizedBox(width: 10),
      Expanded(child: Text(message, style: const TextStyle(color: Color(0xFFFFB4BE), fontSize: 13))),
      if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Повтор')),
    ]),
  );
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({required this.icon, required this.title, this.subtitle, this.actionLabel, this.onAction, super.key});
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(children: [
      Icon(icon, size: 42, color: _muted),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      if (subtitle != null) ...[
        const SizedBox(height: 6),
        Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 13)),
      ],
      if (onAction != null && actionLabel != null) ...[
        const SizedBox(height: 14),
        FilledButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ]),
  );
}

class StatTile extends StatelessWidget {
  const StatTile({required this.label, required this.value, required this.icon, this.color = _accent, super.key});
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, color: color, size: 18),
        ),
        const Spacer(),
        Icon(Icons.north_east_rounded, size: 14, color: _muted.withValues(alpha: .7)),
      ]),
      const SizedBox(height: 14),
      FittedBox(
        fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
        child: Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.4)),
      ),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600)),
    ]),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.text, {this.ok = true, super.key});
  final String text;
  final bool ok;
  @override
  Widget build(BuildContext context) {
    final c = ok ? _ok : _warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.withValues(alpha: .35)),
      ),
      child: Text(text, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .8)),
    );
  }
}

void showSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: error ? const Color(0xFF4A1A24) : _panel2,
  ));
}

Future<bool> confirmDialog(BuildContext context, {required String title, String? body, String ok = 'OK'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: _panel,
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(ok)),
      ],
    ),
  );
  return r == true;
}
