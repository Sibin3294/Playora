import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:guess_game/branding/app_brand.dart';
import 'package:guess_game/screens/splash_screen.dart';
import 'package:guess_game/theme/app_theme_controller.dart';
import 'package:guess_game/theme/game_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();
  await AppThemeController.instance.ensureLoaded();
  _applySystemUi(AppThemeController.instance.isLight);
  runApp(const GuessGameApp());
}

void _applySystemUi(bool light) {
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: light ? Brightness.dark : Brightness.light,
      systemNavigationBarColor:
          light ? lightPalette.voidBg : cosmicPalette.voidBg,
      systemNavigationBarIconBrightness:
          light ? Brightness.dark : Brightness.light,
    ),
  );
}

ThemeData _playoraTheme(bool light) {
  return ThemeData(
    useMaterial3: true,
    brightness: light ? Brightness.light : Brightness.dark,
    scaffoldBackgroundColor: GameColors.voidBg,
    colorScheme: light
        ? ColorScheme.light(
            primary: GameColors.cyan,
            secondary: GameColors.magenta,
            surface: const Color(0xFFFFFFFF),
          )
        : ColorScheme.dark(
            primary: GameColors.cyan,
            secondary: GameColors.magenta,
            surface: const Color(0xFF0B1024),
          ),
    fontFamily: 'Roboto',
  );
}

class GuessGameApp extends StatelessWidget {
  const GuessGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppBrand.name,
      debugShowCheckedModeBanner: false,
      theme: _playoraTheme(AppThemeController.instance.isLight),
      builder: (context, child) {
        return _ThemeRebuildHost(
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}

/// Rebuilds the whole navigator subtree as soon as theme changes.
///
/// Screens read [GameColors] from a singleton (not [Theme.of]), so a normal
/// [ListenableBuilder] around [MaterialApp.builder]'s child would leave the
/// route tree unchanged. Walking elements and marking them dirty forces an
/// instant visual switch without remounting routes.
class _ThemeRebuildHost extends StatefulWidget {
  const _ThemeRebuildHost({required this.child});

  final Widget child;

  @override
  State<_ThemeRebuildHost> createState() => _ThemeRebuildHostState();
}

class _ThemeRebuildHostState extends State<_ThemeRebuildHost> {
  @override
  void initState() {
    super.initState();
    AppThemeController.instance.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    AppThemeController.instance.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (!mounted) return;
    _applySystemUi(AppThemeController.instance.isLight);
    final root = context as Element;
    void walk(Element element) {
      element.markNeedsBuild();
      element.visitChildren(walk);
    }

    walk(root);
  }

  @override
  Widget build(BuildContext context) {
    final light = AppThemeController.instance.isLight;
    return Theme(
      data: _playoraTheme(light),
      child: widget.child,
    );
  }
}
