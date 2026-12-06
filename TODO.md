## TODO

- Backend access for manual generation of diff messages based on personality
    - later stages, ai generated

Set it up as **remote content definitions**, not remote app logic.

The app should still know how to render a milestone. Firebase should tell it **what milestone exists**, **when it triggers**, **what copy to use**, and **which illustration asset to load**.

Use this split:

```text
Flutter app
- milestone renderer
- trigger engine
- fallback hardcoded baseline milestones
- local cache

Firebase
- milestone definitions
- copy variants
- asset URLs
- active/inactive flags
- seasonal themes
- priority rules
```

The cleanest Firebase setup:

```text
Firestore collection:
milestones

Firebase Storage:
milestone illustration images

Remote Config:
version number / feature flags / kill switches
```

Firestore document example:

```json
{
  "id": "milestone_010_foundation_started",
  "type": "count_milestone",
  "trigger": {
    "metric": "streak_count",
    "operator": "==",
    "value": 10
  },
  "title": "Foundation started.",
  "numberLabel": "10",
  "subcopy": "10 bricks. 56 to go.",
  "builderVoice": {
    "steady": "10 bricks placed.",
    "warm": "You kept showing up.",
    "sarcastic": "Careful. This is starting to look like a structure.",
    "drill": "10 done. Continue."
  },
  "asset": {
    "backgroundUrl": "gs://brick-assets/milestones/foundation_010.png",
    "shareBackgroundUrl": "gs://brick-assets/share/foundation_010_story.png"
  },
  "theme": {
    "primaryColor": "#8AA27A",
    "accentColor": "#DCE7EF",
    "backgroundColor": "#F7F5F1"
  },
  "display": {
    "priority": 100,
    "showOnce": true,
    "shareEnabled": true,
    "animationKey": "dust_settle"
  },
  "status": "active",
  "minAppVersion": "1.0.0",
  "contentVersion": 1,
  "updatedAt": "2026-07-09T00:00:00Z"
}
```

For milestones like 1, 3, 7, 10, 20, etc., the app checks user progress after a brick is placed.

Pseudo logic:

```dart
final progress = userHabit.currentStreak;

final milestones = await milestoneRepository.getActiveMilestones();

final unlocked = milestones.where((m) {
  return m.trigger.metric == 'streak_count'
      && m.trigger.operator == '=='
      && progress == m.trigger.value
      && !userHasSeen(m.id);
}).toList();

unlocked.sortByPriority();

showMilestone(unlocked.first);
```

Use a `user_milestone_events` collection to avoid showing the same milestone again:

```text
users/{userId}/milestone_events/{milestoneId}
```

Example document:

```json
{
  "milestoneId": "milestone_010_foundation_started",
  "habitId": "habit_stronger",
  "unlockedAt": "2026-07-09T12:00:00Z",
  "streakValue": 10,
  "wasShared": false
}
```

So the flow becomes:

```text
User places brick
↓
App updates streak
↓
App checks cached milestone definitions
↓
Milestone trigger matches
↓
App writes milestone event
↓
App displays native UI using remote copy + asset
```

Important: do not let Firebase decide everything live at runtime. The app should have a local milestone engine. Firebase supplies content.

That prevents bad remote data from breaking the app.

Recommended collections:

```text
milestones
seasonal_themes
special_moments
users/{userId}/milestone_events
```

For holiday skins later:

```json
{
  "id": "winter_holiday",
  "type": "seasonal_theme",
  "activeFrom": "2026-12-20",
  "activeTo": "2026-12-31",
  "assetSuffix": "_winter",
  "priority": 20,
  "shareOnly": false
}
```

Then the renderer can resolve:

```text
milestone_066_foundation_complete
+
winter_holiday active
=
use foundation_066_winter.png if available
else use foundation_066.png
```

You need fallback rules.

Essential safeguards:

```text
1. Cache milestones locally.
2. Ship default milestones inside the app.
3. Validate Firestore data before rendering.
4. Use minAppVersion.
5. Use active/inactive status.
6. Use priority if multiple milestones trigger.
7. Track shown milestones per user.
8. Never rely on remote text inside generated images.
9. Use Firebase Storage for assets, Firestore for metadata.
10. Use Remote Config for global switches.
```

Best MVP version:

Hardcode the renderer and trigger types:

```text
count_milestone
streak_milestone
calendar_moment
seasonal_skin
habit_anniversary
```

Then Firebase can add new milestones only within those known types.

That means you can add:

```text
125
150
175
New Year card
Winter skin
500 milestone
```

without an app update, as long as they use existing trigger types and layout types.

Do not allow arbitrary remote code or overly flexible trigger expressions. Keep the schema boring and strict. That makes it safe.
