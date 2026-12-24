# xLock

**An offline-first personal discipline app for Android, built with Flutter.**

xLock is a personal operating system for consistency. It is more than a habit tracker. It organises each day around four "pillars" (Focus, Faith, Body and an optional Recovery pillar), keeps a composite streak of days where every enabled pillar was completed, and drives the day with native alarms, hourly check-ins and a rule-based coaching engine. Everything stays on the device: there is no account, no login and no server.

I built it for myself first, to replace willpower with systems.

**Live web demo:** https://adeshaq.github.io/xlock/
(This is a preview of the UI. Alarms, notifications, focus lock, voice notes and home-screen widgets are Android features and do nothing in the browser.)

---

## Screenshots

| Onboarding | Home | Focus |
|---|---|---|
| ![Onboarding](docs/screenshots/01-onboarding.webp) | ![Home dashboard](docs/screenshots/02-home.webp) | ![Focus pillar](docs/screenshots/03-focus.webp) |

| Faith | Gym mode | Settings |
|---|---|---|
| ![Faith pillar](docs/screenshots/04-faith.webp) | ![Arena workout](docs/screenshots/05-workout.webp) | ![Settings](docs/screenshots/06-settings.webp) |

---

## Features

### Home and streaks
- **Composite streak:** a day counts as "locked in" only when every enabled pillar is complete. The home ring shows the streak and today's progress.
- **To-do for tomorrow:** set nightly priorities with a "Plan tonight" flow, with a history of past to-dos.
- **Coaching engine ("The Brain"):** rule-based coaching that reads the day's logs and tells you what to do next. It runs locally, with no AI service.
- **Heatmap calendar, weekly reports, XP and milestone badges** (day 1 through day 365) with an unlock modal and confetti.
- **Daily assessment and evening evaluation** prompts to close the day.

### Focus pillar (mental)
- Pomodoro timer with preset blocks from 5 to 60 minutes. On Android it can pin the app with kiosk mode so you can't switch away during a session.
- Learning commitments with daily practice toggles and streaks.
- A reading log and a library of completed books.

### Faith pillar (spiritual)
- Scheduled morning and evening prayer windows with one-tap logging.
- A daily spiritual check-in (how the conversation with God went, what you felt, what's in the way) and a history timeline.
- A faith streak counter and fasting tracking.

### Body pillar (physical)
- **Arena Workout (gym mode):** Push / Pull / Legs / Core / Forearms splits, per-exercise sets and rep ranges, progressive-overload targets, a rest timer, history, and exercise demo GIFs (loaded from public, key-less exercise databases, with bundled GIFs for offline use).
- Rep counters for push-ups and hand grips, hydration tracking with reminders, a food log and custom metrics.

### Recovery pillar (optional, off by default)
- A clean-day streak, a 3-minute urge-surf breathing timer and HALT (Hungry, Angry, Lonely, Tired) check-ins.
- An emergency "flee" overlay, a quick call or SMS to an accountability contact, and a declaration read aloud with text-to-speech.
- Private voice notes recorded in-app.
- Notification previews stay generic so nothing sensitive shows on the lock screen.

### Schedule, alarms and reminders
- Seven daily anchors (wake, morning routine, work start, midday, work end, night review, sleep) shown as a single timeline.
- Native alarms (`alarm` package) that repeat daily, on weekdays, weekends, weekly or on custom days, with custom sounds and trimming.
- Hourly check-in pulses, water reminders and custom interval reminders through local notifications. A WorkManager job keeps them in sync in the background.
- A morning lockout overlay that holds you to the morning routine before the rest of the app opens.

### Data and privacy
- All data lives in on-device storage (`SharedPreferences`, JSON-serialised).
- A personal vault for files, and passphrase-encrypted backup export and restore.
- Each pillar can be switched on or off, and the navigation adapts to match.

---

## Tech stack

| Area | Packages |
|---|---|
| Framework | Flutter, Dart `^3.5.3` |
| State | `ChangeNotifier` with one `AppRepository` as the source of truth |
| Storage | `shared_preferences`, `path_provider` |
| Alarms and notifications | `alarm`, `flutter_local_notifications`, `timezone`, `flutter_timezone`, `workmanager` |
| Device | `permission_handler`, `kiosk_mode`, `record`, `flutter_tts`, `audioplayers`, `url_launcher`, `share_plus`, `file_picker`, `open_filex` |
| UI | `google_fonts`, `flutter_animate`, `fl_chart`, `table_calendar`, `flutter_svg` |
| Network (optional) | `http` (key-less exercise demos from wger and a public GitHub exercise DB) |
| Android | Kotlin `HomeWidgetProvider` widget layouts (`home_widget`) |

```
lib/
  data/      AppRepository (state + persistence), coaching engine, workout split data
  engine/    coach, gamification (XP), milestones, weekly reports, workout progression
  models/    daily log, schedule, prayer, recovery, book, alarm, vault file, ...
  screens/   home, focus, faith, body, workout, recovery, schedule, alarms, rewards, settings, ...
  widgets/   ember ring, glass nav bar, heatmap, flee overlay, morning lockout, modals
  utils/     date helpers, web-safe platform checks
```

---

## Running it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel, Dart 3.5+). For the full experience, use an Android device or emulator.

```bash
git clone https://github.com/AdeShaq/xlock.git
cd xlock
flutter pub get

# Android (full feature set)
flutter run

# Release APK
flutter build apk --release

# Web preview (UI only)
flutter run -d chrome
flutter build web --release --base-href /xlock/
```

xLock needs no API keys or environment variables. `.env.example` explains this and is where variable names would go if a backend is ever added. Release signing uses the standard `android/key.properties` file, which is git-ignored.

### Tests

```bash
flutter test
```

---

## Status and known gaps

- Version 7.7 runs on Android. iOS builds have not been tested.
- The Android home-screen widget layouts exist, but the Dart side doesn't push streak data to them yet.
- Backup exports are encrypted with a passphrase you choose (Argon2id and AES-256-GCM). A lost passphrase cannot be recovered. Backups exported by earlier versions are plain JSON, so keep those files private.
- The web build is a UI preview only. Mobile-only plugins are skipped or fail quietly in the browser.

---

Built by **Shadrach Adejare (XENO)** · [Portfolio](https://xenodesigns-portfolio.vercel.app)
