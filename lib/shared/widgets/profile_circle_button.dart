import 'package:flutter/material.dart';

import '../../features/profile/profile_screen.dart';
import '../../services/habit_visuals.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';

class ProfileCircleButton extends StatelessWidget {
  const ProfileCircleButton({super.key, this.size = 54});

  final double size;

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    return Tooltip(
      message: 'Profile',
      child: GestureDetector(
        onTap: () => Navigator.of(context).pushNamed(ProfileScreen.routeName),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: BrickColors.softSage,
            shape: BoxShape.circle,
          ),
          child: Icon(
            HabitVisuals.iconForKey(state.profileIconKey),
            color: BrickColors.sage,
            size: size * .52,
          ),
        ),
      ),
    );
  }
}
