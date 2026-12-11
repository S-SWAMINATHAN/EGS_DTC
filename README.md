# SpendWise - Personal Expense Tracker

A Flutter app to track Home and Work expenses with a live budget, charts and insights.

## Features
- Login and Register (each user sees only their own data)
- Add, edit, delete expenses with Undo
- Quick Add (type "lunch 120")
- Monthly budget with live progress bar and mood pet
- Charts, smart insights, streaks and badges
- Month picker and search
- Dark mode and accent colors
- Profile with avatar or photo

## Tech Stack
Flutter (Dart), Provider, SQLite (sqflite), shared_preferences, fl_chart

## State Management
Provider (ChangeNotifier). The UI updates automatically when data changes.
Loading, error and empty states are handled.

## Run
flutter pub get
flutter run

## APK
[Download APK](apk/SpendWise.apk)

## Screenshots
![Login](screenshots/login.png)
![Dashboard](screenshots/dashboard.png)
![Add Expense](screenshots/add_expense.png)
![Insights](screenshots/insights.png)
![Profile](screenshots/profile.png)
![Dark Mode](screenshots/dark_mode.png)

## Known limitations
Data is stored locally on each device. Cloud sync and password reset are planned with Firebase Authentication.