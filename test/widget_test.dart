import 'package:brick/app.dart';
import 'package:brick/features/profile/founders_wall_screen.dart';
import 'package:brick/models/app_settings.dart';
import 'package:brick/models/founder_supporter.dart';
import 'package:brick/models/habit.dart';
import 'package:brick/models/habit_completion.dart';
import 'package:brick/models/user_profile.dart';
import 'package:brick/repositories/founder_wall_repository.dart';
import 'package:brick/repositories/local_brick_repository.dart';
import 'package:brick/services/habit_progress_service.dart';
import 'package:brick/services/habit_visuals.dart';
import 'package:brick/shared/widgets/brick_components.dart';
import 'package:brick/shared/widgets/progress_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  tearDown(() {
    SharedPreferences.resetStatic();
  });

  testWidgets('first launch asks for onboarding then shows intro', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('Brick'), findsOneWidget);
    expect(find.text('Build your future self.'), findsOneWidget);
    await _tapText(tester, 'Sign in later');

    expect(find.text('Set up Brick'), findsOneWidget);
    expect(find.text('Time Format'), findsOneWidget);
    expect(find.text('Builder Voice'), findsOneWidget);
    await _completeOnboarding(tester);

    expect(find.text('One brick today.'), findsOneWidget);
    await _tapText(tester, 'Skip');

    expect(find.text('Create one brick.'), findsOneWidget);
    expect(find.text('What are you becoming?'), findsOneWidget);
  });

  testWidgets('onboarding to intro does not overflow on compact screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 450);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await _tapText(tester, 'Sign in later');
    await tester.enterText(find.byType(TextField).first, 'Test Builder');
    await _tapText(tester, 'Continue');

    expect(tester.takeException(), isNull);
    expect(find.text('One brick today.'), findsOneWidget);

    await _tapText(tester, 'Next');

    expect(tester.takeException(), isNull);
    expect(find.text('66 bricks builds the foundation.'), findsOneWidget);
  });

  testWidgets('saved session skips welcome after app restart', (tester) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ]);

    await _pumpApp(tester);

    expect(find.text('Sign in later'), findsNothing);
    expect(find.textContaining('Good ', findRichText: true), findsOneWidget);
  });

  testWidgets('signed out session stays on welcome until entry choice', (
    tester,
  ) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ], showAuthOnLaunch: true);

    await _pumpApp(tester);

    expect(find.text('Continue as Test Builder'), findsOneWidget);
    expect(find.text('Make new local account'), findsOneWidget);
    expect(find.text('Sign in later'), findsNothing);
    expect(find.textContaining('Good ', findRichText: true), findsNothing);

    await _tapText(tester, 'Continue as Test Builder');

    expect(find.text('Continue as Test Builder'), findsNothing);
    expect(find.textContaining('Good ', findRichText: true), findsOneWidget);
  });

  testWidgets('signed out local session can start a new local account', (
    tester,
  ) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ], showAuthOnLaunch: true);

    await _pumpApp(tester);

    await _tapText(tester, 'Make new local account');
    expect(find.text('Make a new local account?'), findsOneWidget);
    expect(
      find.textContaining('cancel and continue with your saved account'),
      findsOneWidget,
    );

    await _tapFilledButton(tester, 'Make New Account');
    await _waitForText(tester, 'Set up Brick');

    expect(find.text('Set up Brick'), findsOneWidget);
    expect(find.text('Write'), findsNothing);
  });

  testWidgets('weekly creation shows and updates weekday selector', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tapText(tester, 'Sign in later');
    await _completeOnboarding(tester);
    await _tapText(tester, 'Skip');

    await _tapText(tester, 'Weekly');

    expect(find.text('Due day'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Wednesday');

    expect(find.text('Wednesday'), findsOneWidget);
  });

  testWidgets('create form starts blank with placeholders only', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tapText(tester, 'Sign in later');
    await _completeOnboarding(tester);
    await _tapText(tester, 'Skip');

    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields, hasLength(2));
    expect(fields[0].controller?.text, isEmpty);
    expect(
      fields[0].decoration?.hintText,
      'A writer (the improvement you want to embody)',
    );
    expect(fields[1].controller?.text, isEmpty);
    expect(
      fields[1].decoration?.hintText,
      'Write (the activity you will do to become better)',
    );

    await tester.enterText(
      find.byType(TextField).at(0),
      '123456789012345678901234567890extra',
    );
    await tester.enterText(
      find.byType(TextField).at(1),
      'abcdefghijklmnopqrstuvwxyz1234extra',
    );
    expect(fields[0].controller?.text, hasLength(Habit.textMaxLength));
    expect(fields[1].controller?.text, hasLength(Habit.textMaxLength));
  });

  testWidgets('brick visuals use an eight-color palette and four icon rows', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tapText(tester, 'Sign in later');
    await _completeOnboarding(tester);
    await _tapText(tester, 'Skip');

    final colorGrid = tester.widget<GridView>(
      find.byKey(const ValueKey('habit-color-grid')),
    );
    final colorDelegate =
        colorGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(HabitVisuals.habitColorChoices, hasLength(8));
    expect(colorDelegate.crossAxisCount, 4);

    final iconGrid = tester.widget<GridView>(
      find.byKey(const ValueKey('habit-icon-grid')),
    );
    final iconDelegate =
        iconGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(iconGrid.scrollDirection, Axis.horizontal);
    expect(iconDelegate.crossAxisCount, 4);
  });

  testWidgets('default reminder time is presented as editable', (tester) async {
    await _pumpApp(tester);
    await _tapText(tester, 'Sign in later');
    await _completeOnboarding(tester);
    await _tapText(tester, 'Skip');

    await _scrollUntilTextExists(tester, 'Reminder times');
    final editTime = find.byTooltip('Edit reminder time');
    expect(editTime, findsOneWidget);
    expect(
      find.descendant(of: editTime, matching: find.byIcon(Icons.edit_rounded)),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.lock_clock_rounded), findsNothing);

    final reminderControl = find.descendant(
      of: editTime,
      matching: find.byType(InkWell),
    );
    expect(reminderControl, findsOneWidget);
    tester.widget<InkWell>(reminderControl).onTap?.call();
    await tester.pumpAndSettle();
    expect(find.text('Choose a common time or set your own.'), findsOneWidget);
  });

  testWidgets('created habit appears on Home after restart', (tester) async {
    await _pumpApp(tester);
    await _createHabit(tester, action: 'read 20 pages', identity: 'reader');

    await _scrollUntilTextExists(tester, 'Read 20 pages');
    expect(find.text('Read 20 pages'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await _pumpApp(tester);

    await _scrollUntilTextExists(tester, 'Read 20 pages');
    expect(find.text('Read 20 pages'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 350));
  });

  testWidgets('placing today shows feedback and updates Home', (tester) async {
    await _pumpApp(tester);
    await _createHabit(tester, action: 'write', identity: 'writer');

    expect(find.text('Place Brick'), findsOneWidget);
    await _tapHabitCard(tester, 'Write');
    expect(find.text('Brick placed'), findsOneWidget);
    expect(find.text('1 / 66 brick placed'), findsOneWidget);
    expect(find.text('Write'), findsWidgets);
    await _tapText(tester, 'Keep building');

    await _scrollUntilTextExists(tester, 'Brick placed');
    expect(find.text('Brick placed'), findsOneWidget);
    await _tapHabitCard(tester, 'Write');
    expect(find.text('Unplace this brick?'), findsOneWidget);
    await _tapFilledButton(tester, 'Unplace');
    await _scrollUntilTextExists(tester, 'Place Brick');
    expect(find.text('Place Brick'), findsOneWidget);
  });

  testWidgets(
    'brick placed integrates progress over artwork on compact screens',
    (tester) async {
      await _pumpApp(tester);
      await _createHabit(
        tester,
        action: 'sleep before 23:00',
        identity: 'a better sleeper',
      );
      await _tapHabitCard(tester, 'Sleep before 23:00');

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpAndSettle();

      final artwork = find.byWidgetPredicate((widget) {
        if (widget is! Image || widget.image is! AssetImage) return false;
        final image = widget.image as AssetImage;
        return image.assetName.startsWith('lib/other/milestones/');
      });
      expect(artwork, findsOneWidget);

      final artworkRect = tester.getRect(artwork);
      final cardRect = tester.getRect(
        find.byKey(const ValueKey('milestone-artwork-card')),
      );
      final progressRect = tester.getRect(find.text('1 / 66 brick placed'));
      final titleRect = tester.getRect(find.text('Sleep before 23:00'));
      final title = tester.widget<Text>(find.text('Sleep before 23:00'));
      expect(title.maxLines, 2);
      expect(title.style?.fontSize, inInclusiveRange(21, 27));
      expect(cardRect.width / cardRect.height, closeTo(.635, .01));
      expect(artworkRect.height, greaterThan(500));
      expect(cardRect.contains(titleRect.topCenter), true);
      expect(cardRect.contains(progressRect.bottomCenter), true);
      expect(find.text('65 to Foundation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('brick placed artwork follows cumulative brick count', (
    tester,
  ) async {
    final habit = _habit(
      id: 'habit_write',
      action: 'write',
      identity: 'writer',
    );
    final today = HabitProgressService.dateOnly(DateTime.now());
    final oldCompletions = List.generate(209, (index) {
      final date = today.subtract(Duration(days: index + 20));
      final key = HabitProgressService.localDateKey(date);
      return HabitCompletion(
        id: 'old_$key',
        userId: 'local_test',
        habitId: habit.id,
        localDate: key,
        status: CompletionStatus.completed,
        completedAt: date,
        createdAt: date,
      );
    });
    await _seedHabits([habit], completions: oldCompletions);

    await _pumpApp(tester);
    await _tapHabitCard(tester, 'Write');

    final artwork = find.byWidgetPredicate((widget) {
      if (widget is! Image || widget.image is! AssetImage) return false;
      return (widget.image as AssetImage).assetName ==
          'lib/other/milestones/200.png';
    });
    expect(artwork, findsOneWidget);
    expect(find.text('210 / 350 bricks placed'), findsOneWidget);
  });

  testWidgets('share card store badge artwork is bundled', (tester) async {
    final appStore = await rootBundle.load('lib/other/appstore.png');
    final googlePlay = await rootBundle.load('lib/other/googleplay.png');

    expect(appStore.lengthInBytes, greaterThan(0));
    expect(googlePlay.lengthInBytes, greaterThan(0));
  });

  testWidgets('details opens the tapped habit', (tester) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
      _habit(
        id: 'habit_exercise',
        action: 'exercise',
        identity: 'energetic person',
      ),
    ]);
    await _pumpApp(tester);

    await _tapHabitOptions(tester, 'Exercise');

    await _scrollUntilTextExists(tester, '66 bricks builds the foundation.');
    expect(find.text('Exercise'), findsWidgets);
    expect(find.text('66 bricks builds the foundation.'), findsOneWidget);
  });

  testWidgets('brick details avoid repeated supporting copy', (tester) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ]);
    await _pumpApp(tester);

    await _tapHabitOptions(tester, 'Write');

    expect(find.text('Write'), findsWidgets);
    expect(find.text('66 bricks builds the foundation.'), findsOneWidget);
    expect(find.textContaining('to become a writer'), findsNothing);
  });

  testWidgets('details calendar corrects a recent brick and confirms undo', (
    tester,
  ) async {
    final today = HabitProgressService.dateOnly(DateTime.now());
    final editableDay = today.subtract(const Duration(days: 1));
    final dateKey = HabitProgressService.localDateKey(editableDay);
    await _seedHabits([
      _habit(
        id: 'habit_write',
        action: 'write',
        identity: 'writer',
        createdAt: today.subtract(const Duration(days: 20)),
      ),
    ]);
    await _pumpApp(tester);
    await _tapHabitOptions(tester, 'Write');
    await _scrollUntilTextExists(
      tester,
      'Tap a scheduled day from the last 7 days to add or remove a brick.',
    );

    final calendarDay = find.byKey(ValueKey('calendar-day-$dateKey'));
    await tester.ensureVisible(calendarDay);
    await tester.pumpAndSettle();
    await tester.tap(calendarDay);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Place brick'), findsOneWidget);
    await tester.tap(find.byTooltip('Place brick'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove brick'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove brick'));
    await tester.pumpAndSettle();
    expect(find.text('Remove this brick?'), findsOneWidget);
    await _tapFilledButton(tester, 'Remove Brick');
    expect(find.byTooltip('Place brick'), findsOneWidget);
  });

  testWidgets('archive confirms and profile can restore brick', (tester) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ]);
    await _pumpApp(tester);
    await _tapHabitOptions(tester, 'Write');

    await _openDetailsMenu(tester);
    await _tapText(tester, 'Archive Brick');

    expect(find.text('Archive this brick?'), findsOneWidget);
    await _tapFilledButton(tester, 'Archive Brick');
    await tester.pumpAndSettle();

    await _scrollUntilTextExists(tester, 'No bricks due today');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Write'), findsNothing);
    expect(find.text('No bricks due today'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await _scrollUntilTextExists(tester, 'Archived Bricks');
    expect(find.text('Archived Bricks'), findsOneWidget);
    expect(find.text('Write'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -220));
    await tester.pumpAndSettle();
    await _tapTextButton(tester, 'Restore');
    expect(find.text('Archived bricks will appear here.'), findsOneWidget);
  });

  testWidgets('profile has product settings and coffee flow', (tester) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ]);
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Time Format'), findsOneWidget);
    expect(find.text('Builder Voice'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Export Data'), findsNothing);
    expect(find.text('About Brick'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Founders Wall'), findsOneWidget);
    expect(find.text('Buy the Builder a Coffee'), findsOneWidget);
    await _scrollUntilTextExists(tester, 'Archived Bricks');
    expect(find.text('Archived Bricks'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Buy the Builder a Coffee');
    expect(find.text('3 streak saves available'), findsOneWidget);
    await _tapText(tester, 'Simulate successful purchase');
    await tester.pumpAndSettle();

    expect(find.text('4 streak saves available'), findsOneWidget);
    expect(find.text('1 test purchases'), findsOneWidget);
  });

  testWidgets('about brick explains the product and research basis', (
    tester,
  ) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ]);
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    await _tapText(tester, 'About Brick');

    expect(
      find.text(
        'Brick is free. I made it to help you achieve what you want in life.',
      ),
      findsOneWidget,
    );
    expect(find.text('Want to become a writer?'), findsOneWidget);
    await _scrollUntilTextExists(tester, 'With Brick, you can');
    expect(find.text('With Brick, you can'), findsOneWidget);
    await _scrollUntilTextExists(tester, 'One brick today. Keep building.');
    expect(find.text('One brick today. Keep building.'), findsOneWidget);
    const researchTitle =
        '“How are habits formed: Modelling habit formation in the real world,” European Journal of Social Psychology';
    await _scrollUntilTextExists(tester, researchTitle);
    final researchLink = find.ancestor(
      of: find.text(researchTitle),
      matching: find.byType(InkWell),
    );
    expect(researchLink, findsOneWidget);
    expect(tester.widget<InkWell>(researchLink).onTap, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile name can be edited', (tester) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ]);
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit name'));
    await tester.pumpAndSettle();
    expect(find.text('Edit name'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('profile-name-field')),
      'Chosen Builder',
    );
    await _tapFilledButton(tester, 'Save');

    expect(find.text('Chosen Builder'), findsOneWidget);
    expect(find.text('Name updated.'), findsOneWidget);
  });

  testWidgets('progress building pictures open a full-screen preview', (
    tester,
  ) async {
    await _seedHabits([
      _habit(id: 'habit_write', action: 'write', identity: 'writer'),
    ]);
    await _pumpApp(tester);
    await tester.tap(find.byIcon(Icons.bar_chart_rounded));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
    expect(find.text('Build timeline'), findsOneWidget);

    final timelineBuild = find.byTooltip('Preview 1-brick build');
    expect(timelineBuild, findsOneWidget);
    await tester.ensureVisible(timelineBuild);
    await tester.pumpAndSettle();
    await tester.tap(timelineBuild);
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('1 brick'), findsOneWidget);
    expect(find.byTooltip('Close preview'), findsOneWidget);
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();

    await _scrollUntilTextExists(tester, 'Current build');
    final currentBuild = find.byTooltip('Preview current build');
    expect(currentBuild, findsOneWidget);
    await tester.ensureVisible(currentBuild);
    await tester.tap(currentBuild);
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();
    expect(find.text('Current build'), findsOneWidget);
  });

  testWidgets('progress foundation bar keeps tiny distributions visible', (
    tester,
  ) async {
    final small = _habit(
      id: 'habit_small',
      action: 'write',
      identity: 'writer',
    );
    final large = _habit(id: 'habit_large', action: 'walk', identity: 'walker');
    final today = HabitProgressService.dateOnly(DateTime.now());
    final completions = <HabitCompletion>[
      HabitCompletion(
        id: 'small_one',
        userId: 'local_test',
        habitId: small.id,
        localDate: HabitProgressService.localDateKey(
          today.subtract(const Duration(days: 300)),
        ),
        status: CompletionStatus.completed,
        completedAt: today.subtract(const Duration(days: 300)),
        createdAt: today.subtract(const Duration(days: 300)),
      ),
      for (var index = 0; index < 240; index++)
        HabitCompletion(
          id: 'large_$index',
          userId: 'local_test',
          habitId: large.id,
          localDate: HabitProgressService.localDateKey(
            today.subtract(Duration(days: index + 1)),
          ),
          status: CompletionStatus.completed,
          completedAt: today.subtract(Duration(days: index + 1)),
          createdAt: today.subtract(Duration(days: index + 1)),
        ),
    ];
    await _seedHabits([small, large], completions: completions);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpApp(tester);
    await tester.tap(find.byIcon(Icons.bar_chart_rounded));
    await tester.pumpAndSettle();

    final smallSegment = find.byKey(
      const ValueKey('foundation-segment-habit_small'),
    );
    final largeSegment = find.byKey(
      const ValueKey('foundation-segment-habit_large'),
    );
    expect(smallSegment, findsOneWidget);
    expect(largeSegment, findsOneWidget);
    expect(tester.getSize(smallSegment).width, greaterThanOrEqualTo(18));
    expect(
      tester.getSize(largeSegment).width,
      greaterThan(tester.getSize(smallSegment).width),
    );
    expect(find.text('writer'), findsOneWidget);
    expect(find.text('walker'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('founders wall renders live supporter records', (tester) async {
    final repository = _FakeFounderWallRepository([
      FounderSupporter(
        id: 'supporter_1',
        displayName: 'Maya Chen',
        coffeeCount: 2,
        supportCount: 1,
        firstSupportedAt: DateTime(2026, 7, 1),
        lastSupportedAt: DateTime(2026, 7, 1),
        isActive: true,
      ),
      const FounderSupporter(
        id: 'supporter_2',
        displayName: 'Anonymous',
        coffeeCount: 1,
        supportCount: 1,
        firstSupportedAt: null,
        lastSupportedAt: null,
        isActive: true,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: FoundersWallScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maya Chen'), findsOneWidget);
    expect(find.text('Anonymous'), findsOneWidget);
    expect(find.text('Preview data'), findsNothing);
  });

  testWidgets('radial log menu keeps brick names after logging', (
    tester,
  ) async {
    await _seedHabits([
      _habit(
        id: 'habit_write',
        action: 'write',
        identity: 'writer',
        colorKey: 'clay',
      ),
    ]);
    await _pumpApp(tester);

    await _openLogMenu(tester);
    expect(find.text('Write'), findsWidgets);
    expect(
      tester
          .widget<BrickIconTile>(
            find.descendant(
              of: find.byTooltip('Place Write'),
              matching: find.byType(BrickIconTile),
            ),
          )
          .color,
      HabitVisuals.colorForKey('clay'),
    );
    await tester.tap(find.text('Write').last);
    await tester.pumpAndSettle();
    expect(find.text('Brick placed'), findsOneWidget);
    await _tapText(tester, 'Keep building');

    await _openLogMenu(tester);
    expect(find.text('Write'), findsWidgets);
    expect(find.text('Done'), findsNothing);
    expect(
      tester
          .widget<BrickIconTile>(
            find.descendant(
              of: find.byTooltip('Write placed today'),
              matching: find.byType(BrickIconTile),
            ),
          )
          .color,
      HabitVisuals.colorForKey('clay'),
    );
  });

  testWidgets('radial log menu avoids bottom overflow on compact screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _seedHabits([
      _habit(
        id: 'habit_saxophone',
        action: 'practice saxophone',
        identity: 'musician',
      ),
      _habit(
        id: 'habit_walk',
        action: 'walk thirty minutes',
        identity: 'calmer',
      ),
      _habit(
        id: 'habit_water',
        action: 'drink two liters',
        identity: 'hydrated',
      ),
      _habit(
        id: 'habit_lift',
        action: 'lift heavy weights',
        identity: 'stronger',
      ),
      _habit(id: 'habit_read', action: 'read twenty pages', identity: 'reader'),
      _habit(
        id: 'habit_pray',
        action: 'pray ten minutes',
        identity: 'centered',
      ),
    ]);
    await _pumpApp(tester);
    tester.takeException();

    await _openLogMenu(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Practice saxophone'), findsWidgets);
  });

  testWidgets(
    'widget setup has one selected preview and no fake home preview',
    (tester) async {
      await _seedHabits([
        _habit(id: 'habit_write', action: 'write', identity: 'writer'),
      ]);
      await _pumpApp(tester);
      await _tapHabitOptions(tester, 'Write');
      await _tapText(tester, 'Add Widget');

      expect(find.text('PREVIEW - MEDIUM'), findsOneWidget);
      expect(find.text('Preview on Home Screen'), findsNothing);
      expect(find.text('Tap anywhere to place'), findsNothing);
      expect(find.text('Large'), findsNothing);

      await _tapText(tester, 'Small');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.text('PREVIEW - SMALL'), findsOneWidget);
      expect(find.text('PREVIEW - MEDIUM'), findsNothing);

      await _tapText(tester, 'Brick List');
      expect(find.text('Small'), findsNothing);
      expect(find.text('Large'), findsOneWidget);
      await tester.tap(find.text('Large').hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.text('Large - 4 x 4'), findsOneWidget);
    },
  );
}

class _FakeFounderWallRepository implements FounderWallRepository {
  const _FakeFounderWallRepository(this.supporters);

  final List<FounderSupporter> supporters;

  @override
  Stream<List<FounderSupporter>> watchSupporters() {
    return Stream.value(supporters);
  }
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const BrickApp());
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.text('Sign in later').evaluate().isNotEmpty ||
        find
            .textContaining('Good ', findRichText: true)
            .evaluate()
            .isNotEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}

Future<void> _createHabit(
  WidgetTester tester, {
  required String action,
  required String identity,
}) async {
  await _tapText(tester, 'Sign in later');
  await _completeOnboarding(tester);
  await _tapText(tester, 'Skip');
  await tester.enterText(find.byType(TextField).at(0), identity);
  await tester.enterText(find.byType(TextField).at(1), action);
  await _tapText(tester, 'Create Brick');
  await _tapText(tester, 'Not now');
  await _scrollUntilTextExists(tester, _titleFor(action));
  await _waitForText(tester, _titleFor(action));
  await tester.pumpAndSettle();
}

Future<void> _completeOnboarding(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'Test Builder');
  await _tapText(tester, '24-hour');
  await _tapText(tester, 'Continue');
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final baseFinder = find.text(text);
  for (
    var attempt = 0;
    attempt < 12 && baseFinder.evaluate().isEmpty;
    attempt++
  ) {
    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isEmpty) break;
    await tester.drag(scrollable.first, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  if (baseFinder.evaluate().isEmpty) {
    final visibleText = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data)
        .whereType<String>()
        .join(' | ');
    throw TestFailure('Could not find "$text". Visible text: $visibleText');
  }
  final finder = baseFinder.first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapFilledButton(WidgetTester tester, String text) async {
  final finder = find.widgetWithText(FilledButton, text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapTextButton(WidgetTester tester, String text) async {
  final finder = find.widgetWithText(TextButton, text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapHabitCard(WidgetTester tester, String title) async {
  await _scrollUntilTextExists(tester, title);
  final card = find.ancestor(
    of: find.text(title),
    matching: find.byType(HabitRowCard),
  );
  await tester.ensureVisible(card.first);
  final topLeft = tester.getTopLeft(card.first);
  await tester.tapAt(topLeft + const Offset(28, 28));
  await tester.pumpAndSettle();
}

Future<void> _openLogMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.check_rounded).last);
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pumpAndSettle();
}

Future<void> _tapHabitOptions(WidgetTester tester, String title) async {
  await _scrollUntilTextExists(tester, title);
  final card = find.ancestor(
    of: find.text(title),
    matching: find.byType(HabitRowCard),
  );
  await tester.ensureVisible(card.first);
  final options = find.descendant(
    of: card.first,
    matching: find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Brick options',
    ),
  );
  await tester.ensureVisible(options.first);
  tester.widget<IconButton>(options.first).onPressed?.call();
  await tester.pumpAndSettle();
}

Future<void> _openDetailsMenu(WidgetTester tester) async {
  final finder = find.byTooltip('More');
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollUntilTextExists(WidgetTester tester, String text) async {
  final finder = find.text(text);
  for (var attempt = 0; attempt < 12 && finder.evaluate().isEmpty; attempt++) {
    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isEmpty) break;
    await tester.drag(scrollable.first, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
}

Future<void> _waitForText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  for (var attempt = 0; attempt < 30 && finder.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (finder.evaluate().isEmpty) {
    final visibleText = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data)
        .whereType<String>()
        .join(' | ');
    throw TestFailure('Could not find "$text". Visible text: $visibleText');
  }
}

String _titleFor(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return trimmed;
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}

Future<void> _seedHabits(
  List<Habit> habits, {
  bool showAuthOnLaunch = false,
  List<HabitCompletion> completions = const [],
}) async {
  final prefs = await SharedPreferences.getInstance();
  final repo = LocalBrickRepository(preferences: prefs);
  final now = DateTime.now();
  await repo.saveProfile(
    UserProfile(
      id: 'local_test',
      displayName: 'Test Builder',
      authProvider: AuthProvider.local,
      createdAt: now,
      updatedAt: now,
    ),
  );
  await repo.saveSettings(
    AppSettings(
      onboardingComplete: true,
      hasSeenIntro: true,
      timeFormat: TimeFormatPreference.amPm,
      showAuthOnLaunch: showAuthOnLaunch,
    ),
  );
  await repo.saveHabits(habits);
  await repo.saveCompletions(completions);
}

Habit _habit({
  required String id,
  required String action,
  required String identity,
  DateTime? createdAt,
  String colorKey = 'sage',
}) {
  final now = createdAt ?? DateTime.now().subtract(const Duration(days: 1));
  return Habit(
    id: id,
    userId: 'local_test',
    actionText: action,
    identityText: identity,
    frequency: HabitFrequency.daily,
    reminderEnabled: true,
    reminderTime: const TimeOfDay(hour: 8, minute: 0),
    smartReminderEnabled: true,
    streakGraceDays: 7,
    weeklyDueWeekday: DateTime.monday,
    selectedWeekdays: const [
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
      DateTime.sunday,
    ],
    reminderTimes: const [TimeOfDay(hour: 8, minute: 0)],
    iconKey: action.contains('exercise') ? 'run' : 'write',
    colorKey: colorKey,
    sortOrder: id == 'habit_write' ? 1 : 2,
    status: HabitStatus.active,
    createdAt: now,
    updatedAt: now,
  );
}
