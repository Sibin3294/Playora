import 'package:flutter/material.dart';
import 'package:guess_game/api/game_api.dart';
import 'package:guess_game/api/game_session.dart';
import 'package:guess_game/branding/app_brand.dart';
import 'package:guess_game/legal/app_legal.dart';
import 'package:guess_game/legal/privacy_policy_text.dart';
import 'package:guess_game/legal/terms_of_service_text.dart';
import 'package:guess_game/screens/about_screen.dart';
import 'package:guess_game/screens/history_screen.dart';
import 'package:guess_game/screens/legal_document_screen.dart';
import 'package:guess_game/screens/login_screen.dart';
import 'package:guess_game/screens/profile_screen.dart';
import 'package:guess_game/theme/app_theme_controller.dart';
import 'package:guess_game/theme/game_theme.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class HubDrawer extends StatefulWidget {
  const HubDrawer({super.key});

  @override
  State<HubDrawer> createState() => _HubDrawerState();
}

class _HubDrawerState extends State<HubDrawer> {
  String _versionLabel = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      setState(() => _versionLabel = 'v${info.version} (${info.buildNumber})');
    });
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open link.')),
      );
    }
  }

  Future<void> _contactSupport() async {
    final ok = await launchUrl(AppLegal.supportMailto);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Email us at ${AppLegal.supportEmail}')),
      );
    }
  }

  Future<void> _signOut() async {
    Navigator.of(context).pop();
    final session = GameSession.instance;
    if (session.isLoggedIn || session.ready) {
      await session.logout();
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      FadeScaleRoute(page: const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _deleteAccount() async {
    Navigator.of(context).pop();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: GameColors.panelSolid,
          title: const Text('Delete account?'),
          content: Text(
            'This permanently deletes your Playora account, progress, and hunt history from our servers. This cannot be undone.',
            style: TextStyle(color: GameColors.mute, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Delete',
                style: TextStyle(color: GameColors.readable(GameColors.coral)),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    try {
      await GameSession.instance.deleteAccount();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        FadeScaleRoute(page: const LoginScreen()),
        (_) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete account right now.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: GameColors.deep,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            GameSession.instance,
            AppThemeController.instance,
          ]),
          builder: (context, _) {
            final session = GameSession.instance;
            final theme = AppThemeController.instance;
            final subtitle = session.isLoggedIn
                ? (session.email ?? session.name ?? 'Signed in')
                : (session.offline ? 'Guest · offline' : 'Guest session');

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppBrand.name.toUpperCase(),
                        style: hudLabelStyle(color: GameColors.readable(GameColors.cyan), size: 13),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        session.isLoggedIn
                            ? (session.name?.toUpperCase() ?? 'PLAYER')
                            : 'GUEST',
                        style: TextStyle(
                          color: GameColors.text,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: GameColors.mute,
                          fontSize: 13,
                        ),
                      ),
                      if (_versionLabel.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          _versionLabel,
                          style: hudLabelStyle(size: 10, color: GameColors.mute),
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(color: GameColors.panelBorder),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      _item(
                        icon: Icons.person_outline_rounded,
                        label: 'Profile',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.of(context).push(ProfileScreen.route());
                        },
                      ),
                      _item(
                        icon: Icons.history_rounded,
                        label: 'Campaign history',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.of(context).push(HistoryScreen.route());
                        },
                      ),
                      if (!session.isLoggedIn)
                        _item(
                          icon: Icons.login_rounded,
                          label: 'Sign in / Create account',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.of(context).pushAndRemoveUntil(
                              FadeScaleRoute(page: const LoginScreen()),
                              (_) => false,
                            );
                          },
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                        child: Text(
                          'APPEARANCE',
                          style: TextStyle(
                            color: GameColors.mute,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ),
                      SwitchListTile(
                        secondary: Icon(
                          theme.isLight
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          color: GameColors.text,
                        ),
                        title: Text(
                          'White theme',
                          style: TextStyle(
                            color: GameColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          theme.isLight ? 'On' : 'Off · Cosmic default',
                          style: TextStyle(
                            color: GameColors.mute,
                            fontSize: 12,
                          ),
                        ),
                        value: theme.isLight,
                        activeColor: GameColors.text,
                        onChanged: (_) => theme.toggleLight(),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                        child: Text(
                          'SUPPORT & LEGAL',
                          style: TextStyle(
                            color: GameColors.mute,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ),
                      _item(
                        icon: Icons.privacy_tip_outlined,
                        label: 'Privacy policy',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.of(context).push(
                            LegalDocumentScreen.privacy(body: privacyPolicyText),
                          );
                        },
                      ),
                      _item(
                        icon: Icons.description_outlined,
                        label: 'Terms of service',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.of(context).push(
                            LegalDocumentScreen.terms(body: termsOfServiceText),
                          );
                        },
                      ),
                      _item(
                        icon: Icons.mail_outline_rounded,
                        label: 'Contact support',
                        onTap: () {
                          Navigator.pop(context);
                          _contactSupport();
                        },
                      ),
                      _item(
                        icon: Icons.star_outline_rounded,
                        label: 'Rate Playora',
                        onTap: () {
                          Navigator.pop(context);
                          _openUrl(AppLegal.playStoreUrl);
                        },
                      ),
                      _item(
                        icon: Icons.info_outline_rounded,
                        label: 'About',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.of(context).push(AboutScreen.route());
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                        child: Text(
                          'ACCOUNT',
                          style: TextStyle(
                            color: GameColors.mute,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ),
                      _item(
                        icon: Icons.logout_rounded,
                        label: session.isLoggedIn ? 'Log out' : 'Leave session',
                        onTap: _signOut,
                      ),
                      if (session.isLoggedIn)
                        _item(
                          icon: Icons.delete_forever_outlined,
                          label: 'Delete account',
                          danger: true,
                          onTap: _deleteAccount,
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _item({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final color = danger ? GameColors.coral : GameColors.text;
    return ListTile(
      leading: Icon(icon, color: danger ? GameColors.coral : GameColors.text),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
      onTap: onTap,
    );
  }
}
