import 'package:flutter/material.dart';

import '../theme/brick_theme.dart';

class HabitIconChoice {
  const HabitIconChoice({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;
}

class HabitColorChoice {
  const HabitColorChoice({
    required this.key,
    required this.label,
    required this.color,
  });

  final String key;
  final String label;
  final Color color;
}

class _ActivityIconRule {
  const _ActivityIconRule(this.iconKey, this.keywords);

  final String iconKey;
  final List<String> keywords;
}

class HabitVisuals {
  const HabitVisuals._();

  static const defaultProfileIconKey = 'builder';

  static const habitIconChoices = [
    HabitIconChoice(
      key: 'brick',
      label: 'Brick',
      icon: Icons.view_in_ar_rounded,
    ),
    HabitIconChoice(key: 'write', label: 'Write', icon: Icons.edit_rounded),
    HabitIconChoice(key: 'book', label: 'Read', icon: Icons.menu_book_rounded),
    HabitIconChoice(key: 'study', label: 'Study', icon: Icons.school_rounded),
    HabitIconChoice(
      key: 'run',
      label: 'Run',
      icon: Icons.directions_run_rounded,
    ),
    HabitIconChoice(
      key: 'walk',
      label: 'Walk',
      icon: Icons.directions_walk_rounded,
    ),
    HabitIconChoice(
      key: 'lift',
      label: 'Lift',
      icon: Icons.fitness_center_rounded,
    ),
    HabitIconChoice(
      key: 'bike',
      label: 'Bike',
      icon: Icons.directions_bike_rounded,
    ),
    HabitIconChoice(key: 'swim', label: 'Swim', icon: Icons.pool_rounded),
    HabitIconChoice(
      key: 'yoga',
      label: 'Yoga',
      icon: Icons.self_improvement_rounded,
    ),
    HabitIconChoice(
      key: 'water',
      label: 'Water',
      icon: Icons.water_drop_outlined,
    ),
    HabitIconChoice(key: 'sleep', label: 'Sleep', icon: Icons.bedtime_rounded),
    HabitIconChoice(key: 'food', label: 'Food', icon: Icons.restaurant_rounded),
    HabitIconChoice(key: 'leaf', label: 'Calm', icon: Icons.spa_rounded),
    HabitIconChoice(
      key: 'music',
      label: 'Music',
      icon: Icons.music_note_rounded,
    ),
    HabitIconChoice(
      key: 'instrument',
      label: 'Practice',
      icon: Icons.piano_rounded,
    ),
    HabitIconChoice(key: 'art', label: 'Art', icon: Icons.palette_rounded),
    HabitIconChoice(
      key: 'camera',
      label: 'Photo',
      icon: Icons.photo_camera_rounded,
    ),
    HabitIconChoice(key: 'code', label: 'Code', icon: Icons.code_rounded),
    HabitIconChoice(
      key: 'work',
      label: 'Work',
      icon: Icons.work_outline_rounded,
    ),
    HabitIconChoice(key: 'money', label: 'Money', icon: Icons.savings_rounded),
    HabitIconChoice(key: 'home', label: 'Home', icon: Icons.home_rounded),
    HabitIconChoice(
      key: 'clean',
      label: 'Clean',
      icon: Icons.cleaning_services_rounded,
    ),
    HabitIconChoice(
      key: 'calendar',
      label: 'Plan',
      icon: Icons.event_note_rounded,
    ),
    HabitIconChoice(key: 'phone', label: 'Call', icon: Icons.phone_rounded),
    HabitIconChoice(key: 'people', label: 'People', icon: Icons.groups_rounded),
    HabitIconChoice(
      key: 'heart',
      label: 'Health',
      icon: Icons.favorite_rounded,
    ),
    HabitIconChoice(
      key: 'medical',
      label: 'Medicine',
      icon: Icons.medication_rounded,
    ),
    HabitIconChoice(key: 'brush', label: 'Care', icon: Icons.brush_rounded),
    HabitIconChoice(
      key: 'tooth',
      label: 'Dental',
      icon: Icons.sentiment_satisfied_alt_rounded,
    ),
    HabitIconChoice(
      key: 'pray',
      label: 'Reflect',
      icon: Icons.volunteer_activism_rounded,
    ),
    HabitIconChoice(
      key: 'language',
      label: 'Language',
      icon: Icons.translate_rounded,
    ),
    HabitIconChoice(key: 'garden', label: 'Garden', icon: Icons.yard_rounded),
    HabitIconChoice(key: 'pet', label: 'Pet', icon: Icons.pets_rounded),
    HabitIconChoice(
      key: 'travel',
      label: 'Travel',
      icon: Icons.flight_takeoff_rounded,
    ),
    HabitIconChoice(
      key: 'mountain',
      label: 'Outdoors',
      icon: Icons.terrain_rounded,
    ),
    HabitIconChoice(
      key: 'compass',
      label: 'Explore',
      icon: Icons.explore_rounded,
    ),
    HabitIconChoice(key: 'star', label: 'Star', icon: Icons.star_rounded),
    HabitIconChoice(key: 'bolt', label: 'Energy', icon: Icons.bolt_rounded),
    HabitIconChoice(
      key: 'spark',
      label: 'Spark',
      icon: Icons.auto_awesome_rounded,
    ),
  ];

  static const profileIconKeys = [
    'builder',
    ...[
      'brick',
      'leaf',
      'write',
      'run',
      'book',
      'water',
      'spark',
      'mountain',
      'compass',
      'star',
      'bolt',
    ],
  ];

  static List<String> get habitIconKeys {
    return [for (final choice in habitIconChoices) choice.key];
  }

  static const habitColorChoices = [
    HabitColorChoice(key: 'sage', label: 'Sage', color: BrickColors.sage),
    HabitColorChoice(
      key: 'blue',
      label: 'Soft blue',
      color: BrickColors.softBlue,
    ),
    HabitColorChoice(key: 'sand', label: 'Warm sand', color: Color(0xFFEFDCC4)),
    HabitColorChoice(
      key: 'lilac',
      label: 'Dusty lilac',
      color: Color(0xFFCBB8D8),
    ),
    HabitColorChoice(
      key: 'clay',
      label: 'Muted clay',
      color: Color(0xFFD29A85),
    ),
    HabitColorChoice(key: 'slate', label: 'Slate', color: Color(0xFF87949A)),
    HabitColorChoice(key: 'teal', label: 'Sea glass', color: Color(0xFF8DB9B0)),
    HabitColorChoice(
      key: 'rose',
      label: 'Dusty rose',
      color: Color(0xFFD6A9AD),
    ),
  ];

  static List<String> get habitColorKeys {
    return [for (final choice in habitColorChoices) choice.key];
  }

  static String iconKeyForAction(String actionText) {
    final action = actionText.toLowerCase();
    for (final rule in _activityIconRules) {
      if (_containsAny(action, rule.keywords)) return rule.iconKey;
    }
    return 'brick';
  }

  static IconData iconForKey(String key) {
    if (key == 'builder') return Icons.person_rounded;
    for (final choice in habitIconChoices) {
      if (choice.key == key) return choice.icon;
    }
    return Icons.view_in_ar_rounded;
  }

  static String labelForIconKey(String key) {
    if (key == 'builder') return 'Builder';
    for (final choice in habitIconChoices) {
      if (choice.key == key) return choice.label;
    }
    return 'Brick';
  }

  static Color colorForKey(String key) {
    for (final choice in habitColorChoices) {
      if (choice.key == key) return choice.color;
    }
    return BrickColors.sage;
  }

  static String labelForColorKey(String key) {
    for (final choice in habitColorChoices) {
      if (choice.key == key) return choice.label;
    }
    return 'Sage';
  }

  static String firstAvailableColorKey({
    String? preferredKey,
    Iterable<String> usedKeys = const [],
  }) {
    final used = usedKeys.toSet();
    if (preferredKey != null &&
        habitColorKeys.contains(preferredKey) &&
        !used.contains(preferredKey)) {
      return preferredKey;
    }
    for (final choice in habitColorChoices) {
      if (!used.contains(choice.key)) return choice.key;
    }
    return habitColorChoices.first.key;
  }

  static bool _containsAny(String value, List<String> candidates) {
    return candidates.any(value.contains);
  }

  static const _activityIconRules = [
    _ActivityIconRule('write', [
      'write',
      'journal',
      'diary',
      'note',
      'notes',
      'draft',
      'blog',
      'poem',
      'poetry',
      'novel',
      'essay',
      'script',
      'newsletter',
      'morning pages',
    ]),
    _ActivityIconRule('book', [
      'read',
      'book',
      'pages',
      'chapter',
      'kindle',
      'article',
      'library',
    ]),
    _ActivityIconRule('study', [
      'study',
      'learn',
      'course',
      'class',
      'lecture',
      'lesson',
      'homework',
      'research',
      'flashcard',
      'anki',
    ]),
    _ActivityIconRule('language', [
      'language',
      'spanish',
      'french',
      'german',
      'icelandic',
      'english',
      'duolingo',
      'vocabulary',
      'grammar',
    ]),
    _ActivityIconRule('lift', [
      'lift',
      'lifting',
      'weight',
      'weights',
      'gym',
      'strength',
      'squat',
      'bench',
      'deadlift',
      'pushup',
      'push-up',
      'pullup',
      'pull-up',
      'kettlebell',
      'barbell',
      'dumbbell',
    ]),
    _ActivityIconRule('run', [
      'run',
      'running',
      'jog',
      'jogging',
      'cardio',
      'sprint',
      'treadmill',
      'exercise',
      'workout',
      'move',
    ]),
    _ActivityIconRule('walk', [
      'walk',
      'walking',
      'steps',
      'stroll',
      'commute',
    ]),
    _ActivityIconRule('bike', ['bike', 'bicycle', 'cycling', 'cycle']),
    _ActivityIconRule('swim', ['swim', 'swimming', 'pool']),
    _ActivityIconRule('yoga', [
      'yoga',
      'stretch',
      'mobility',
      'pilates',
      'breathwork',
    ]),
    _ActivityIconRule('leaf', [
      'meditate',
      'meditation',
      'mindful',
      'mindfulness',
      'breathe',
      'breathing',
      'calm',
      'therapy',
      'gratitude',
      'reflect',
    ]),
    _ActivityIconRule('water', ['water', 'hydrate', 'hydration', 'drink']),
    _ActivityIconRule('sleep', [
      'sleep',
      'bed',
      'bedtime',
      'wake',
      'wake up',
      'nap',
      'rest',
    ]),
    _ActivityIconRule('food', [
      'cook',
      'cooking',
      'meal',
      'eat',
      'protein',
      'breakfast',
      'lunch',
      'dinner',
      'vegetable',
      'fruit',
      'fast',
      'nutrition',
    ]),
    _ActivityIconRule('music', [
      'music',
      'sing',
      'singing',
      'song',
      'choir',
      'listen',
    ]),
    _ActivityIconRule('instrument', [
      'piano',
      'guitar',
      'saxophone',
      'violin',
      'drum',
      'bass',
      'flute',
      'trumpet',
      'practice',
    ]),
    _ActivityIconRule('art', [
      'draw',
      'drawing',
      'paint',
      'painting',
      'sketch',
      'design',
      'illustrate',
    ]),
    _ActivityIconRule('camera', [
      'photo',
      'photography',
      'camera',
      'film',
      'video',
      'record',
    ]),
    _ActivityIconRule('code', [
      'code',
      'coding',
      'program',
      'programming',
      'debug',
      'ship',
      'build app',
    ]),
    _ActivityIconRule('work', [
      'work',
      'email',
      'inbox',
      'meeting',
      'sales',
      'client',
      'deep work',
    ]),
    _ActivityIconRule('money', [
      'budget',
      'save',
      'saving',
      'money',
      'invest',
      'invoice',
      'expense',
      'finance',
    ]),
    _ActivityIconRule('home', ['home', 'chores', 'laundry', 'dishes']),
    _ActivityIconRule('clean', [
      'clean',
      'tidy',
      'declutter',
      'vacuum',
      'organize',
      'make bed',
    ]),
    _ActivityIconRule('calendar', [
      'plan',
      'planning',
      'schedule',
      'review',
      'weekly review',
      'calendar',
    ]),
    _ActivityIconRule('phone', ['call', 'text', 'message', 'reply', 'phone']),
    _ActivityIconRule('people', [
      'friend',
      'family',
      'date',
      'community',
      'social',
      'mentor',
    ]),
    _ActivityIconRule('heart', [
      'health',
      'heart',
      'blood pressure',
      'therapy',
      'doctor',
    ]),
    _ActivityIconRule('medical', [
      'medicine',
      'medication',
      'pill',
      'vitamin',
      'supplement',
    ]),
    _ActivityIconRule('brush', [
      'skincare',
      'shower',
      'shave',
      'groom',
      'makeup',
    ]),
    _ActivityIconRule('tooth', ['teeth', 'tooth', 'brush teeth', 'floss']),
    _ActivityIconRule('pray', [
      'pray',
      'prayer',
      'church',
      'spiritual',
      'devotion',
      'bible',
    ]),
    _ActivityIconRule('garden', ['garden', 'plants', 'plant', 'yard']),
    _ActivityIconRule('pet', ['dog', 'cat', 'pet', 'walk dog']),
    _ActivityIconRule('travel', ['travel', 'drive', 'flight', 'commute']),
    _ActivityIconRule('mountain', ['hike', 'hiking', 'climb', 'outdoors']),
    _ActivityIconRule('bolt', ['energy', 'focus', 'power', 'discipline']),
  ];
}
