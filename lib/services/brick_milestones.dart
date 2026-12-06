import '../models/app_settings.dart';

enum BrickMilestoneTier {
  normal,
  firstBrick,
  threadStarted,
  firstWeek,
  foundationStarted,
  takingShape,
  wallsRising,
  bronzeBuilder,
  foundationComplete,
  silverBuilder,
  goldBuilder,
  oneYear,
  platinumBuilder,
  landmark,
}

class BrickMilestonePresentation {
  const BrickMilestonePresentation({
    required this.tier,
    required this.count,
    required this.title,
    required this.line,
    required this.imageAsset,
    required this.isMilestone,
  });

  final BrickMilestoneTier tier;
  final int count;
  final String title;
  final String line;
  final String imageAsset;
  final bool isMilestone;
}

class BrickMilestones {
  const BrickMilestones._();

  static const generatedMilestoneAsset = 'lib/other/milestones/1.png';
  static const _minimumMilestoneCount = 1;

  static const milestoneCounts = {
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
  };

  static bool isMilestoneCount(int count) => milestoneCounts.contains(count);

  static BrickMilestonePresentation presentationFor({
    required int count,
    required BuilderVoice voice,
  }) {
    final tier = _tierFor(count);
    final isMilestone = milestoneCounts.contains(count);
    return BrickMilestonePresentation(
      tier: tier,
      count: count,
      title: _titleFor(tier, count: count, isMilestone: isMilestone),
      line: _lineFor(tier: tier, count: count, voice: voice),
      imageAsset: _imageAssetFor(count),
      isMilestone: isMilestone,
    );
  }

  static String _imageAssetFor(int count) {
    final artCount = _artCountFor(count);
    return 'lib/other/milestones/$artCount.png';
  }

  static int _artCountFor(int count) {
    var best = _minimumMilestoneCount;
    for (final milestone in milestoneCounts) {
      if (milestone <= count && milestone > best) best = milestone;
    }
    return best;
  }

  static BrickMilestoneTier _tierFor(int count) {
    switch (count) {
      case 1:
        return BrickMilestoneTier.firstBrick;
      case 3:
        return BrickMilestoneTier.threadStarted;
      case 7:
        return BrickMilestoneTier.firstWeek;
      case 10:
        return BrickMilestoneTier.foundationStarted;
      case 20:
        return BrickMilestoneTier.takingShape;
      case 40:
        return BrickMilestoneTier.wallsRising;
      case 50:
        return BrickMilestoneTier.bronzeBuilder;
      case 66:
        return BrickMilestoneTier.foundationComplete;
      case 100:
        return BrickMilestoneTier.silverBuilder;
      case 200:
        return BrickMilestoneTier.goldBuilder;
      case 365:
        return BrickMilestoneTier.oneYear;
      case 500:
        return BrickMilestoneTier.platinumBuilder;
      case 1000:
        return BrickMilestoneTier.landmark;
      default:
        return BrickMilestoneTier.normal;
    }
  }

  static String _titleFor(
    BrickMilestoneTier tier, {
    required int count,
    required bool isMilestone,
  }) {
    switch (tier) {
      case BrickMilestoneTier.normal:
        if (isMilestone) return '$count bricks placed.';
        return 'Brick placed.';
      case BrickMilestoneTier.firstBrick:
        return 'The First Brick';
      case BrickMilestoneTier.threadStarted:
        return 'Thread started.';
      case BrickMilestoneTier.firstWeek:
        return 'First week';
      case BrickMilestoneTier.foundationStarted:
        return 'Foundation started.';
      case BrickMilestoneTier.takingShape:
        return 'Taking shape.';
      case BrickMilestoneTier.wallsRising:
        return 'Walls rising.';
      case BrickMilestoneTier.bronzeBuilder:
        return 'Bronze Builder.';
      case BrickMilestoneTier.foundationComplete:
        return 'Foundation complete.';
      case BrickMilestoneTier.silverBuilder:
        return 'Silver Builder.';
      case BrickMilestoneTier.goldBuilder:
        return 'Gold Builder.';
      case BrickMilestoneTier.oneYear:
        return 'One year.';
      case BrickMilestoneTier.platinumBuilder:
        return 'Platinum Builder.';
      case BrickMilestoneTier.landmark:
        return 'Landmark built.';
    }
  }

  static String _lineFor({
    required BrickMilestoneTier tier,
    required int count,
    required BuilderVoice voice,
  }) {
    final fixedLine = _fixedLineFor(tier);
    if (fixedLine != null) return fixedLine;

    if (tier == BrickMilestoneTier.normal) {
      switch (voice) {
        case BuilderVoice.steady:
          return 'Keep the thread.';
        case BuilderVoice.sarcastic:
          return 'Future-you has fewer complaints.';
        case BuilderVoice.drill:
          return 'Back tomorrow.';
      }
    }

    switch (voice) {
      case BuilderVoice.steady:
        return _steadyLine(tier, count);
      case BuilderVoice.sarcastic:
        return _sarcasticLine(tier, count);
      case BuilderVoice.drill:
        return _drillLine(tier, count);
    }
  }

  static String? _fixedLineFor(BrickMilestoneTier tier) {
    switch (tier) {
      case BrickMilestoneTier.firstBrick:
        return 'Build your future self';
      case BrickMilestoneTier.threadStarted:
        return "You're on your way";
      case BrickMilestoneTier.firstWeek:
        return 'Your community of selves is growing.';
      case BrickMilestoneTier.normal:
      case BrickMilestoneTier.foundationStarted:
      case BrickMilestoneTier.takingShape:
      case BrickMilestoneTier.wallsRising:
      case BrickMilestoneTier.bronzeBuilder:
      case BrickMilestoneTier.foundationComplete:
      case BrickMilestoneTier.silverBuilder:
      case BrickMilestoneTier.goldBuilder:
      case BrickMilestoneTier.oneYear:
      case BrickMilestoneTier.platinumBuilder:
      case BrickMilestoneTier.landmark:
        return null;
    }
  }

  static String _steadyLine(BrickMilestoneTier tier, int count) {
    switch (tier) {
      case BrickMilestoneTier.firstBrick:
        return 'The structure starts here.';
      case BrickMilestoneTier.threadStarted:
        return '3 bricks placed.';
      case BrickMilestoneTier.firstWeek:
        return '7 bricks in a row.';
      case BrickMilestoneTier.foundationStarted:
        return '10 bricks. 56 to go.';
      case BrickMilestoneTier.takingShape:
        return 'The structure is taking shape.';
      case BrickMilestoneTier.wallsRising:
        return 'The habit has structure now.';
      case BrickMilestoneTier.foundationComplete:
        return 'You built your first habit foundation.';
      case BrickMilestoneTier.oneYear:
        return 'You showed up for a full year.';
      case BrickMilestoneTier.landmark:
        return '1000 bricks placed.';
      case BrickMilestoneTier.normal:
      case BrickMilestoneTier.bronzeBuilder:
      case BrickMilestoneTier.silverBuilder:
      case BrickMilestoneTier.goldBuilder:
      case BrickMilestoneTier.platinumBuilder:
        return '$count bricks in a row.';
    }
  }

  static String _sarcasticLine(BrickMilestoneTier tier, int count) {
    switch (tier) {
      case BrickMilestoneTier.firstBrick:
        return 'A civilization begins. Barely.';
      case BrickMilestoneTier.threadStarted:
        return "That's a thread. Do not break it.";
      case BrickMilestoneTier.firstWeek:
        return "You're officially a week-ahead-of-yesterday person.";
      case BrickMilestoneTier.foundationStarted:
        return 'Fine. This is becoming suspiciously real.';
      case BrickMilestoneTier.takingShape:
        return 'Careful. This is starting to look like discipline.';
      case BrickMilestoneTier.wallsRising:
        return 'The old excuses are losing market share.';
      case BrickMilestoneTier.foundationComplete:
        return '66 in a row. Fine, that counts.';
      case BrickMilestoneTier.oneYear:
        return 'A full year. The couch sends condolences.';
      case BrickMilestoneTier.landmark:
        return 'That is no longer an accident.';
      case BrickMilestoneTier.normal:
      case BrickMilestoneTier.bronzeBuilder:
      case BrickMilestoneTier.silverBuilder:
      case BrickMilestoneTier.goldBuilder:
      case BrickMilestoneTier.platinumBuilder:
        return 'Careful. This is starting to look like discipline.';
    }
  }

  static String _drillLine(BrickMilestoneTier tier, int count) {
    switch (tier) {
      case BrickMilestoneTier.firstBrick:
        return 'One down. Back tomorrow.';
      case BrickMilestoneTier.threadStarted:
        return 'Three down. Keep going.';
      case BrickMilestoneTier.firstWeek:
        return "One week. Don't break it.";
      case BrickMilestoneTier.foundationStarted:
        return '10 done. Maintain it.';
      case BrickMilestoneTier.takingShape:
        return '20 done. Continue.';
      case BrickMilestoneTier.wallsRising:
        return '40 done. Stay on it.';
      case BrickMilestoneTier.foundationComplete:
        return '66 done. Keep building.';
      case BrickMilestoneTier.oneYear:
        return '365 done. Continue.';
      case BrickMilestoneTier.landmark:
        return '1000 done. Stand by it.';
      case BrickMilestoneTier.normal:
      case BrickMilestoneTier.bronzeBuilder:
      case BrickMilestoneTier.silverBuilder:
      case BrickMilestoneTier.goldBuilder:
      case BrickMilestoneTier.platinumBuilder:
        return '$count done. Maintain it.';
    }
  }
}
