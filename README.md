<div align="center">
  <img src="solo-leveling/Assets.xcassets/AppIcon.appiconset/icon3.png" width="112" height="112" alt="">
  <h1>Solo Leveling</h1>
  <p>A workout journal with quests, levels, and ranks.</p>
  <p><strong>iPhone and iPad</strong> · iOS 26.2+ · SwiftUI and SwiftData</p>
  <p><a href="#in-the-app">In the app</a> · <a href="#run-locally">Run locally</a> · <a href="#tests">Tests</a> · <a href="#project-map">Project map</a></p>
</div>

Solo Leveling gives you a strength plan, a place to log cardio, and a record of what you did each day. Start a workout from **Today**, log your sets, and check your last session when choosing a weight. If you need to stop, save the workout as a draft and pick it up later.

## In the app

| Screen | What you can do |
| --- | --- |
| **Today** | Start or resume a workout, log cardio or a rest day, and check this week's goals. |
| **Training** | Open the workout schedule and log weight, reps, or time. A rest timer can appear on the Lock Screen. |
| **Quests** | Check off daily and weekly goals, from drinking water to completing your planned training. |
| **History** | Browse sessions by date or activity type, correct logged sets, and undo supported entries. |
| **Profile** | See your rank, weekly XP, and records for each exercise or cardio activity. |

Workouts and quests earn **XP** (experience points). As you level up, your rank moves from **E** toward **S**. Some activities also earn **reward tokens**. Spend them in the **Token Exchange** on rewards such as a coffee break.

## Your data

Progress is stored locally with SwiftData. You can use the app without signing in. Open **Profile → Settings → Backups** to export a JSON file or import progress from one.

## Run locally

Use a Mac with Xcode and an iOS 26.2 or newer simulator runtime. The project has been built with Xcode 27.2 and uses Apple's frameworks without third-party packages.

```sh
open solo-leveling.xcodeproj
```

1. Select the **solo-leveling** scheme and an iPhone or iPad simulator.
2. Press **⌘R** to run. On first launch, the app sets up a training plan, quests, and rewards.

To run on a physical device, select your signing team for the app and the **RestTimerLiveActivityExtension** target.

## Tests

```sh
# Unit tests
scripts/run_regression_baseline.sh

# Unit and UI tests
RUN_UI_TESTS=1 scripts/run_regression_baseline.sh
```

The script picks an available iPhone simulator. The unit tests cover rules such as workout scoring, quest resets, and backup import. UI tests use isolated test data, including a temporary store for tests that relaunch the app.

See [Testing](TESTING.md) for coverage reports and device checks.

## Project map

| Path | What lives there |
| --- | --- |
| [`solo-leveling/Features/`](solo-leveling/Features/) | Screens and user flows, grouped by feature. |
| [`solo-leveling/Domain/`](solo-leveling/Domain/) | Scoring, ranks, quests, and progress calculations. |
| [`solo-leveling/AppCore/`](solo-leveling/AppCore/) | Navigation, workout drafts, local storage setup, and notifications. |
| [`solo-leveling/DesignSystem/`](solo-leveling/DesignSystem/) | Shared colors, type styles, and SwiftUI components. |
| [`RestTimerLiveActivityExtension/`](RestTimerLiveActivityExtension/) | The rest timer on the Lock Screen and Dynamic Island. |
| [`solo-levelingTests/`](solo-levelingTests/) and [`solo-levelingUITests/`](solo-levelingUITests/) | Unit tests and tests that drive the app's UI. |
