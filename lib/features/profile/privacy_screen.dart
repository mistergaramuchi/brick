import 'package:flutter/material.dart';

import '../../shared/widgets/brick_components.dart';
import '../../theme/brick_theme.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const routeName = '/privacy';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 30),
          children: [
            Row(
              children: [
                AppIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    'Privacy',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            BrickCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Local first',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your bricks, placement history, reminders, profile settings, and widget choices are stored on this device. If you sign in with Google or Apple, Brick also saves your account data to Firestore so it can follow that account.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: BrickColors.muted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'No feeds',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Brick does not publish your progress, sell a social graph, or show your bricks to other users.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: BrickColors.muted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Account sign-in',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Google or Apple sign-in creates a private Brick account record. A new account starts clean; returning accounts load their saved bricks from Firestore.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: BrickColors.muted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Founders Wall',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'The Founders Wall shows only a supporter display name from Buy Me a Coffee. Anonymous supporters remain anonymous. Brick does not publish supporter email addresses, payment details, or notes.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: BrickColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
