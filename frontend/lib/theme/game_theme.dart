import 'package:flutter/material.dart';
import 'package:guess_game/theme/app_theme_controller.dart';

/// Shared Playora colors. Surfaces and accents follow the active theme.
class GameColors {
  static GamePalette get _p => AppThemeController.instance.palette;

  static Color get voidBg => _p.voidBg;
  static Color get deep => _p.deep;
  static Color get panel => _p.panel;
  static Color get panelSolid => _p.panelSolid;
  static Color get panelBorder => _p.panelBorder;
  static Color get text => _p.text;
  static Color get mute => _p.mute;
  static Color get inputFill => _p.inputFill;

  /// Always-light ink for fixed dark surfaces (tip bubbles, cricket ground, etc.).
  static const onDark = Color(0xFFF4F7FF);
  static const muteOnDark = Color(0xFFC5D6B5);

  /// Neon accents (cosmic theme / seed catalogs).
  static const cyanNeon = Color(0xFF33F0FF);
  static const magentaNeon = Color(0xFFFF3CAC);
  static const violetNeon = Color(0xFF8B5CFF);
  static const goldNeon = Color(0xFFFFD166);
  static const limeNeon = Color(0xFF7CFF6B);
  static const coralNeon = Color(0xFFFF5D73);

  /// High-contrast accents for white theme.
  static const _lightCyan = Color(0xFF0E7490);
  static const _lightMagenta = Color(0xFFBE185D);
  static const _lightViolet = Color(0xFF6D28D9);
  static const _lightGold = Color(0xFFA16207);
  static const _lightLime = Color(0xFF15803D);
  static const _lightCoral = Color(0xFFE11D48);

  static bool get _light => AppThemeController.instance.isLight;

  static Color get cyan => _light ? _lightCyan : cyanNeon;
  static Color get magenta => _light ? _lightMagenta : magentaNeon;
  static Color get violet => _light ? _lightViolet : violetNeon;
  static Color get gold => _light ? _lightGold : goldNeon;
  static Color get lime => _light ? _lightLime : limeNeon;
  static Color get coral => _light ? _lightCoral : coralNeon;

  /// Map a stored/seed accent (often neon) to a readable on-surface color.
  static Color readable(Color accent) {
    if (!_light) return accent;
    final hsl = HSLColor.fromColor(accent);
    if (hsl.lightness <= 0.42) return accent;
    final value = accent.value & 0x00FFFFFF;
    if (value == 0x0033F0FF) return _lightCyan;
    if (value == 0x00FF3CAC) return _lightMagenta;
    if (value == 0x008B5CFF) return _lightViolet;
    if (value == 0x00FFD166) return _lightGold;
    if (value == 0x007CFF6B) return _lightLime;
    if (value == 0x00FF5D73) return _lightCoral;
    return hsl
        .withLightness(hsl.lightness.clamp(0.22, 0.38))
        .withSaturation(hsl.saturation.clamp(0.45, 0.85))
        .toColor();
  }

  /// Bright accent for fixed dark chrome (tip bubbles, cricket ground).
  static Color onDarkAccent(Color? accent) {
    if (accent == null) return goldNeon;
    final value = accent.value & 0x00FFFFFF;
    if (value == 0x000E7490 || value == 0x0033F0FF) return cyanNeon;
    if (value == 0x00BE185D || value == 0x00FF3CAC) return magentaNeon;
    if (value == 0x006D28D9 || value == 0x008B5CFF) return violetNeon;
    if (value == 0x00A16207 || value == 0x00FFD166) return goldNeon;
    if (value == 0x0015803D || value == 0x007CFF6B) return limeNeon;
    if (value == 0x00E11D48 || value == 0x00FF5D73) return coralNeon;
    final hsl = HSLColor.fromColor(accent);
    if (hsl.lightness >= 0.55) return accent;
    return hsl.withLightness(0.62).withSaturation(hsl.saturation.clamp(0.55, 0.9)).toColor();
  }
}

class FadeScaleRoute<T> extends PageRouteBuilder<T> {
  FadeScaleRoute({required Widget page})
      : super(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 280),
          transitionsBuilder: (_, animation, __, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
                child: child,
              ),
            );
          },
        );
}

BoxDecoration panelDecoration({Color? border, Color? glow}) {
  final edge =
      border == null ? GameColors.panelBorder : GameColors.readable(border);
  final aura = glow == null ? GameColors.violet : GameColors.readable(glow);
  return BoxDecoration(
    color: GameColors.panel,
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: edge, width: 1.4),
    boxShadow: [
      BoxShadow(
        color: aura.withOpacity(0.14),
        blurRadius: 28,
        spreadRadius: 1,
      ),
    ],
  );
}

TextStyle hudLabelStyle({double size = 11, Color? color}) {
  return TextStyle(
    color: color == null ? GameColors.mute : GameColors.readable(color),
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.4,
  );
}
