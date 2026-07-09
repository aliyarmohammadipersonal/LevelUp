# LevelUp — Repair & Completion Report

## Summary

Your existing `lib/` code is preserved as-is except for two real bugs fixed
inside it (below). Everything else in this report is newly generated
scaffolding built around your code: Android project, iOS project (minus one
file, explained below), Web target, CI pipeline, tests, and lint config.

**Package / bundle ID used everywhere:** `com.bigblackcat.levelup`
(BIGBLACKcat namespace, since that's your dev brand — change it in
`android/app/build.gradle.kts` and `ios/Runner/Info.plist` if you want
something else).

---

## ⚠️ Read this before you trust "it builds"

I do not have a Flutter SDK or network access to pub.dev / Google's Flutter
storage in this sandbox, so I could **not literally run**
`flutter pub get` / `flutter analyze` / `flutter build apk --release` here.
Everything below was built from a careful manual read of your code plus
current (July 2026) Flutter 3.44 tooling conventions — not a verified build.

Treat the GitHub Actions workflow as the real verification step: push this,
let it run, and it'll tell you definitively. I'd bet on it working, but
"I'd bet on it" and "I ran it" are different claims and you deserve the
honest one.

---

## Files preserved (untouched)

- All of `lib/` except the two line-fixes below
- `README.md`, `pubspec.yaml` (dependencies unchanged)

## Bugs fixed in your existing code

1. **`lib/core/database/app_database.dart` — real compile bug.**
   `Habits.frequency` was missing its trailing `()`:
   ```dart
   // before (broken — returns a function, not a column; breaks build_runner)
   TextColumn get frequency => text().withDefault(const Constant('daily'));
   // after
   TextColumn get frequency => text().withDefault(const Constant('daily'))();
   ```
   This would have failed at `dart run build_runner build` with a type error.

2. Same file, `actualEndTime` — cleaned up a stray nullable return type
   (`DateTimeColumn?` → `DateTimeColumn`) to match the rest of the schema.
   Not a compile error, just inconsistent style that's easy to trip over later.

## Files generated

**Android** (`android/`) — full project: Kotlin DSL Gradle scripts
(`build.gradle.kts` × 2, `settings.gradle.kts`), manifests (main/debug/profile),
`MainActivity.kt`, launch theme + splash resources, 5 densities of a generated
app icon in your blue palette (`#3B82F6`), Gradle wrapper (jar + scripts,
Gradle 8.10.2 / AGP 8.7.3 / Kotlin 2.1.0 — a deliberately one-notch-conservative
combo rather than bleeding-edge AGP 9, since your plugin set — Drift, sqlite3,
Riverpod, Supabase — is better tested against it), and notification permissions
pre-wired for the `flutter_local_notifications` dependency already in your
pubspec.

**iOS** (`ios/`) — `Info.plist`, `AppDelegate.swift`, `Podfile`,
`Runner-Bridging-Header.h`, xcconfig files, launch/main storyboards, and a
full `AppIcon.appiconset` (all 15 required sizes, generated from the same
branded icon). **Not included:** `Runner.xcodeproj/project.pbxproj` — see
`ios/README_XCODEPROJ.md`. That file is a large, order-sensitive format Xcode
itself generates and checksums; hand-typing it with no Xcode available to
open and verify it risks a project that looks done but won't actually open.
One command fixes it (`flutter create --platforms=ios .`), and it won't touch
anything already set up here.

**Web** (`web/`) — `index.html`, PWA `manifest.json`, favicon + icon set.
Plain text/HTML, safe to hand-write, no caveats here.

**Linux / macOS / Windows** — **not included.** Same reasoning as the iOS
project file: these targets need generated CMake/Xcode/MSVC project files
that I can't validate without their toolchains, and your app (fasting timer,
daily habit checklist) is a mobile-first product anyway — desktop wasn't on
your feature list. Each folder has a `README_REGENERATE.md` with the exact
one-line command if you ever want them.

**Project-level:** `analysis_options.yaml` (flutter_lints), `test/widget_test.dart`
(one smoke test — verifies the app boots and all four tab labels render),
`.gitignore` (expanded to standard Flutter conventions), `android/.gitignore`.

**CI:** `.github/workflows/flutter.yml` — checkout → install Flutter stable →
`pub get` → generate Drift code (`build_runner`) → `flutter analyze` →
`flutter test` → `flutter build apk --release` → uploads `LevelUp-release.apk`
as a build artifact. Release build is currently signed with the debug key so
it builds out of the box; swap in your own signing config before shipping to
a store or real users.

## Known gaps (from your own README, unchanged by me)

- `app_database.g.dart` still needs `dart run build_runner build` — the CI
  workflow does this automatically now, but locally you still need to run it
  once after `flutter pub get`.
- Vazirmatn font not bundled yet (no `assets/fonts` folder or `fonts:` block
  in `pubspec.yaml`).
- No Shamsi calendar, Supabase sync, or achievements — all still ⏳ per your
  own roadmap, not started.

## Recommended next steps

1. Push to GitHub, watch the Actions tab — that's your real "does it build" answer.
2. `flutter create --platforms=ios .` on a Mac to finish the iOS project.
3. Add Vazirmatn font files + `fonts:` block in `pubspec.yaml`.
4. Swap the debug signing config for a real upload keystore before any Play Store release.
