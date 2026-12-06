import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets/brick_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';

class CoffeeScreen extends StatelessWidget {
  const CoffeeScreen({super.key});

  static const routeName = '/coffee';
  static final _coffeeUri = Uri.parse('https://buymeacoffee.com/almondapps');

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);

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
                    'Buy the Builder a Coffee',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 34),
            BrickCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrickIconTile(
                    icon: Icons.local_cafe_outlined,
                    color: BrickColors.softBlue,
                    size: 64,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Buy the Builder a Coffee',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Every wall goes up one brick at a time. Thanks for helping keep this project going.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'A verified coffee purchase includes one streak save.',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: BrickColors.sage),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      InfoPill(
                        label:
                            '${state.streakSaves} ${state.streakSaves == 1 ? 'streak save' : 'streak saves'} available',
                        icon: Icons.shield_outlined,
                      ),
                      if (kDebugMode)
                        InfoPill(
                          label:
                              '${state.supportPurchases.length} test purchases',
                          icon: Icons.receipt_long_outlined,
                          color: BrickColors.softBlue,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PrimaryBrickButton(
              label: 'Support on Buy Me a Coffee',
              icon: Icons.local_cafe_outlined,
              color: BrickColors.softBlue,
              onPressed: () async {
                var launched = false;
                try {
                  launched = await launchUrl(
                    _coffeeUri,
                    mode: LaunchMode.externalApplication,
                  );
                } catch (_) {
                  launched = false;
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      launched
                          ? 'Opening Buy Me a Coffee.'
                          : 'Buy Me a Coffee could not be opened.',
                    ),
                  ),
                );
              },
            ),
            if (kDebugMode) ...[
              const SizedBox(height: 12),
              OutlineBrickButton(
                label: 'Simulate successful purchase',
                icon: Icons.science_outlined,
                onPressed: () async {
                  await BrickScope.read(context).buyCoffee();
                  if (!context.mounted) return;
                  final saves = BrickScope.read(context).streakSaves;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Test purchase complete. $saves ${saves == 1 ? 'streak save' : 'streak saves'} available.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
