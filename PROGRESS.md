# Progress

## Done
- Reviewed `shia-calendar-agent-plan.md`
- Installed Flutter stable SDK **3.50.4** (Dart **3.14.4**) at `C:\src\flutter` and added `C:\src\flutter\bin` to User `PATH`
- Created `OPEN_QUESTIONS.md` and `.gitignore`
- Scaffolded `tools/generator/engine.py`, `tools/generator/test_engine.py`, `tools/generator/requirements.txt`, and `data/events_seed.psv`
- Created Python 3.12 virtual environment (`tools/generator/.venv`) via `uv` and installed `ephem==4.2.1`
- Verified `tools/generator/test_engine.py`: all 13 month starts `OK`, worst prayer time diff `{'fajr': 0, 'sunrise': 1, 'dhuhr': 1, 'maghrib': 0}` minutes
- Created Flutter project under `app/` (`--platforms=android,ios --project-name shia_calendar --org bh.shiacalendar`)
- Created planned `app/lib/` directories: `core/`, `data/`, `features/{month,day,events,settings}/`, `services/`
- Installed and pinned core packages in `app/pubspec.yaml` and `app/pubspec.lock`:
  - `flutter_riverpod: ^3.5.0`
  - `home_widget: ^0.11.0`
  - `flutter_local_notifications: ^23.2.0`
  - `timezone: ^0.11.2`
- Verified `flutter analyze` (No issues found!) and `flutter test` (All tests passed!)
- Initialized git repository and committed initial setup
- Phase 1: Added SQLite/data generator for 2027–2030, generated 365 `data/golden_2027.csv` rows, and bundled `app/assets/calendar.db`
- Verified all 13 2027 month starts against the engine
- Verified worst 2027 printed-prayer differences: Fajr 0, sunrise 1, Dhuhr 1, Maghrib 0 minutes
- Verified 51 database month rows and 71 bundled seed events
- Verified Flutter dependencies, analysis, and widget test suite
- Phase 2: Implemented pure Gregorian/Hijri resolver, 29/30-day month resolution, event/night logic, Quds Day, today/night behavior, override merge, Ed25519 override verification, bundled SQLite repository, and separate announcement override storage
- Added Phase 2 unit coverage for all 365 generated 2027 dates, year rollover, month changes, Quds Day, night-before events, override rejection, and announced month recalculation
- Verified full Flutter suite: 10 tests passed; `flutter analyze`: no issues
- Phase 3: Replaced the scaffold with an Arabic RTL month/day/events/settings shell, dark mode, large text, language direction, semantic labels, searchable events, prayer-times day view, and Riverpod app state
- Verified full Flutter suite: 11 tests passed; `flutter analyze`: no issues
- UI golden tests and 2 GB Android performance budgets remain pending because Android SDK and a physical target device are unavailable
- Phase 4: Added a pure notification queue scheduler, stable notification IDs, iOS 64-entry queueing with 54 prayer/10 event reservation, night-before scheduling, Android/iOS permission and platform adapter, Bahrain timezone scheduling, settings, and app-open rescheduling
- Added notification scheduler tests for stable IDs, night-before timing, iOS queue caps, and past-prayer filtering
- Verified full Flutter suite: 15 tests passed; `flutter analyze`: no issues
- Real Android reboot/exact-alarm testing and iOS device scheduling remain blocked by missing Android Studio, Android SDK, Xcode, and physical devices
- Phase 5: Added a pure 30-day widget snapshot, home_widget app-group bridge, Android RemoteViews provider and layout, Android midnight/boot/time-change refresh, exact/inexact alarm fallback, iOS app-group entitlement, and registered WidgetKit source/timeline target
- Added widget snapshot JSON, stale-data, and 30-day entry tests
- Verified full Flutter suite: 18 tests passed; `flutter analyze`: no issues
- Native Android/iOS build and 48-hour closed-app widget validation remain blocked because Android SDK and Xcode/device environments are unavailable
- Phase 6: Added signed CDN override download service, offline override store integration, app startup sync hooks, manual settings sync, Ed25519 admin signing tool, example override, privacy/store drafts, push-topic setup, and GitHub Actions CI
- Added override-sync HTTP and Ed25519 signing tests
- Verified Flutter suite: 21 tests passed; `flutter analyze`: no issues
- Verified signing tool test: 1 test passed
- Store publishing, Firebase setup, CDN signing key distribution, developer accounts, signing keys, and real beta distribution remain explicitly blocked on owner access

## Next
- Phase 6: Add CDN sync, signed overrides, push topic, admin signing tool, CI, privacy policy, store listings, and beta flow
- Later (Phase 6): Add Firebase packages (`firebase_core`, `firebase_messaging`) once Firebase project is created

## Blocked
- Android Studio / Android SDK not installed yet (needed to build/run Android APKs and bundles)
- Xcode / macOS required for iOS WidgetKit and iOS builds
- Owner confirmation still needed on `OPEN_QUESTIONS.md` (including final app name/org ID before release)
