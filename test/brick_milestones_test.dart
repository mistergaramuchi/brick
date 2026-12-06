import 'package:brick/models/app_settings.dart';
import 'package:brick/services/brick_milestones.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('milestone presentation uses exact uploaded artwork', () {
    final presentation = BrickMilestones.presentationFor(
      count: 125,
      voice: BuilderVoice.steady,
    );

    expect(presentation.isMilestone, true);
    expect(presentation.title, '125 bricks placed.');
    expect(presentation.imageAsset, 'lib/other/milestones/125.png');
  });

  test('non-milestone presentation falls back to first artwork', () {
    final presentation = BrickMilestones.presentationFor(
      count: 2,
      voice: BuilderVoice.steady,
    );

    expect(presentation.isMilestone, false);
    expect(presentation.title, 'Brick placed.');
    expect(presentation.imageAsset, 'lib/other/milestones/1.png');
  });

  test('non-milestone presentation uses latest achieved artwork', () {
    final presentation = BrickMilestones.presentationFor(
      count: 126,
      voice: BuilderVoice.steady,
    );

    expect(presentation.isMilestone, false);
    expect(presentation.title, 'Brick placed.');
    expect(presentation.imageAsset, 'lib/other/milestones/125.png');
  });
}
