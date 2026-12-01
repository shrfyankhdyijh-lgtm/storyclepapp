# StoryClip

StoryClip is an offline-first Persian clip and story maker for Android.

## Phase 1 foundation

- Flutter app shell with Persian right-to-left direction.
- Dark black-and-gold Material 3 theme.
- Named route entry point and a starter home screen.
- Riverpod `ProviderScope` and an `AdService` contract backed by a development-only mock.
- Android minimum SDK set to 23.
- Myket-hosted pub and Maven mirror configuration.
- Template JSON models, repository, three sample template packages, browse grid, and detail screen.

## Setup

Install Flutter stable with Dart 3, then run:

```sh
flutter pub get
flutter run
```

The project currently declares `flutter_riverpod` as its state-management dependency. Add template assets, fonts, media workflows, and production ad adapters in their corresponding later phases.
