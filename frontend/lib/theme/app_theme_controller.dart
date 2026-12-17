import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode {
  cosmic,
  light,
}

class GamePalette {
  const GamePalette({
    required this.voidBg,
    required this.deep,
    required this.panel,
    required this.panelSolid,
    required this.panelBorder,
    required this.text,
    required this.mute,
    required this.inputFill,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottomFade,
    required this.starOpacity,
  });

  final Color voidBg;
  final Color deep;
  final Color panel;
  final Color panelSolid;
  final Color panelBorder;
  final Color text;
  final Color mute;
  final Color inputFill;
  final Color bgTop;
  final Color bgMid;
  final Color bgBottomFade;
  final double starOpacity;
}

/// Cosmic night look — current Playora default.
const cosmicPalette = GamePalette(
  voidBg: Color(0xFF050713),
  deep: Color(0xFF0B1024),
  panel: Color(0xCC141A33),
  panelSolid: Color(0xFF141A33),
  panelBorder: Color(0xFF33407A),
  text: Color(0xFFF4F7FF),
  mute: Color(0xFF9AA3C7),
  inputFill: Color(0xFF10182E),
  bgTop: Color(0xFF2A1258),
  bgMid: Color(0xFF0C1230),
  bgBottomFade: Color(0x66050713),
  starOpacity: 1,
);

/// Clean daylight look — stronger mute/ink for white surfaces.
const lightPalette = GamePalette(
  voidBg: Color(0xFFF4F7FC),
  deep: Color(0xFFE8EEF8),
  panel: Color(0xF2FFFFFF),
  panelSolid: Color(0xFFFFFFFF),
  panelBorder: Color(0xFFB7C3DC),
  text: Color(0xFF121826),
  mute: Color(0xFF3F4B66),
  inputFill: Color(0xFFE7EDF8),
  bgTop: Color(0xFFD9E8FF),
  bgMid: Color(0xFFEEF3FB),
  bgBottomFade: Color(0x66F4F7FC),
  starOpacity: 0.18,
);

class AppThemeController extends ChangeNotifier {
  AppThemeController._();

  static final AppThemeController instance = AppThemeController._();

  static const _prefsKey = 'playora_theme_mode_v1';

  AppThemeMode _mode = AppThemeMode.cosmic;
  bool loaded = false;

  AppThemeMode get mode => _mode;
  bool get isLight => _mode == AppThemeMode.light;
  GamePalette get palette =>
      _mode == AppThemeMode.light ? lightPalette : cosmicPalette;

  Future<void> ensureLoaded() async {
    if (loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == AppThemeMode.light.name) {
      _mode = AppThemeMode.light;
    } else {
      _mode = AppThemeMode.cosmic;
    }
    loaded = true;
    notifyListeners();
  }

  void setMode(AppThemeMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(_prefsKey, mode.name);
    });
  }

  void toggleLight() {
    setMode(isLight ? AppThemeMode.cosmic : AppThemeMode.light);
  }
}
