import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets/brand.dart';
import '../../shared/widgets/brick_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import '../habits/first_habit_screen.dart';

class AboutBrickScreen extends StatelessWidget {
  const AboutBrickScreen({super.key});

  static const routeName = '/about-brick';
  static final _researchUri = Uri.parse(
    'https://onlinelibrary.wiley.com/doi/10.1002/ejsp.674',
  );

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          children: [
            Row(
              children: [
                AppIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 16),
                const BrickLockup(logoSize: 34),
              ],
            ),
            const SizedBox(height: 32),
            Text(
              'About Brick',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 22),
            const _BodyText(
              'Brick is free. I made it to help you achieve what you want in life.',
            ),
            const _BodyText(
              'Brick is a minimal habit tracker for the person you are becoming.',
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Text.rich(
                TextSpan(
                  text: 'Brick is built on one simple idea: ',
                  children: [
                    TextSpan(
                      text: 'you are what you do, every day.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: BrickColors.charcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: BrickColors.muted,
                  height: 1.5,
                ),
              ),
            ),
            const _ExampleBlock(
              question: 'Want to become a writer?',
              answer: 'Write every day.',
            ),
            const SizedBox(height: 12),
            const _ExampleBlock(
              question: 'Want to become athletic?',
              answer: 'Train every day.',
            ),
            const SizedBox(height: 24),
            const _BodyText(
              'Choose who you want to become. Then choose one clear habit that supports that identity. Each time you keep that promise, place a brick.',
            ),
            const _BodyText(
              'Your first 66 bricks build a foundation.[1] From there, keep building at your own pace.',
            ),
            const _BodyText(
              'Brick makes progress visible without turning your life into another dashboard.',
            ),
            const SizedBox(height: 8),
            Text(
              'With Brick, you can',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            const _FeatureItem(
              text: 'Build habits around identity—without endless task lists',
            ),
            const _FeatureItem(
              text: 'See every foundation and brick you have placed',
            ),
            const _FeatureItem(
              text: 'Follow milestones as the larger build takes shape',
            ),
            const _FeatureItem(
              text: 'Keep today’s promise visible with home-screen widgets',
            ),
            const _FeatureItem(text: 'Share milestones when they matter'),
            const _FeatureItem(
              text:
                  'Choose how Brick speaks to you: Steady, Sarcastic, or Drill',
            ),
            const _FeatureItem(
              text:
                  'Set reminders before one missed day becomes two—and control how many you receive',
            ),
            const SizedBox(height: 14),
            Text(
              'One brick today. Keep building.',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: BrickColors.sage,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 28),
            _ResearchCitation(onTap: () => _openResearch(context)),
            const SizedBox(height: 28),
            PrimaryBrickButton(
              label: state.canCreateBrick ? 'Create a brick' : 'Back',
              onPressed: () {
                if (state.canCreateBrick) {
                  Navigator.of(context).pushNamed(FirstHabitScreen.routeName);
                  return;
                }
                Navigator.of(context).maybePop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openResearch(BuildContext context) async {
    var launched = false;
    try {
      launched = await launchUrl(
        _researchUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }
    if (!context.mounted || launched) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('The research link could not be opened.')),
    );
  }
}

class _BodyText extends StatelessWidget {
  const _BodyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted, height: 1.5),
      ),
    );
  }
}

class _ExampleBlock extends StatelessWidget {
  const _ExampleBlock({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: BrickColors.softSage,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BrickColors.sage.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            answer,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: BrickColors.sage,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: BrickColors.sage,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: BrickColors.muted,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResearchCitation extends StatelessWidget {
  const _ResearchCitation({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: BrickColors.warmGray.withValues(alpha: .48),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BrickColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '[1] Brick’s 66-brick foundation is inspired by research from Phillippa Lally and colleagues at University College London. Participants took an average of 66 days to reach near-maximum automaticity, with substantial variation between individuals.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: BrickColors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'See:',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: BrickColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 3),
          Semantics(
            link: true,
            label: 'Open habit formation research',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        '“How are habits formed: Modelling habit formation in the real world,” European Journal of Social Psychology',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: BrickColors.sage,
                          height: 1.45,
                          decoration: TextDecoration.underline,
                          decorationColor: BrickColors.sage,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 17,
                      color: BrickColors.sage,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
