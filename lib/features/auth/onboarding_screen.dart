import 'package:flutter/material.dart';

import '../../models/app_settings.dart';
import '../../models/user_profile.dart';
import '../../services/builder_voice_copy.dart';
import '../../shared/widgets/brick_components.dart';
import '../../shared/widgets/brand.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import '../habits/home_screen.dart';
import 'intro_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  static const routeName = '/onboarding';

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameController = TextEditingController();
  var _timeFormat = TimeFormatPreference.amPm;
  var _builderVoice = BuilderVoice.steady;
  var _didHydrate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didHydrate) return;
    final state = BrickScope.watch(context);
    _nameController.text = state.userProfile?.displayName ?? '';
    _timeFormat = state.appSettings.timeFormat;
    _builderVoice = state.appSettings.builderVoice;
    _didHydrate = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add your name first.')));
      return;
    }

    final state = BrickScope.read(context);
    await state.completeOnboarding(
      displayName: name,
      timeFormat: _timeFormat,
      builderVoice: _builderVoice,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      state.shouldShowIntro ? IntroScreen.routeName : HomeScreen.routeName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 30),
          children: [
            const Center(child: BrickLockup(centered: true, logoSize: 42)),
            const SizedBox(height: 44),
            Text(
              'Set up Brick',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 10),
            Text(
              'Choose how Brick should speak to you.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted),
            ),
            const SizedBox(height: 34),
            BrickCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Name', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.done,
                    maxLength: UserProfile.displayNameMaxLength,
                    decoration: const InputDecoration(
                      hintText: 'Your name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Time Format',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  SegmentedChoice(
                    selectedIndex: _timeFormat == TimeFormatPreference.amPm
                        ? 0
                        : 1,
                    onChanged: (index) {
                      setState(() {
                        _timeFormat = index == 0
                            ? TimeFormatPreference.amPm
                            : TimeFormatPreference.twentyFourHour;
                      });
                    },
                    options: const [
                      SegmentOption(label: 'AM/PM'),
                      SegmentOption(label: '24-hour'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Builder Voice',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  for (final voice in BuilderVoice.values) ...[
                    _BuilderVoiceOption(
                      voice: voice,
                      selected: _builderVoice == voice,
                      onTap: () => setState(() => _builderVoice = voice),
                    ),
                    if (voice != BuilderVoice.values.last)
                      const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            PrimaryBrickButton(label: 'Continue', onPressed: _continue),
          ],
        ),
      ),
    );
  }
}

class _BuilderVoiceOption extends StatelessWidget {
  const _BuilderVoiceOption({
    required this.voice,
    required this.selected,
    required this.onTap,
  });

  final BuilderVoice voice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? BrickColors.softSage
              : BrickColors.background.withValues(alpha: .7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? BrickColors.sage : BrickColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? BrickColors.sage : BrickColors.muted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    BuilderVoiceCopy.label(voice),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    BuilderVoiceCopy.description(voice),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: BrickColors.muted),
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
