# sajilyatra

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## ETA planner

Open the arrival planner from the small clock/graph button on the live map. It
uses TomTom's route-time estimate for the selected stops and planned departure,
Open-Meteo's hourly forecast, and completed trips stored on the device. If a
provider is unavailable, it falls back to the on-device time-of-day model.

To enable TomTom locally, create an untracked `secrets.local.json` file in the
project root with this shape:

```json
{"TOMTOM_API_KEY":"paste-your-TomTom-key-here"}
```

Run with `flutter run --dart-define-from-file=secrets.local.json`. In Android
Studio, add `--dart-define-from-file=secrets.local.json` to **Additional run
args** for the Flutter configuration. The file is ignored by Git. Without it,
the planner still works using local history and time-of-day estimates.
