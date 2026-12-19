# Money App

A light, easy app to track spending and income. Arabic and English. Android first, then desktop (Windows, Mac) from the same code.

Built with [Flutter](https://flutter.dev). Cloud sync with [Supabase](https://supabase.com) comes in milestone 5.

## Run it

1. Install Flutter: https://docs.flutter.dev/get-started/install
2. Connect your Android phone with USB (turn on Developer options and USB debugging), or start an emulator.
3. In this folder run:

```
flutter pub get
flutter run
```

## Tests

```
flutter test
```

## Milestones

1. Setup and design (done)
2. Core tracking, saved on the phone, done (database: Drift; after changing lib/data/database.dart run `dart run build_runner build`)
3. Budgets and repeating items (done)
4. Reports, dark theme polish, CSV export (done)
5. Login and cloud sync (Supabase: run supabase/schema.sql once in the SQL Editor; URL and publishable key are in config/supabase.json; run with `flutter run --dart-define-from-file=config/supabase.json`)
6. Polish and test
7. Desktop and Google Play
