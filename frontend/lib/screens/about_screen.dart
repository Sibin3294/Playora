import 'package:flutter/material.dart';
import 'package:guess_game/branding/app_brand.dart';
import 'package:guess_game/legal/app_legal.dart';
import 'package:guess_game/theme/game_theme.dart';
import 'package:guess_game/widgets/game_background.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  static Route<void> route() => FadeScaleRoute(page: const AboutScreen());

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      setState(() => _info = info);
    });
  }

  @override
  Widget build(BuildContext context) {
    final version = _info == null
        ? '…'
        : '${_info!.version} (${_info!.buildNumber})';

    return GameBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: GameColors.text,
          elevation: 0,
          title: Text('ABOUT', style: hudLabelStyle(size: 12)),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: panelDecoration(glow: GameColors.violet),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppBrand.name.toUpperCase(),
                    style: hudLabelStyle(color: GameColors.readable(GameColors.cyan), size: 14),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppBrand.tagline,
                    style: TextStyle(
                      color: GameColors.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _MetaRow(label: 'Version', value: version),
                  _MetaRow(label: 'Package', value: AppLegal.playStoreId),
                  _MetaRow(label: 'Support', value: AppLegal.supportEmail),
                  const Spacer(),
                  Text(
                    AppLegal.copyright,
                    style: TextStyle(color: GameColors.mute, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label.toUpperCase(),
              style: hudLabelStyle(size: 10, color: GameColors.mute),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: GameColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
