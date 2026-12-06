enum TimeFormatPreference { amPm, twentyFourHour }

enum FounderDisplayPreference { realName, nickname, anonymous }

enum BuilderVoice { steady, sarcastic, drill }

class AppSettings {
  const AppSettings({
    this.timeFormat = TimeFormatPreference.amPm,
    this.onboardingComplete = false,
    this.hasSeenIntro = false,
    this.notificationsEnabled = false,
    this.builderVoice = BuilderVoice.steady,
    this.preferLocalSession = false,
    this.showAuthOnLaunch = false,
    this.founderDisplayPreference = FounderDisplayPreference.anonymous,
    this.founderNickname,
  });

  final TimeFormatPreference timeFormat;
  final bool onboardingComplete;
  final bool hasSeenIntro;
  final bool notificationsEnabled;
  final BuilderVoice builderVoice;
  final bool preferLocalSession;
  final bool showAuthOnLaunch;
  final FounderDisplayPreference founderDisplayPreference;
  final String? founderNickname;

  AppSettings copyWith({
    TimeFormatPreference? timeFormat,
    bool? onboardingComplete,
    bool? hasSeenIntro,
    bool? notificationsEnabled,
    BuilderVoice? builderVoice,
    bool? preferLocalSession,
    bool? showAuthOnLaunch,
    FounderDisplayPreference? founderDisplayPreference,
    String? founderNickname,
  }) {
    return AppSettings(
      timeFormat: timeFormat ?? this.timeFormat,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      hasSeenIntro: hasSeenIntro ?? this.hasSeenIntro,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      builderVoice: builderVoice ?? this.builderVoice,
      preferLocalSession: preferLocalSession ?? this.preferLocalSession,
      showAuthOnLaunch: showAuthOnLaunch ?? this.showAuthOnLaunch,
      founderDisplayPreference:
          founderDisplayPreference ?? this.founderDisplayPreference,
      founderNickname: founderNickname ?? this.founderNickname,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'timeFormat': timeFormat.name,
      'onboardingComplete': onboardingComplete,
      'hasSeenIntro': hasSeenIntro,
      'notificationsEnabled': notificationsEnabled,
      'builderVoice': builderVoice.name,
      'preferLocalSession': preferLocalSession,
      'showAuthOnLaunch': showAuthOnLaunch,
      'founderDisplayPreference': founderDisplayPreference.name,
      'founderNickname': founderNickname,
    };
  }

  factory AppSettings.fromJson(Map<String, Object?> json) {
    return AppSettings(
      timeFormat: TimeFormatPreference.values.firstWhere(
        (value) => value.name == json['timeFormat'],
        orElse: () => TimeFormatPreference.amPm,
      ),
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
      hasSeenIntro:
          json['hasSeenIntro'] as bool? ??
          (json['onboardingComplete'] as bool? ?? false),
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? false,
      builderVoice: BuilderVoice.values.firstWhere(
        (value) => value.name == json['builderVoice'],
        orElse: () => BuilderVoice.steady,
      ),
      preferLocalSession: json['preferLocalSession'] as bool? ?? false,
      showAuthOnLaunch: json['showAuthOnLaunch'] as bool? ?? false,
      founderDisplayPreference: FounderDisplayPreference.values.firstWhere(
        (value) => value.name == json['founderDisplayPreference'],
        orElse: () => FounderDisplayPreference.anonymous,
      ),
      founderNickname: json['founderNickname'] as String?,
    );
  }
}
