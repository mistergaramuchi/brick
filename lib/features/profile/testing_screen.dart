import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../services/habit_progress_service.dart';
import '../../shared/widgets/brick_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import '../habits/brick_placed_screen.dart';

class TestingScreen extends StatefulWidget {
  const TestingScreen({super.key});

  static const routeName = '/testing';

  @override
  State<TestingScreen> createState() => _TestingScreenState();
}

class _TestingScreenState extends State<TestingScreen> {
  final _countController = TextEditingController(text: '1');
  String? _selectedHabitId;
  bool _isSaving = false;

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  Future<void> _addTestBricks(String habitId) async {
    final count = int.tryParse(_countController.text.trim());
    if (count == null || count <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a number from 1 to 1000.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final state = BrickScope.read(context);
    final result = await state.addTestBricks(habitId, count);
    if (!mounted) return;
    setState(() => _isSaving = false);

    final suffix = result.capped ? ' Capped at 1000.' : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added ${result.added} test bricks. Total: ${result.totalPlaced}.$suffix',
        ),
      ),
    );
    if (result.added > 0 && mounted) {
      Navigator.of(
        context,
      ).pushNamed(BrickPlacedScreen.routeName, arguments: habitId);
    }
  }

  Future<void> _resetBrick(String habitId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reset placed bricks?'),
          content: Text(
            '$title will go back to zero placed bricks in this profile.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BrickColors.danger,
                foregroundColor: BrickColors.surface,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    final removed = await BrickScope.read(
      context,
    ).clearBrickCompletions(habitId);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Removed $removed placed bricks.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final habits = state.nonArchivedBricks;
    final selectedHabitId =
        _selectedHabitId ?? (habits.isEmpty ? null : habits.first.id);
    final selectedHabit = _selectedHabit(habits, selectedHabitId);
    final totalPlaced = selectedHabit == null
        ? 0
        : HabitProgressService.totalPlaced(selectedHabit, state.completions);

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
                Expanded(
                  child: Text(
                    'Testing',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            BrickCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Milestone Bricks',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add saved test placements to a brick, then preview the milestone screen. Total placed bricks are capped at 1000.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  if (habits.isEmpty)
                    Text(
                      'Create a brick first, then come back here.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    )
                  else ...[
                    DropdownButtonFormField<String>(
                      key: ValueKey(selectedHabitId),
                      initialValue: selectedHabitId,
                      decoration: const InputDecoration(
                        labelText: 'Brick',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final habit in habits)
                          DropdownMenuItem(
                            value: habit.id,
                            child: Text(habit.title),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedHabitId = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Current placed bricks: $totalPlaced / 1000',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _countController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'How many bricks to add',
                        hintText: '1 to 1000',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final count in const [
                          1,
                          3,
                          7,
                          10,
                          20,
                          40,
                          50,
                          66,
                          100,
                          125,
                          150,
                          175,
                          200,
                          225,
                          250,
                          275,
                          300,
                          325,
                          350,
                          365,
                          500,
                          1000,
                        ])
                          ActionChip(
                            label: Text('$count'),
                            onPressed: () {
                              _countController.text = '$count';
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    PrimaryBrickButton(
                      label: _isSaving ? 'Adding...' : 'Add and Preview',
                      icon: Icons.add_task_rounded,
                      onPressed: _isSaving || selectedHabitId == null
                          ? () {}
                          : () => _addTestBricks(selectedHabitId),
                    ),
                    const SizedBox(height: 12),
                    OutlineBrickButton(
                      label: 'Reset Selected Brick',
                      icon: Icons.restart_alt_rounded,
                      onPressed: selectedHabit == null
                          ? () {}
                          : () => _resetBrick(
                              selectedHabit.id,
                              selectedHabit.title,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Habit? _selectedHabit(List<Habit> habits, String? selectedHabitId) {
    if (selectedHabitId == null) return null;
    for (final habit in habits) {
      if (habit.id == selectedHabitId) return habit;
    }
    return null;
  }
}
