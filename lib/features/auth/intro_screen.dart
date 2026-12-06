import 'package:flutter/material.dart';

import '../../shared/widgets/brand.dart';
import '../../shared/widgets/brick_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import '../habits/first_habit_screen.dart';
import '../habits/home_screen.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  static const routeName = '/intro';

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _controller = PageController();
  var _index = 0;

  static const _pages = [
    (
      title: 'One brick today.',
      body:
          'Brick helps you place one small promise each day.\n\nNot everything. Not a new personality. Just one brick.',
      cta: 'Next',
    ),
    (
      title: '66 bricks builds the foundation.',
      body:
          'A habit is not built by one good day. It is built by returning long enough that the action becomes part of you.\n\nBrick marks the first 66, then keeps tracking what you build on it.',
      cta: 'Next',
    ),
    (
      title: 'The community of you.',
      body:
          'You are not only today\'s self. You are yesterday\'s self, tomorrow\'s self, and the person waiting months from now.\n\nEach brick is a kept promise across time.',
      cta: 'Next',
    ),
    (
      title: 'Do not miss two.',
      body:
          'One missed day is human. Two missed days becomes a pattern.\n\nBrick will quietly remind you before that happens.',
      cta: 'Create your first brick',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool createBrick}) async {
    final state = BrickScope.read(context);
    await state.markIntroSeen();
    if (!mounted) return;
    final route = createBrick || !state.hasActiveHabits
        ? FirstHabitScreen.routeName
        : HomeScreen.routeName;
    Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
  }

  void _next() {
    if (_index == _pages.length - 1) {
      _finish(createBrick: true);
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_index];

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 680;
            final cardHeight = constraints.maxHeight < 600 ? 250.0 : 280.0;
            final topGap = compact ? 24.0 : 56.0;
            final buttonGap = compact ? 22.0 : 44.0;

            return ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              children: [
                const Center(child: BrickLockup(centered: true, logoSize: 38)),
                SizedBox(height: topGap),
                SizedBox(
                  height: cardHeight,
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (context, index) {
                      final current = _pages[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: BrickCard(
                          padding: const EdgeInsets.all(26),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                current.title,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineLarge,
                              ),
                              const SizedBox(height: 18),
                              Expanded(
                                child: SingleChildScrollView(
                                  child: Text(
                                    current.body,
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(
                                          color: BrickColors.muted,
                                          height: 1.45,
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      Container(
                        width: i == _index ? 20 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: i == _index
                              ? BrickColors.sage
                              : BrickColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: buttonGap),
                PrimaryBrickButton(label: page.cta, onPressed: _next),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => _finish(createBrick: false),
                  child: Text(
                    'Skip',
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: BrickColors.muted),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
