import 'package:flutter/material.dart';

import '../../services/notification_service.dart';
import '../../shared/widgets/brick_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  static const routeName = '/notification-settings';

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  BrickNotificationPermissionStatus? _permissionStatus;
  BrickExactTimingStatus? _exactTimingStatus;
  int? _pendingCount;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _refreshPermissionStatus();
  }

  Future<void> _refreshPermissionStatus() async {
    final state = BrickScope.read(context);
    final status = await state.notificationPermissionStatus();
    final exactTimingStatus = await state.exactNotificationTimingStatus();
    final pendingCount = await state.pendingNotificationCount();
    if (!mounted) return;
    setState(() {
      _permissionStatus = status;
      _exactTimingStatus = exactTimingStatus;
      _pendingCount = pendingCount;
    });
  }

  Future<void> _requestPermission() async {
    setState(() => _busy = true);
    final granted = await BrickScope.read(
      context,
    ).requestNotificationPermission();
    if (!mounted) return;
    await _refreshPermissionStatus();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted ? 'Notifications allowed.' : 'Permission not granted.',
        ),
      ),
    );
  }

  Future<void> _requestExactTiming() async {
    setState(() => _busy = true);
    final allowed = await BrickScope.read(
      context,
    ).requestExactNotificationTimingPermission();
    if (!mounted) return;
    await _refreshPermissionStatus();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          allowed
              ? 'Exact reminder timing allowed.'
              : 'Exact reminder timing is not allowed yet.',
        ),
      ),
    );
  }

  Future<void> _sendTest() async {
    setState(() => _busy = true);
    final state = BrickScope.read(context);
    var granted =
        await state.notificationPermissionStatus() ==
        BrickNotificationPermissionStatus.granted;
    if (!granted) {
      granted = await state.requestNotificationPermission();
    }
    if (!mounted) return;
    if (!granted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification permission was not granted.'),
        ),
      );
      return;
    }
    final scheduled = await state.sendTestNotification();
    if (!mounted) return;
    await _refreshPermissionStatus();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          scheduled
              ? 'Test reminder scheduled in 10 seconds.'
              : 'Could not schedule test reminder: ${state.notificationError ?? 'unknown error'}',
        ),
      ),
    );
  }

  Future<void> _setRemindersEnabled(bool value) async {
    final state = BrickScope.read(context);
    if (!value) {
      await state.updateNotificationsEnabled(false);
      if (!mounted) return;
      await _refreshPermissionStatus();
      return;
    }

    setState(() => _busy = true);
    var granted =
        await state.notificationPermissionStatus() ==
        BrickNotificationPermissionStatus.granted;
    if (!granted) {
      granted = await state.requestNotificationPermission();
    }
    if (!mounted) return;
    if (granted) {
      await state.updateNotificationsEnabled(true);
    }
    if (!mounted) return;
    await _refreshPermissionStatus();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Reminders enabled.'
              : 'Notification permission was not granted.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final status = _permissionStatus;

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
                    'Reminders',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            BrickCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingRow(
                    icon: Icons.notifications_active_outlined,
                    title: 'Brick reminders',
                    subtitle: state.appSettings.notificationsEnabled
                        ? 'Timed reminders are enabled.'
                        : 'Timed reminders are off.',
                    trailing: BrickSwitch(
                      value: state.appSettings.notificationsEnabled,
                      onChanged: _busy ? null : _setRemindersEnabled,
                    ),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.verified_outlined,
                    title: 'Permission',
                    subtitle: _permissionLabel(status),
                    trailing: TextButton(
                      onPressed: _busy ? null : _requestPermission,
                      child: const Text('Request'),
                    ),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.schedule_outlined,
                    title: 'Exact timing',
                    subtitle: _exactTimingLabel(_exactTimingStatus),
                    trailing: TextButton(
                      onPressed: _busy
                          ? null
                          : _exactTimingStatus ==
                                BrickExactTimingStatus.needsPermission
                          ? _requestExactTiming
                          : _refreshPermissionStatus,
                      child: Text(
                        _exactTimingStatus ==
                                BrickExactTimingStatus.needsPermission
                            ? 'Allow'
                            : 'Refresh',
                      ),
                    ),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.timer_outlined,
                    title: 'Test reminder',
                    subtitle: 'Send a reminder in 10 seconds.',
                    trailing: TextButton(
                      onPressed: _busy ? null : _sendTest,
                      child: const Text('Send'),
                    ),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SettingRow(
                    icon: Icons.event_available_outlined,
                    title: 'Scheduled locally',
                    subtitle: _pendingCount == null
                        ? 'Checking...'
                        : '$_pendingCount pending notification${_pendingCount == 1 ? '' : 's'} on this device.',
                    trailing: TextButton(
                      onPressed: _busy ? null : _refreshPermissionStatus,
                      child: const Text('Refresh'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            BrickCard(
              child: Text(
                'Reminder times are edited inside each brick. Daily bricks remind every day, weekday bricks remind Monday-Friday, and weekly bricks remind on the chosen day.',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _permissionLabel(BrickNotificationPermissionStatus? status) {
    switch (status) {
      case BrickNotificationPermissionStatus.granted:
        return 'Allowed';
      case BrickNotificationPermissionStatus.denied:
        return 'Denied in system settings';
      case BrickNotificationPermissionStatus.unknown:
        return 'Unknown on this platform';
      case null:
        return 'Checking...';
    }
  }

  String _exactTimingLabel(BrickExactTimingStatus? status) {
    switch (status) {
      case BrickExactTimingStatus.available:
        return 'Reminders can fire at exact times.';
      case BrickExactTimingStatus.needsPermission:
        return 'Android needs permission for exact timed reminders.';
      case BrickExactTimingStatus.notNeeded:
        return 'No extra timing permission needed.';
      case BrickExactTimingStatus.unknown:
        return 'Unknown on this platform';
      case null:
        return 'Checking...';
    }
  }
}
