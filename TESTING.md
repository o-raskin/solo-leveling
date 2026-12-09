# Regression tests

Run the Swift Testing suite on an iPhone simulator with `scripts/run_regression_baseline.sh`. Run both suites and save coverage with:

```sh
RUN_UI_TESTS=1 ENABLE_COVERAGE=YES RESULT_BUNDLE_PATH=/tmp/solo-leveling.xcresult \
  scripts/run_regression_baseline.sh
```

Use a new result path for each run. Set `DESTINATION` explicitly to test a different simulator, such as an iPad. CI runs the two system Files picker tests on a separate simulator. Each job uploads its result bundle and coverage report. A failed test fails the workflow.

| Test layer | What it verifies |
| --- | --- |
| Unit | Scoring, rank progression, quest cadence, exercise identity, and timer and notification decisions. |
| Integration | The effects of editing and undoing a workout, rolling back activity, copying progress through a JSON file, reopening a store, and resetting progress. |
| UI | Starting, editing, saving and resuming a workout; logging cardio, recovery and penalties; browsing and correcting History; redeeming rewards; and opening backup and reset controls. |
| Accessibility and visual | Critical controls at large text sizes, launch timing, and screenshots attached to the Xcode result. |

Tests assert app behavior. DTOs, entities, and configurations have no dedicated tests. The raw Xcode line report includes instrumented files even when they have no dedicated tests.

## Device checks

Run these checks on test data before a release. Record the device, OS version, and result in the release notes.

| Check | Expected result |
| --- | --- |
| Rest timer on Lock Screen and Dynamic Island | Log a set, lock the phone, and check the countdown. Adjust rest and check the updated time. Skip or finish rest and confirm the activity disappears. Repeat with Live Activities disabled. |
| Notification permissions | Test with permission allowed and denied. The first set logs without a permission prompt. Enabling alerts in Settings can request permission. A rest alert appears once, and skipping rest cancels it. Changing the daily reminder leaves at most one scheduled reminder. |
| VoiceOver and Reduce Motion | Navigate the five tabs, the workout metric controls, and the History rollback action. Check that each control has a useful name and can be activated. Check that feedback speaks once and the interface respects Reduce Motion. |
| Visual review | Compare the result screenshots with the last accepted run on the same device and text size. Check for clipped values, lost actions, and overlapping controls on the compact phone and iPad. |
| Upgrade | On a test device or simulator, install the previous release and save a workout, cardio and quest, then install the new build over it. Confirm the records, XP and token balance persist and a new backup can be imported on a clean install. |
