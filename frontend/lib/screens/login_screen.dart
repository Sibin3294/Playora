import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_game/api/game_api.dart';
import 'package:guess_game/api/game_session.dart';
import 'package:guess_game/screens/hub_screen.dart';
import 'package:guess_game/theme/game_theme.dart';
import 'package:guess_game/widgets/brand_mark.dart';
import 'package:guess_game/widgets/game_background.dart';
import 'package:guess_game/widgets/neon_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  late final AnimationController _intro;

  bool _registerMode = false;
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..forward();
  }

  @override
  void dispose() {
    _intro.dispose();
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_registerMode) {
        await GameSession.instance.register(
          email: _email.text.trim(),
          password: _password.text,
          name: _name.text.trim(),
        );
      } else {
        await GameSession.instance.login(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        FadeScaleRoute(page: const HubScreen()),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not reach the hunt server.';
        _busy = false;
      });
    }
  }

  Future<void> _guest() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await GameSession.instance.continueAsGuest();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        FadeScaleRoute(page: const HubScreen()),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not start a guest session.';
        _busy = false;
      });
    }
  }

  void _setMode(bool register) {
    if (_registerMode == register || _busy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _registerMode = register;
      _error = null;
      _obscurePassword = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = GameColors.cyan;
    final fade = CurvedAnimation(parent: _intro, curve: Curves.easeOutCubic);
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(fade);

    return GameBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: FadeTransition(
                  opacity: fade,
                  child: SlideTransition(
                    position: slide,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const BrandMark(size: 88),
                        const SizedBox(height: 16),
                        Text(
                          'PLAYORA',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: GameColors.text,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3.2,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'MULTI-WORLD PLAY',
                          textAlign: TextAlign.center,
                          style: hudLabelStyle(color: accent, size: 11),
                        ),
                        const SizedBox(height: 22),
                        _ModeSwitch(
                          registerMode: _registerMode,
                          enabled: !_busy,
                          onChanged: _setMode,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          _registerMode
                              ? 'Create your hunter profile and sync progress across worlds.'
                              : 'Sign in to sync hunts, leagues, and card battles.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: GameColors.mute,
                            height: 1.45,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                          decoration: panelDecoration(
                            border: accent,
                            glow: accent,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: _registerMode
                                    ? Column(
                                        children: [
                                          _AuthField(
                                            controller: _name,
                                            label: 'DISPLAY NAME',
                                            hint: 'How rivals see you',
                                            icon: Icons.badge_outlined,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                          const SizedBox(height: 14),
                                        ],
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              _AuthField(
                                controller: _email,
                                label: 'EMAIL',
                                hint: 'you@email.com',
                                icon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                              ),
                              const SizedBox(height: 14),
                              _AuthField(
                                controller: _password,
                                label: 'PASSWORD',
                                hint: _registerMode
                                    ? 'At least 6 characters'
                                    : 'Your secret key',
                                icon: Icons.lock_outline_rounded,
                                obscure: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: [
                                  _registerMode
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                onSubmitted: (_) {
                                  if (!_busy) _submit();
                                },
                                suffix: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  onPressed: _busy
                                      ? null
                                      : () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: GameColors.mute,
                                  ),
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 14),
                                _ErrorBanner(message: _error!),
                              ],
                              const SizedBox(height: 18),
                              NeonButton(
                                label: _busy
                                    ? 'PLEASE WAIT'
                                    : (_registerMode
                                        ? 'CREATE ACCOUNT'
                                        : 'ENTER ARENA'),
                                color: _registerMode
                                    ? GameColors.gold
                                    : GameColors.cyan,
                                onPressed: _busy ? null : _submit,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const _GuestDivider(label: 'OR PLAY WITHOUT ACCOUNT'),
                        const SizedBox(height: 14),
                        NeonButton(
                          label: 'CONTINUE AS GUEST',
                          outlined: true,
                          color: GameColors.violet,
                          height: 50,
                          onPressed: _busy ? null : _guest,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Guest progress stays on this device.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: GameColors.mute.withOpacity(0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.registerMode,
    required this.enabled,
    required this.onChanged,
  });

  final bool registerMode;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: GameColors.inputFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GameColors.panelBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeChip(
              label: 'LOGIN',
              selected: !registerMode,
              accent: GameColors.cyan,
              enabled: enabled,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _ModeChip(
              label: 'CREATE ACCOUNT',
              selected: registerMode,
              accent: GameColors.gold,
              enabled: enabled,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: selected
            ? LinearGradient(
                colors: [
                  accent.withOpacity(0.95),
                  Color.lerp(accent, GameColors.violet, 0.35)!,
                ],
              )
            : null,
        boxShadow: selected
            ? [
                BoxShadow(
                  color: accent.withOpacity(0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected
                    ? const Color(0xFF071018)
                    : GameColors.mute,
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.suffix,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final focus = GameColors.cyan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: hudLabelStyle(size: 10)),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          onSubmitted: onSubmitted,
          style: TextStyle(
            color: GameColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          cursorColor: focus,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: GameColors.mute.withOpacity(0.75),
              fontWeight: FontWeight.w600,
            ),
            filled: true,
            fillColor: GameColors.inputFill,
            prefixIcon: Icon(icon, color: GameColors.mute, size: 20),
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: GameColors.panelBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: focus, width: 1.7),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final coral = GameColors.coral;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: coral.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: coral.withOpacity(0.55)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: coral, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: coral,
                fontWeight: FontWeight.w700,
                height: 1.3,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestDivider extends StatelessWidget {
  const _GuestDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(
        height: 1,
        color: GameColors.panelBorder.withOpacity(0.85),
      ),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: hudLabelStyle(color: GameColors.mute, size: 9),
          ),
        ),
        line,
      ],
    );
  }
}
