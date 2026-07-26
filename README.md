# fit_flex_club

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

# Android releases

Create a new Android release with an automatically incremented version and
build number:

```bash
./scripts/release_android.sh
```

This creates a Play Store-ready `.aab` named like
`build/releases/android/fit-flex-club-v2.0.2+22.aab` and updates `pubspec.yaml`
from (for example) `2.0.1+21` to `2.0.2+22`. Use `minor` or `major` for a
different semantic-version bump, and add `apk` to create an APK instead:

```bash
./scripts/release_android.sh minor
./scripts/release_android.sh patch apk
```
