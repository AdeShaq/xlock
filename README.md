# XLOCK App — Elite Personal Discipline & Life Mastery Platform

**XLOCK** is an all-in-one, privacy-focused personal discipline, habit tracking, recovery shield, spiritual consecration, deep work focus, and physical maintenance application built with Flutter.

---

## 🌟 Comprehensive App Features List

### 1. 🧠 Mental Focus & Learning Hub
- **Customizable Pomodoro Timers**: Built-in 15m, 25m, 30m, 45m, and 60m focus blocks with customizable incentive options.
- **Intentionality Check-In**: Quick reflection modal to keep users locked in and avoid passive scrolling.
- **Skill Mastery Commitments**: Track active learning skills, practice duration, consecutive day streaks, and daily practice toggling.
- **Reading Tracker & Book Log**: Log reading sessions with minutes read, pages completed, and reflections.
- **Dedicated Reading History Log**: View all past reading sessions with timestamps, book titles, and page counts.
- **📚 Completed Books & Targets Library Archive**: Completed books are automatically archived into a permanent library with target records rather than cleared.

### 2. ✝️ Faith & Spiritual Consecration
- **Daily Scripture Connection**: Daily Scripture verses from KJV, NIV, NLT, ESV, and NKJV translations.
- **Prayer & Connection Check-In**: Track morning/evening prayer, closeness status, obstacles, and private prayer notes.
- **Custom Prayer Request Tracker**: Categorize requests by *Family, Healing, Purpose, Financial, Ministry, Guidance, Praise*, with answer status toggling.
- **Live Faith Day Counter**: Auto-calculates active faith streak days when daily check-in criteria are fulfilled.
- **Historical Spiritual Logs Timeline**: View logged spiritual records day-by-day with accurate timestamps.

### 3. ⚡ Physical Discipline & Body Maintenance
- **Pushup Rep Logger & 7-Day Chart**: Dedicated pushup tracking with +10, +25, +50 quick chips, custom rep input override (`setPushupReps`), 7-day progress bar chart, and history modal.
- **Hand Grip Rep Logger**: Dedicated hand grip tracker with +10, +25, +50 quick chips and custom rep input override (`setHandGripReps`).
- **Dumbbell, Squat & Abs Tracker**: Dedicated rep counters for strength training.
- **Hydration Tracker**: Log water intake via 75cl bottles or sachets with target progress bars and hourly reminders (8 AM – 9 PM).
- **Food & Nutrition Log**: Record daily meals with timestamped history.
- **Custom Extra Metrics**: Create custom body trackers (e.g. Pullups, Plank, Jump Rope) with custom targets and units.
- **Flexible Physical Completion Criteria**: Users who do not track pushups or hand grips can complete their Physical Pillar via morning routine, water intake, or custom physical activities.
- **Enable / Disable Activity Toggles**: Easily toggle Pushup, Hand Grip, and Daily Rep tracking ON or OFF anytime, with settings saved across app restarts.

### 4. 💼 Work, Ideas & Career Pipeline
- **Daily Build Prompt Logger**: Capture daily core tasks, ideas, and answers to building prompts.
- **Studio Voice Note Recorder**: Record voice memos with waveform display, in-app audio playback, and native device file sharing (`Share.shareXFiles`).
- **Detailed Job Application Pipeline**: Track job applications by status (*Applied, Interview, Offer, Archived*), custom color tag chips (*Cyan, Red, Amber, Green, Purple*), salary expectations, recruiter contacts, follow-up dates, and notes.

### 5. 🛡️ Recovery & Urge Freedom Shield
- **Private Clean Day Streak Counter**: Track consecutive clean days with shield status visualization.
- **3-Minute Urge-Surf Wave Timer**: Guided breathing wave timer to ride out cravings.
- **🚨 Emergency Flee Alarm**: Rapid-access emergency escape button styled with today's selected theme mood accent color.
- **Accountability Contact Integration**: One-touch call and SMS launcher for accountability partners.
- **HALT Triggers Check-In**: Log HALT factors (*Hungry, Angry, Lonely, Tired*) and private recovery notes.
- **🔥 Transcribed Freedom Declaration & Prayer**: Prominent faith declaration modal with an out-loud Text-To-Speech (TTS) audio reader for calm, majestic recitation.

### 6. 📊 Dynamic Schedule & Daily Anchors
- **Unified Timeline Sync**: Auto-aggregates focus skills, custom extra metrics, hourly water reminders, and custom interval reminders into today's timeline.
- **7 Schedule Anchors**: Track Wake Up, Morning Routine, Work Start, Midday Check, Work End, Night Review, and Sleep Anchors.

### 7. 🔔 Alarms & Reminders Hub
- **Core Schedule Anchor Alarms**: Native alarm scheduling using the `alarm` package.
- **Custom Interval Reminders**: Set recurring reminders at 15m, 30m, 60m, 120m, or custom minute intervals.
- **Alarm Sound & Audio Trimming**: Test alarm audio in-app, select whole audio files, or crop specific start/end segments (in seconds) for alarm playback.
- **Repeat Frequency Options**: Schedule alarms for **Daily**, **Weekdays (Mon-Fri)**, **Weekends (Sat-Sun)**, **Weekly**, or **Custom Days (Mon-Sun)**.
- **Volume & Sound Control**: In-app master alarm volume slider and custom sound picker.

### 8. 🔒 Security, Privacy & Data Portability
- **Biometric / PIN App Lock**: Require Fingerprint, Face ID, or 4-digit PIN authentication upon app launch and resume.
- **Private Vault Manager**: Store sensitive documents with category tags, file previews, and native file sharing out of the app.
- **Encrypted Data Export & Restore**: Export all user logs, custom routines, vault file metadata, and settings into an encrypted JSON backup file and restore anytime.

### 9. 🎨 Dynamic Multi-Theme Mood Engine
- **Curated Theme Palettes**: Includes *Locked In*, *Calm Horizon*, *Deep Focus*, *Recovery Shield*, *Triumph Gold*, and *Obsidian* themes dynamically applied across all screens, cards, modals, and emergency overlays.

---

## 🛠️ Architecture & Tech Stack
- **Framework**: Flutter (Dart ^3.5.3)
- **State Management**: `ChangeNotifier` + `AppRepository` pattern with reactive UI rebuilds
- **Storage**: `SharedPreferences` with JSON serialization
- **Native Audio & TTS**: `audioplayers` & `flutter_tts`
- **Native Alarms & Notifications**: `alarm`, `flutter_local_notifications`, `timezone`
- **Biometrics & Security**: `local_auth`
- **Charts & UI**: `fl_chart`, `flutter_animate`, `lucide_icons`

---

## 🚀 Getting Started

```bash
# Get dependencies
flutter pub get

# Run on connected device / emulator
flutter run

# Build release APK
flutter build apk --release
```
