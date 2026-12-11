# Task Tracker App
ExpenseFlow is an offline personal finance and task tracker built with Flutter and SQLite.

## Features
- Secure local login and account creation
- User-separated transactions, budgets, goals and reward balances
- Migration of existing records to the first newly created account
- Income and expense transaction CRUD
- Search, category/type filters and transaction sorting
- SQLite persistence and automatic dashboard refresh
- Monthly budgets and spending alerts
- Savings goals and contributions
- Monthly financial reports and previous-month comparisons
- Reward coin wallet and preserved transaction animations
- Piggy-bank coin insertion and wallet cash-flying feedback
- Offline use on Android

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

## Release submission
1. Review changes with `git diff --stat`.
2. Commit with `git add .` and `git commit -m "Complete ExpenseFlow release"`.
3. Push with `git push origin <your-existing-branch>`.
4. Attach `release/app-release.apk` to your internship submission or GitHub release.
5. Add screenshots and a short screen recording showing transaction CRUD, reports, budgets, savings, and animations.