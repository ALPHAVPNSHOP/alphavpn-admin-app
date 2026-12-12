part of 'main.dart';

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow();
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF04070E), Color(0xFF07101C), Color(0xFF0A0E1A)],
        ),
      ),
      child: Stack(children: [
        Positioned(top: -160, right: -100, child: _blob(380, _accent2.withValues(alpha: .12))),
        Positioned(bottom: -200, left: -140, child: _blob(440, _accent.withValues(alpha: .08))),
        Positioned(top: 240, left: -180, child: _blob(320, _accent3.withValues(alpha: .06))),
      ]),
    ),
  );

  Widget _blob(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [color, Colors.transparent])),
  );
}
