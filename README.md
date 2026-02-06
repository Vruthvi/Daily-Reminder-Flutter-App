# Daily Reminder

**Daily Reminder** is a Flutter app to manage **reminders, daily habits, and notes** with a clean UI and **local notifications**.

## Features

### Home (Timeline)
- Live “Today timeline” that mixes **Habits + Today’s Reminders**
- “NOW” indicator that updates over time
- Mark habits/reminders as completed from the timeline
- Shows notification-permission warning if disabled

### Reminders
- Add / edit / delete reminders
- Tabs: **Today / Upcoming / Completed**
- Repeat options: **None, Daily, Weekly, Monthly**
- Completion flow creates the **next repeated reminder** automatically (when repeat is enabled)
- Notification actions support **snooze / dismiss / mark done** (where supported)

### Habits
- Add / edit / delete habits
- Habit types + custom habit name
- Daily completion tracking + **streak calculation**
- Simple progress + motivation message
- Habit stats screen included

### Notes
- Create / edit / delete notes
- Pin/unpin notes
- Notes editor as a bottom sheet

### Settings
- Set username (used in Home)
- Clear all app data

## Tech Stack
- Flutter (Material 3)
- Local storage: `shared_preferences`
- Notifications: `flutter_local_notifications`
- Timezone handling: `timezone`
- Permissions: `permission_handler`
- UI helpers: `google_fonts`, `table_calendar`, `intl`

## Project Structure
- `lib/main.dart` – app startup, onboarding routing, initial notification scheduling
- `lib/screens/` – UI screens (Home, Reminders, Habits, Notes, Settings, Onboarding, etc.)
- `lib/services/notification_service.dart` – notification scheduling, actions, snooze/repeat logic
- `lib/services/storage_service.dart` – local persistence for reminders/habits/notes/user
- `lib/models/` – data models
- `lib/utils/` – theme/colors/text styles
- `lib/widgets/` – reusable UI widgets

## Getting Started

### Prerequisites
- Flutter SDK installed
- Android Studio / Xcode (depending on platform)

### Run
```bash
flutter pub get
flutter run
