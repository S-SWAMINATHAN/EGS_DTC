# SpendWise — Personal & Work Expense Tracker

SpendWise is a Flutter app for keeping personal (Home) and professional (Work)
expenses organized in one place. Track spending, monitor a monthly budget, and
review useful summaries from a responsive dashboard.

## Features

- **Home and Work modes:** Keep personal and work expenses separate, with
  category-based entry, editing, and deletion.
- **Quick Add:** Enter expenses as natural text, such as `lunch 120`. Quick Add
  can also recognize dates in multiple formats, for example
  `cab 300 14/12`, `lunch 120 14-12-2026`, or `office supplies 450 14 dec`.
- **Live dashboard and insights:** Provider-powered updates show totals,
  category breakdowns, charts, and spending insights as data changes.
- **Monthly budget tracking:** Set a budget and follow spending progress with
  alerts when spending is on track or over budget.
- **Monthly PDF reports:** Generate a report for a selected month and share or
  export it from the app.
- **Profile and achievements:** Personalize your profile and track spending
  streaks and achievement badges.
- **Expense management:** Search and filter entries, change the report month,
  and undo a recent deletion.

## UI and themes

SpendWise uses a clean light theme with an Emerald and Forest Green palette.
High-contrast Dark Mode is also available, along with profile settings for
appearance and accent color.

## Tech stack

- Flutter and Dart
- Provider (`ChangeNotifier`) for app state
- SQLite (`sqflite`) for expense storage
- `shared_preferences` for local settings and account preferences
- `fl_chart` for dashboard charts
- `pdf` and `printing` for monthly reports

## Getting started

Install Flutter with a Dart SDK compatible with the version in
[`pubspec.yaml`](pubspec.yaml), and configure a device or emulator. Check your
Flutter and platform setup with:

```shell
flutter doctor
```

Fetch dependencies and launch the app:

```shell
flutter pub get
flutter run
```

## Testing

Run the Flutter test suite from the project root:

```shell
flutter test
```

## Build an Android APK

Build a release APK with:

```shell
flutter build apk --release
```

The APK is written to:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Data storage

Expense data and account preferences are stored locally on the device. Cloud
sync is not currently available.

## Screenshots

![Login](screenshots/login.png)
![Dashboard](screenshots/dashboard.png)
![Add Expense](screenshots/add_expense.png)
![Insights](screenshots/insights.png)
![Profile](screenshots/profile.png)
![Dark Mode](screenshots/dark_mode.png)
