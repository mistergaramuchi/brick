import 'package:flutter/material.dart';

import '../../models/founder_supporter.dart';
import '../../repositories/founder_wall_repository.dart';
import '../../shared/widgets/brick_components.dart';
import '../../theme/brick_theme.dart';

class FoundersWallScreen extends StatefulWidget {
  const FoundersWallScreen({super.key, this.repository});

  static const routeName = '/founders-wall';

  final FounderWallRepository? repository;

  @override
  State<FoundersWallScreen> createState() => _FoundersWallScreenState();
}

class _FoundersWallScreenState extends State<FoundersWallScreen> {
  late final Stream<List<FounderSupporter>> _supporters;

  @override
  void initState() {
    super.initState();
    final repository = widget.repository ?? FirestoreFounderWallRepository();
    _supporters = repository.watchSupporters();
  }

  @override
  Widget build(BuildContext context) {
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
                    'Founders Wall',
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
                  const BrickIconTile(icon: Icons.foundation_rounded, size: 64),
                  const SizedBox(height: 22),
                  Text(
                    'Built by early supporters.',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Every wall goes up one brick at a time. These are the people helping Brick keep building.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            StreamBuilder<List<FounderSupporter>>(
              stream: _supporters,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _WallMessage(
                    icon: Icons.cloud_off_outlined,
                    title: 'The wall is unavailable right now.',
                    body: 'Please try again in a little while.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final supporters = snapshot.data!;
                if (supporters.isEmpty) {
                  return const _WallMessage(
                    icon: Icons.grid_view_rounded,
                    title: 'The first supporters will be listed here.',
                    body: 'Their names will appear as the wall begins to grow.',
                  );
                }

                return Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final supporter in supporters)
                      _FounderTile(supporter: supporter),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WallMessage extends StatelessWidget {
  const _WallMessage({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      child: Column(
        children: [
          Icon(icon, size: 34, color: BrickColors.sage),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: BrickColors.muted),
          ),
        ],
      ),
    );
  }
}

class _FounderTile extends StatelessWidget {
  const _FounderTile({required this.supporter});

  final FounderSupporter supporter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: BrickCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: BrickColors.softSage,
                shape: BoxShape.circle,
              ),
              child: Text(
                String.fromCharCode(
                  supporter.displayName.runes.first,
                ).toUpperCase(),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(color: BrickColors.sage),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              supporter.displayName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
      ),
    );
  }
}
