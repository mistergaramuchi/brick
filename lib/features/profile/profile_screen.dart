import 'package:flutter/material.dart';

import '../../models/app_settings.dart';
import '../../models/habit.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/builder_voice_copy.dart';
import '../../services/habit_visuals.dart';
import '../../shared/widgets/brick_components.dart';
import '../../shared/widgets/brand.dart';
import '../../state/brick_scope.dart';
import '../../state/brick_state.dart';
import '../../theme/brick_theme.dart';
import '../auth/welcome_screen.dart';
import 'about_brick_screen.dart';
import 'coffee_screen.dart';
import 'founders_wall_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_screen.dart';
import 'testing_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const routeName = '/profile';

  Future<void> _showProfileIconPicker(BuildContext context) async {
    final state = BrickScope.read(context);
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: BrickColors.background,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose Profile Icon',
                  style: Theme.of(sheetContext).textTheme.headlineMedium,
                ),
                const SizedBox(height: 18),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (final key in HabitVisuals.profileIconKeys)
                      _ProfileIconChoice(
                        iconKey: key,
                        selected: key == state.profileIconKey,
                        onTap: () => Navigator.of(sheetContext).pop(key),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !context.mounted) return;
    await BrickScope.read(context).updateProfileIcon(selected);
  }

  Future<void> _editDisplayName(BuildContext context) async {
    final state = BrickScope.read(context);
    final updatedName = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: state.displayName),
    );
    if (updatedName == null || !context.mounted) return;
    await BrickScope.read(context).updateDisplayName(updatedName);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Name updated.')));
  }

  Future<void> _toggleGoogleAuth(BuildContext context) async {
    final state = BrickScope.read(context);
    if (state.isGoogleConnected) {
      await _signOut(context);
      return;
    }

    final result = await state.signInWithGoogle();
    if (!context.mounted) return;
    final message = switch (result.status) {
      AuthResultStatus.success => 'Google account connected.',
      AuthResultStatus.cancelled => 'Google sign-in cancelled.',
      AuthResultStatus.unavailable =>
        result.message ?? 'Firebase is not configured yet.',
      AuthResultStatus.error => result.message ?? 'Google sign-in failed.',
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleAppleAuth(BuildContext context) async {
    final state = BrickScope.read(context);
    if (state.isAppleConnected) {
      await _signOut(context);
      return;
    }

    final result = await state.signInWithApple();
    if (!context.mounted) return;
    final message = switch (result.status) {
      AuthResultStatus.success => 'Apple account connected.',
      AuthResultStatus.cancelled => 'Apple sign-in cancelled.',
      AuthResultStatus.unavailable =>
        result.message ?? 'Apple sign-in is not configured yet.',
      AuthResultStatus.error => result.message ?? 'Apple sign-in failed.',
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signOut(BuildContext context) async {
    await BrickScope.read(context).signOut();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(WelcomeScreen.routeName, (route) => false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Signed out.')));
  }

  Future<void> _showBuilderVoicePicker(BuildContext context) async {
    final state = BrickScope.read(context);
    final selected = await showModalBottomSheet<BuilderVoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: BrickColors.background,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * .74,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Builder Voice',
                      style: Theme.of(sheetContext).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 14),
                    for (final voice in BuilderVoice.values) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(BuilderVoiceCopy.label(voice)),
                        subtitle: Text(BuilderVoiceCopy.description(voice)),
                        trailing: voice == state.builderVoice
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: BrickColors.sage,
                              )
                            : null,
                        onTap: () => Navigator.of(sheetContext).pop(voice),
                      ),
                      if (voice != BuilderVoice.values.last)
                        const Divider(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    if (selected == null || !context.mounted) return;
    await BrickScope.read(context).updateBuilderVoice(selected);
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final user = state.userProfile;
    final isGoogleConnected = state.isGoogleConnected;
    final isAppleConnected = state.isAppleConnected;
    final archivedHabits = state.archivedHabits;

    if (!state.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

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
            const SizedBox(height: 30),
            Text('Profile', style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 18),
            BrickCard(
              child: Row(
                children: [
                  Tooltip(
                    message: 'Choose profile icon',
                    child: GestureDetector(
                      onTap: () => _showProfileIconPicker(context),
                      child: Container(
                        width: 68,
                        height: 68,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: BrickColors.softSage,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          HabitVisuals.iconForKey(state.profileIconKey),
                          color: BrickColors.sage,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? 'Local profile',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit name',
                    onPressed: () => _editDisplayName(context),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            BrickCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Time Format',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 14),
                  SegmentedChoice(
                    selectedIndex:
                        state.appSettings.timeFormat ==
                            TimeFormatPreference.amPm
                        ? 0
                        : 1,
                    onChanged: (index) {
                      BrickScope.read(context).updateTimeFormat(
                        index == 0
                            ? TimeFormatPreference.amPm
                            : TimeFormatPreference.twentyFourHour,
                      );
                    },
                    options: const [
                      SegmentOption(label: 'AM/PM'),
                      SegmentOption(label: '24-hour'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            BrickCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingRow(
                    icon: Icons.account_circle_outlined,
                    title: 'Google Login',
                    subtitle: isGoogleConnected
                        ? user?.email ?? 'Connected'
                        : 'Connect Google login',
                    trailing: Text(
                      isGoogleConnected ? 'Sign out' : 'Connect',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: BrickColors.sage,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => _toggleGoogleAuth(context),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.apple,
                    title: 'Apple Login',
                    subtitle: isAppleConnected
                        ? user?.email ?? 'Connected'
                        : 'Connect Apple login',
                    trailing: Text(
                      isAppleConnected ? 'Sign out' : 'Connect',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: BrickColors.sage,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => _toggleAppleAuth(context),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.record_voice_over_outlined,
                    title: 'Builder Voice',
                    subtitle: BuilderVoiceCopy.label(state.builderVoice),
                    onTap: () => _showBuilderVoicePicker(context),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.notifications_none_rounded,
                    title: 'Reminders',
                    subtitle: state.appSettings.notificationsEnabled
                        ? 'Reminders enabled'
                        : 'Reminders off',
                    onTap: () {
                      Navigator.of(
                        context,
                      ).pushNamed(NotificationSettingsScreen.routeName);
                    },
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.info_outline_rounded,
                    title: 'About Brick',
                    onTap: () {
                      Navigator.of(
                        context,
                      ).pushNamed(AboutBrickScreen.routeName);
                    },
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.lock_outline_rounded,
                    title: 'Privacy',
                    onTap: () {
                      Navigator.of(context).pushNamed(PrivacyScreen.routeName);
                    },
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.foundation_outlined,
                    title: 'Founders Wall',
                    subtitle: 'See the people helping Brick grow',
                    onTap: () {
                      Navigator.of(
                        context,
                      ).pushNamed(FoundersWallScreen.routeName);
                    },
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.local_cafe_outlined,
                    title: 'Buy the Builder a Coffee',
                    onTap: () {
                      Navigator.of(context).pushNamed(CoffeeScreen.routeName);
                    },
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.science_outlined,
                    title: 'Testing',
                    subtitle: 'Add test bricks for milestones',
                    onTap: () {
                      Navigator.of(context).pushNamed(TestingScreen.routeName);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            BrickCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Archived Bricks',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    archivedHabits.isEmpty
                        ? 'Archived bricks will appear here.'
                        : 'Restore a brick when you want it back in rotation.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (archivedHabits.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    for (final habit in archivedHabits) ...[
                      _ArchivedBrickRow(habit: habit),
                      if (habit != archivedHabits.last)
                        const Divider(height: 18),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 26),
            TextButton(
              onPressed: () => _signOut(context),
              child: Text(
                'Sign Out',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: BrickColors.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _controller.text.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('Edit name'),
      content: TextField(
        key: const ValueKey('profile-name-field'),
        controller: _controller,
        autofocus: true,
        maxLength: UserProfile.displayNameMaxLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(
          labelText: 'Name',
          border: OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: canSave ? _save : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _ProfileIconChoice extends StatelessWidget {
  const _ProfileIconChoice({
    required this.iconKey,
    required this.selected,
    required this.onTap,
  });

  final String iconKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: HabitVisuals.labelForIconKey(iconKey),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? BrickColors.sage : BrickColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? BrickColors.sage : BrickColors.border,
            ),
          ),
          child: Icon(
            HabitVisuals.iconForKey(iconKey),
            color: selected ? BrickColors.surface : BrickColors.sage,
            size: 30,
          ),
        ),
      ),
    );
  }
}

class _ArchivedBrickRow extends StatelessWidget {
  const _ArchivedBrickRow({required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BrickIconTile(
          icon: HabitVisuals.iconForKey(habit.iconKey),
          color: HabitVisuals.colorForKey(habit.colorKey),
          size: 44,
          iconSize: 22,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(habit.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                habit.supportingText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () async {
            try {
              await BrickScope.read(context).restoreArchivedHabit(habit.id);
            } on BrickLimitReachedException {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Archive one brick before restoring another.'),
                ),
              );
              return;
            }
            if (!context.mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('${habit.title} restored.')));
          },
          child: const Text('Restore'),
        ),
      ],
    );
  }
}
