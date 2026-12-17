import 'package:flutter/material.dart';
import 'package:guess_game/theme/game_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 120,
    this.showGlow = true,
  });

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    // SizedBox + Center keeps a square mark even inside stretch Columns.
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: showGlow
                ? [
                    BoxShadow(
                      color: GameColors.readable(GameColors.cyan)
                          .withOpacity(0.35),
                      blurRadius: size * 0.28,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: GameColors.readable(GameColors.magenta)
                          .withOpacity(0.22),
                      blurRadius: size * 0.36,
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.28),
            child: Image.asset(
              'assets/branding/playora_icon.png',
              width: size,
              height: size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => ColoredBox(
                color: GameColors.deep,
                child: Center(
                  child: Text(
                    'P',
                    style: TextStyle(
                      color: GameColors.readable(GameColors.cyan),
                      fontSize: size * 0.42,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
