import 'package:flutter/material.dart';
import 'package:guess_game/legal/app_legal.dart';
import 'package:guess_game/theme/game_theme.dart';
import 'package:guess_game/widgets/game_background.dart';
import 'package:url_launcher/url_launcher.dart';

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.body,
    this.externalUrl,
  });

  final String title;
  final String body;
  final String? externalUrl;

  static Route<void> privacy({required String body}) {
    return FadeScaleRoute(
      page: LegalDocumentScreen(
        title: 'Privacy Policy',
        body: body,
        externalUrl: AppLegal.privacyUrl,
      ),
    );
  }

  static Route<void> terms({required String body}) {
    return FadeScaleRoute(
      page: LegalDocumentScreen(
        title: 'Terms of Service',
        body: body,
        externalUrl: AppLegal.termsUrl,
      ),
    );
  }

  Future<void> _openExternal() async {
    final url = externalUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return GameBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: GameColors.text,
          elevation: 0,
          title: Text(title.toUpperCase(), style: hudLabelStyle(size: 12)),
          actions: [
            if (externalUrl != null)
              IconButton(
                tooltip: 'Open in browser',
                onPressed: _openExternal,
                icon: const Icon(Icons.open_in_new_rounded),
              ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: panelDecoration(glow: GameColors.cyan),
              child: Text(
                body.trim(),
                style: const TextStyle(
                  color: GameColors.text,
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
