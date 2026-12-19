# Task Tracker App
ExpenseFlow is an offline personal finance and task tracker built with Flutter and SQLite.

## Features
- Secure local login and account creation
- User-separated transactions, budgets and savings goals
- Migration of existing records to the first newly created account
- Income and expense transaction CRUD
- Search, category/type filters and transaction sorting
- SQLite persistence and automatic dashboard refresh
- Monthly budgets and spending alerts
- Savings goals and contributions
- Daily, weekly, monthly, yearly and custom-range financial reports
- Branded PDF and three-sheet Excel exports from saved transaction data
- Profile editing, local profile photos, currency and theme preferences
- Home, Transactions, Reports and Profile navigation
- Monthly comparison, six-month spending trends and recent activity
- Responsive anchored popup selectors
- Piggy-bank income and wallet cash-flying transaction feedback
- Offline use on Android

Profile preferences use an additive SQLite migration, and existing
transactions are retained.

## Development
```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The release APK is generated at:

`build/app/outputs/flutter-apk/app-release.apk`

A copy is available at:

`release/app-release.apk`

PDF export opens the Android print/save interface. Excel and combined report
exports open the native share sheet so the user can save or send the generated
files.

## Release submission
1. Review changes with `git diff --stat`.
2. Commit with `git add .` and `git commit -m "Complete ExpenseFlow release"`.
3. Push with `git push origin <your-existing-branch>`.
4. Attach `release/app-release.apk` to your internship submission or GitHub release.
5. Add screenshots and a short screen recording showing transaction CRUD, reports, budgets, savings, and animations.