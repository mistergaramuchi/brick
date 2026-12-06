import 'dart:async';

import 'package:flutter/material.dart';

import 'features/auth/welcome_screen.dart';
import 'features/auth/intro_screen.dart';
import 'features/auth/onboarding_screen.dart';
import 'features/habits/brick_placed_screen.dart';
import 'features/habits/first_habit_screen.dart';
import 'features/habits/habit_details_screen.dart';
import 'features/habits/home_screen.dart';
import 'features/profile/coffee_screen.dart';
import 'features/profile/about_brick_screen.dart';
import 'features/profile/founders_wall_screen.dart';
import 'features/profile/notification_settings_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/profile/privacy_screen.dart';
import 'features/profile/testing_screen.dart';
import 'features/progress/progress_screen.dart';
import 'features/widgets/add_widget_screen.dart';
import 'repositories/local_brick_repository.dart';
import 'services/brick_feedback_service.dart';
import 'services/brick_widget_service.dart';
import 'state/brick_scope.dart';
import 'state/brick_state.dart';
import 'theme/brick_theme.dart';

class BrickApp extends StatefulWidget {
  const BrickApp({super.key});

  @override
  State<BrickApp> createState() => _BrickAppState();
}

class _BrickAppState extends State<BrickApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final BrickState _state;
  StreamSubscription<Uri?>? _widgetClickSubscription;
  bool _isRefreshingExternalState = false;
  String? _routingMilestoneHabitId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state = BrickState(repository: LocalBrickRepository());
    _state.addListener(_consumePendingMilestoneRoute);
    unawaited(_state.load());
    _widgetClickSubscription = BrickWidgetService.widgetClicked.listen(
      _handleWidgetUri,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSubscription?.cancel();
    _state.removeListener(_consumePendingMilestoneRoute);
    _state.dispose();
    super.dispose();
  }

  Future<void> _handleWidgetUri(Uri? uri) async {
    if (_isMilestoneUri(uri) && _state.isLoaded) {
      await _state.refreshFromLocalStorage();
    }
    await _state.handleWidgetUri(uri);
    _consumePendingMilestoneRoute();
  }

  bool _isMilestoneUri(Uri? uri) {
    if (uri == null || uri.scheme != 'brick') return false;
    return uri.host == 'milestone' ||
        uri.path == '/milestone' ||
        uri.pathSegments.contains('milestone');
  }

  void _consumePendingMilestoneRoute() {
    if (!_state.isLoaded) return;
    if (_navigatorKey.currentState == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _consumePendingMilestoneRoute();
      });
      return;
    }
    final habitId = _state.takePendingMilestoneHabitId();
    if (habitId == null || habitId == _routingMilestoneHabitId) return;
    _routingMilestoneHabitId = habitId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;
      unawaited(BrickFeedbackService.brickPlaced());
      navigator.pushNamed(BrickPlacedScreen.routeName, arguments: habitId);
      _routingMilestoneHabitId = null;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshExternalState();
    }
  }

  Future<void> _refreshExternalState() async {
    if (_isRefreshingExternalState || !_state.isLoaded) return;
    _isRefreshingExternalState = true;
    try {
      await _state.refreshFromLocalStorage();
    } finally {
      _isRefreshingExternalState = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BrickScope(
      state: _state,
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'Brick',
        debugShowCheckedModeBanner: false,
        theme: BrickTheme.light,
        initialRoute: WelcomeScreen.routeName,
        routes: {
          WelcomeScreen.routeName: (_) => const WelcomeScreen(),
          OnboardingScreen.routeName: (_) => const OnboardingScreen(),
          IntroScreen.routeName: (_) => const IntroScreen(),
          FirstHabitScreen.routeName: (_) => const FirstHabitScreen(),
          BrickPlacedScreen.routeName: (_) => const BrickPlacedScreen(),
          HomeScreen.routeName: (_) => const HomeScreen(),
          HabitDetailsScreen.routeName: (_) => const HabitDetailsScreen(),
          ProgressScreen.routeName: (_) => const ProgressScreen(),
          AddWidgetScreen.routeName: (_) => const AddWidgetScreen(),
          ProfileScreen.routeName: (_) => const ProfileScreen(),
          AboutBrickScreen.routeName: (_) => const AboutBrickScreen(),
          NotificationSettingsScreen.routeName: (_) =>
              const NotificationSettingsScreen(),
          PrivacyScreen.routeName: (_) => const PrivacyScreen(),
          FoundersWallScreen.routeName: (_) => const FoundersWallScreen(),
          CoffeeScreen.routeName: (_) => const CoffeeScreen(),
          TestingScreen.routeName: (_) => const TestingScreen(),
        },
      ),
    );
  }
}
