import 'dart:math';

import 'package:flutter/material.dart';
import 'package:guess_game/theme/app_theme_controller.dart';
import 'package:guess_game/theme/game_theme.dart';

class GameBackground extends StatefulWidget {
  const GameBackground({super.key, required this.child});

  final Widget child;

  @override
  State<GameBackground> createState() => _GameBackgroundState();
}

class _GameBackgroundState extends State<GameBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Star> _stars;

  @override
  void initState() {
    super.initState();
    final random = Random(7);
    _stars = List.generate(70, (index) {
      return _Star(
        dx: random.nextDouble(),
        dy: random.nextDouble(),
        radius: 0.6 + random.nextDouble() * 1.7,
        phase: random.nextDouble() * pi * 2,
        speed: 0.6 + random.nextDouble() * 1.8,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppThemeController.instance.palette;
    return ColoredBox(
      color: GameColors.voidBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.65),
                radius: 1.15,
                colors: [
                  palette.bgTop,
                  palette.bgMid,
                  GameColors.voidBg,
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _StarfieldPainter(
                  stars: _stars,
                  t: _controller.value * 2 * pi,
                  opacityScale: palette.starOpacity,
                  starColor: AppThemeController.instance.isLight
                      ? const Color(0xFF3D5A80)
                      : Colors.white,
                ),
              );
            },
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  palette.bgBottomFade,
                ],
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Star {
  const _Star({
    required this.dx,
    required this.dy,
    required this.radius,
    required this.phase,
    required this.speed,
  });

  final double dx;
  final double dy;
  final double radius;
  final double phase;
  final double speed;
}

class _StarfieldPainter extends CustomPainter {
  const _StarfieldPainter({
    required this.stars,
    required this.t,
    required this.opacityScale,
    required this.starColor,
  });

  final List<_Star> stars;
  final double t;
  final double opacityScale;
  final Color starColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final star in stars) {
      final twinkle =
          0.35 + 0.65 * (0.5 + 0.5 * sin(t * star.speed + star.phase));
      paint.color = starColor.withOpacity(twinkle * opacityScale);
      canvas.drawCircle(
        Offset(star.dx * size.width, star.dy * size.height),
        star.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.opacityScale != opacityScale ||
      oldDelegate.starColor != starColor;
}
