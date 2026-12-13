import 'package:flutter/material.dart';

import '../../shared/widgets/brand.dart';
import '../../services/auth_service.dart';
import '../../state/brick_scope.dart';
import '../../state/brick_state.dart';
import '../../theme/brick_theme.dart';
import '../habits/home_screen.dart';
import 'intro_screen.dart';
import 'onboarding_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  static const routeName = '/';

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _didAutoRoute = false;

  Future<void> _continueLocally(BuildContext context) async {
    final state = BrickScope.read(context);
    await state.continueWithLocalProfile();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacementNamed(_entryRoute(state));
  }

  Future<void> _startNewLocalAccount(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Make a new local account?'),
          content: const Text(
            'This will delete the local bricks, history, widgets, and settings '
            'on this phone. To keep them, cancel and continue with your saved account.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BrickColors.danger,
                foregroundColor: BrickColors.surface,
              ),
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _makeNewLocalAccount();
              },
              child: const Text('Make New Account'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _makeNewLocalAccount() async {
    if (!mounted) return;
    final state = BrickScope.read(this.context);
    await state.startNewLocalAccount();
    if (!mounted) return;
    Navigator.of(this.context).pushReplacementNamed(_entryRoute(state));
  }

  Future<void> _continueWithGoogle(BuildContext context) async {
    final state = BrickScope.read(context);
    final result = await state.signInWithGoogle();
    if (!context.mounted) return;

    if (result.status == AuthResultStatus.success) {
      Navigator.of(context).pushReplacementNamed(_entryRoute(state));
      return;
    }

    final message = switch (result.status) {
      AuthResultStatus.cancelled => 'Google sign-in cancelled.',
      AuthResultStatus.unavailable =>
        result.message ?? 'Firebase is not configured yet.',
      AuthResultStatus.error => result.message ?? 'Google sign-in failed.',
      AuthResultStatus.success => 'Google account connected.',
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _continueWithApple(BuildContext context) async {
    final state = BrickScope.read(context);
    final result = await state.signInWithApple();
    if (!context.mounted) return;

    if (result.status == AuthResultStatus.success) {
      Navigator.of(context).pushReplacementNamed(_entryRoute(state));
      return;
    }

    final message = switch (result.status) {
      AuthResultStatus.cancelled => 'Apple sign-in cancelled.',
      AuthResultStatus.unavailable =>
        result.message ?? 'Apple sign-in is not configured yet.',
      AuthResultStatus.error => result.message ?? 'Apple sign-in failed.',
      AuthResultStatus.success => 'Apple account connected.',
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _entryRoute(BrickState state) {
    if (state.shouldShowOnboarding) return OnboardingScreen.routeName;
    if (state.shouldShowIntro) return IntroScreen.routeName;
    return HomeScreen.routeName;
  }

  void _autoRouteExistingSession(BrickState state) {
    if (_didAutoRoute ||
        !state.isLoaded ||
        state.shouldShowOnboarding ||
        state.appSettings.showAuthOnLaunch) {
      return;
    }
    _didAutoRoute = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(_entryRoute(state));
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    _autoRouteExistingSession(state);
    final canResumeLocalSession = state.isLoaded && state.canResumeLocalSession;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 42, 26, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 66,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    const BrickLogo(size: 146),
                    const SizedBox(height: 30),
                    Text(
                      'Brick',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: 78,
                        height: .95,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text.rich(
                      const TextSpan(
                        text: 'Build your ',
                        children: [
                          TextSpan(
                            text: 'future self',
                            style: TextStyle(color: BrickColors.softBlue),
                          ),
                          TextSpan(text: '.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: BrickColors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 38),
                    Container(
                      width: 54,
                      height: 2,
                      decoration: BoxDecoration(
                        color: BrickColors.sage,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _WelcomeFeature(
                            icon: Icons.view_module_rounded,
                            title: 'Organize',
                            body: '',
                            // body: 'Focus on what matters most.',
                          ),
                        ),
                        SizedBox(width: 18),
                        Expanded(
                          child: _WelcomeFeature.logo(
                            title: 'Build',
                            body: '',
                            // body: 'Build a streak. Build momentum.',
                          ),
                        ),
                        SizedBox(width: 18),
                        Expanded(
                          child: _WelcomeFeature(
                            icon: Icons.flag_rounded,
                            title: 'Accomplish',
                            body: '',
                            // body: 'Serve the you across time.',
                          ),
                        ),
                      ],
                    ),
                    // SizedBox(height: constraints.maxHeight < 760 ? 38 : 74),
                    if (canResumeLocalSession) ...[
                      _WelcomeFilledButton(
                        icon: Icons.account_circle_rounded,
                        label: 'Continue as ${state.displayName}',
                        onPressed: () => _continueLocally(context),
                      ),
                      const SizedBox(height: 14),
                      _WelcomeOutlinedButton(
                        icon: Icons.person_add_alt_1_rounded,
                        label: 'Make new local account',
                        onPressed: () => _startNewLocalAccount(context),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Continue with your saved account to keep your local bricks. '
                        'Signing in with Google or Apple can replace them with the cloud account’s bricks.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      _WelcomeOutlinedButton(
                        icon: Icons.g_mobiledata_rounded,
                        label: 'Continue with Google',
                        onPressed: () => _continueWithGoogle(context),
                      ),
                      const SizedBox(height: 14),
                      _WelcomeOutlinedButton(
                        icon: Icons.apple,
                        label: 'Continue with Apple',
                        onPressed: () => _continueWithApple(context),
                      ),
                    ] else ...[
                      _WelcomeFilledButton(
                        icon: Icons.g_mobiledata_rounded,
                        label: 'Continue with Google',
                        onPressed: state.isLoaded
                            ? () => _continueWithGoogle(context)
                            : () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Brick is loading.'),
                                  ),
                                );
                              },
                      ),
                      const SizedBox(height: 14),
                      _WelcomeOutlinedButton(
                        icon: Icons.apple,
                        label: 'Continue with Apple',
                        onPressed: state.isLoaded
                            ? () => _continueWithApple(context)
                            : () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Brick is loading.'),
                                  ),
                                );
                              },
                      ),
                      const SizedBox(height: 14),
                      // _WelcomeOutlinedButton(
                      //   icon: Icons.mail_outline_rounded,
                      //   label: 'Continue with email',
                      //   onPressed: () {
                      //     ScaffoldMessenger.of(context).showSnackBar(
                      //       const SnackBar(
                      //         content: Text('Email sign-in is coming later.'),
                      //       ),
                      //     );
                      //   },
                      // ),
                      const SizedBox(height: 18),
                      TextButton(
                        onPressed: state.isLoaded
                            ? () => _continueLocally(context)
                            : null,
                        child: Text(
                          state.isLoaded ? 'Sign in later' : 'Loading...',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: BrickColors.softBlue),
                        ),
                      ),
                    ],
                    const SizedBox(height: 34),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                            color: BrickColors.muted,
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text.rich(
                      TextSpan(
                        text: 'By continuing, you agree to our\n',
                        children: const [
                          TextSpan(
                            text: 'Terms of Service',
                            style: TextStyle(color: BrickColors.softBlue),
                          ),
                          TextSpan(text: ' and '),
                          TextSpan(
                            text: 'Privacy Policy.',
                            style: TextStyle(color: BrickColors.softBlue),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeFeature extends StatelessWidget {
  const _WelcomeFeature({
    required this.icon,
    required this.title,
    required this.body,
  }) : useLogo = false;

  const _WelcomeFeature.logo({required this.title, required this.body})
    : icon = Icons.layers_rounded,
      useLogo = true;

  final IconData icon;
  final String title;
  final String body;
  final bool useLogo;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 86,
          height: 86,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: BrickColors.softSage.withValues(alpha: .72),
            shape: BoxShape.circle,
          ),
          child: useLogo
              ? const BrickLogo(size: 48)
              : Icon(icon, color: BrickColors.sage, size: 42),
        ),
        const SizedBox(height: 22),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(
          body,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: BrickColors.muted,
            height: 1.28,
          ),
        ),
      ],
    );
  }
}

class _WelcomeFilledButton extends StatelessWidget {
  const _WelcomeFilledButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: BrickColors.sage,
          foregroundColor: BrickColors.surface,
          elevation: 4,
          shadowColor: Colors.black.withValues(alpha: .16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: BrickColors.surface,
            fontWeight: FontWeight.w700,
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 28),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class _WelcomeOutlinedButton extends StatelessWidget {
  const _WelcomeOutlinedButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: BrickColors.charcoal,
          side: const BorderSide(color: BrickColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 24),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
