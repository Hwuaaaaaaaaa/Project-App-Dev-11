# HabitFlow

HabitFlow is an offline daily habit tracker built with Flutter and SQLite.
Accounts, login sessions, habits, and completion history are stored locally on
the device. Passwords are protected with salted PBKDF2-HMAC-SHA256 hashes.

## Run

Install Flutter, then run:

```shell
flutter pub get
flutter run
```

## Features

- Create, edit, and delete habits with categories and colors
- Mark daily completions and undo them
- Track current and longest streaks
- Review weekly progress, insights, and completion history
- Register and log in offline, with a persistent SQLite session
- Keep habits and completion history separated by account
- Persist data in `habitflow.db` with cascading completion-history deletion
