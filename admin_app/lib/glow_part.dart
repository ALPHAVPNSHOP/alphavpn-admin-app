part of 'main.dart';

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        Positioned(
          top: -150,
          right: -120,
          child: Container(
            width: 360,
            height: 360,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_accentBlue.withValues(alpha: .11), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -180,
          left: -150,
          child: Container(
            width: 420,
            height: 420,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_accent.withValues(alpha: .075), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          top: 220,
          left: -190,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_accentViolet.withValues(alpha: .055), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
