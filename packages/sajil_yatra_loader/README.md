# sajil_yatra_loader

Animated loading screen for the Sajil Yatra app.

1. **Intro (~1.8 s, once):** on the marigold tile, a pen traces the outline of
   **स**, the ink fills in, and the teal dot pops in.
2. **While the app loads:** the whole icon gently breathes (about 3%, every 1.2 s).
3. **When the app is ready:** the screen fades into your first page (350 ms).
   If the app is ready before the intro ends, it skips ahead and fades out straight away.

- Drawn from the exported logo SVG (v1.0). The finished frame matches the export.
- Cream background (`#F3EEE2`) in light mode, deep teal (`#0F4C5C`) in dark mode.
- Respects the phone's **Reduce motion / Remove animations** setting: it shows the
  finished icon without moving.
- No dependencies besides Flutter (3.27 or newer).

## 1. Add the package

Copy the whole `sajil_yatra_loader` folder into your app, e.g. `packages/sajil_yatra_loader`,
then in your app's `pubspec.yaml`:

```yaml
dependencies:
  sajil_yatra_loader:
    path: packages/sajil_yatra_loader
```

Run `flutter pub get`.

## 2. Show it while the app starts

Wrap your first screen and pass your startup work as `load`:

```dart
import 'package:sajil_yatra_loader/sajil_yatra_loader.dart';

MaterialApp(
  home: SajilYatraSplash(
    load: () async {
      // your startup work, e.g.
      // await Firebase.initializeApp();
      // await loadUserSession();
    },
    child: const HomePage(),
  ),
);
```

`HomePage` is only built after `load` finishes. If `load` throws, the error is
reported (`FlutterError`) and the app still opens.

**Using `MaterialApp.router` / go_router?** Put it in `builder` instead:

```dart
MaterialApp.router(
  routerConfig: router,
  builder: (context, child) => SajilYatraSplash(load: startUp, child: child!),
);
```

**Want full control?** Use the widget directly and flip `ready` yourself:

```dart
SajilYatraLoader(
  ready: appIsReady,                    // set to true when loading is done
  onFinished: () => setState(() => showLoader = false),
)
```

## 3. Native splash (no white flash before Flutter starts)

Android and iOS show a static splash for a moment before Flutter draws anything.
The files in `splash/` make that splash show the **empty marigold tile** at exactly
the size and place where the animation then draws स, so the handover is seamless.

1. Copy `splash/splash_tile.png` and `splash/splash_tile_android12.png` into your app at
   `assets/splash/`.
2. Copy `splash/flutter_native_splash.yaml` into your app's root (next to `pubspec.yaml`).
3. Add the generator and run it:

   ```bash
   flutter pub add dev:flutter_native_splash
   dart run flutter_native_splash:create
   ```

The splash closes automatically when Flutter draws its first frame, which is the
first frame of this animation. You don't need `FlutterNativeSplash.preserve`.

## Options

`SajilYatraLoader` / `SajilYatraSplash`:

| Option | Default | |
|---|---|---|
| `size` | `120` | Icon size. The native splash images match 120. If you change it, the splash tile PNG must be `size × 4` px. |
| `backgroundColor` | `#F3EEE2` | Light mode background |
| `darkBackgroundColor` | `#0F4C5C` | Dark mode background |
| `introDuration` | 1800 ms | *(Loader only)* Length of the drawing intro |
| `fadeDuration` | 350 ms | *(Loader only)* Fade-out |
| `breathePeriod` | 1200 ms | *(Loader only)* One breath while waiting |
| `respectReduceMotion` | `true` | *(Loader only)* Static icon when the phone asks for less motion |

Also exported: `SajilYatraLogo(size: 48)`, the static icon drawn from the same
vector shapes, handy for app bars and about screens.

## Example and tests

- `example/`: a tiny app with a fake 4-second load. Run it with `cd example && flutter run`.
- `flutter test`: 7 tests covering the intro timeline, breathing, fade-out, skip-ahead,
  reduce motion, dark mode, and the splash wrapper (including a failing `load`).

## Brand notes

- Geometry and colours are generated from `sajil-yatra-logo.svg` (logo v1.0) into
  `lib/src/logo_geometry.dart`. Don't hand-edit it. If the logo changes, regenerate it.
- The tracing pen line fades away as the ink fills, so the final frame is the exported
  shape, with no outline or shadow (per the usage sheet's "don't" list).
