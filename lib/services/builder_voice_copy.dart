import '../models/app_settings.dart';
import '../models/habit.dart';

class BuilderVoiceCopy {
  const BuilderVoiceCopy._();

  static String label(BuilderVoice voice) {
    switch (voice) {
      case BuilderVoice.steady:
        return 'Steady';
      case BuilderVoice.sarcastic:
        return 'Sarcastic';
      case BuilderVoice.drill:
        return 'Drill';
    }
  }

  static String description(BuilderVoice voice) {
    switch (voice) {
      case BuilderVoice.steady:
        return 'Calm. Minimal. Direct.';
      case BuilderVoice.sarcastic:
        return 'Dry. Supportive. More character.';
      case BuilderVoice.drill:
        return 'Hard. Brief. No excuses.';
    }
  }

  static String completionLine({
    required BuilderVoice voice,
    required int streak,
    required int remaining,
  }) {
    if (voice == BuilderVoice.sarcastic) {
      final early = _sarcasticEarlyStreak(streak);
      if (early != null) return early;
    }

    switch (voice) {
      case BuilderVoice.steady:
        return 'Brick placed.\n$streak / 66.';
      case BuilderVoice.sarcastic:
        return 'Brick placed.\n$streak / 66. Future-you has fewer reasons to be annoyed.';
      case BuilderVoice.drill:
        return 'Brick placed.\n$streak done. $remaining left.';
    }
  }

  static String? milestoneLine({
    required BuilderVoice voice,
    required int streak,
  }) {
    final sarcastic = voice == BuilderVoice.sarcastic;
    switch (streak) {
      case 1:
        return sarcastic
            ? 'First brick placed.\nA civilization begins. Barely.'
            : 'First brick placed.';
      case 7:
        return sarcastic
            ? 'Seven in a row.\nCareful. This is starting to look like discipline.'
            : 'First week built.';
      case 14:
        return sarcastic
            ? 'Fourteen in a row.\nThe excuses are losing market share.'
            : 'The thread is forming.';
      case 30:
        return sarcastic
            ? 'Thirty in a row.\nAnnoyingly stable.'
            : 'The structure is visible.';
      case 45:
        return sarcastic
            ? 'Forty-five in a row.\nThe old you is getting outvoted.'
            : 'Friction is dropping.';
      case 66:
        return sarcastic
            ? 'Foundation built.\n66 in a row. Fine, that counts.'
            : 'Foundation built.\n66 bricks placed.';
      case 100:
        return sarcastic
            ? '100 bricks.\nThat is no longer an accident.'
            : '100 bricks placed.\nThis is no longer theoretical.';
      case 365:
        return sarcastic
            ? '365 bricks.\nA full year. The couch sends condolences.'
            : '365 bricks placed.\nThat is a year wall.';
    }
    return null;
  }

  static ({String title, String body}) smartReminder(BuilderVoice voice) {
    switch (voice) {
      case BuilderVoice.steady:
        return (title: 'Do not miss two.', body: "Place today's brick.");
      case BuilderVoice.sarcastic:
        return (
          title: 'One miss is human.',
          body: 'Two is you negotiating with the couch again. Place the brick.',
        );
      case BuilderVoice.drill:
        return (title: 'Missed yesterday.', body: 'Fix it today.');
    }
  }

  static ({String title, String body}) regularReminder(Habit habit) {
    return (title: 'Place Brick', body: habit.title);
  }

  static String? _sarcasticEarlyStreak(int streak) {
    switch (streak) {
      case 2:
        return '2 in a row.\nA towering monument. Come back at 10.';
      case 3:
        return '3 in a row.\nStatistically adorable. Continue.';
      case 5:
        return '5 in a row.\nThe habit has a pulse. Do not kill it.';
      case 10:
        return '10 in a row.\nFine. Now it is becoming suspiciously real.';
    }
    return null;
  }
}
