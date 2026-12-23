Paste everything below the line into the Claude session that works on the Sajil Yatra Flutter app.

---

Please add our animated loading screen to this Flutter app. It's a ready-made local
package, already tested (7 passing tests, `flutter analyze` clean). Don't redesign or
redraw the logo: the package draws it from the exported logo file.

The package folder is at:
`C:\Users\Acer\Downloads\New folder (2)\sajil_yatra_loader`

Steps:

1. Copy that whole folder into this project as `packages/sajil_yatra_loader`
   (skip any `.dart_tool` or `build` folders inside it).
2. In `pubspec.yaml` add under `dependencies:`
   ```yaml
   sajil_yatra_loader:
     path: packages/sajil_yatra_loader
   ```
   then run `flutter pub get`.
3. Find where the app starts (`main.dart` / the `MaterialApp`). Move the app's existing
   startup work (Firebase init, loading the saved login, fetching first data, etc.) into
   a `load` function, and wrap the first screen:
   ```dart
   import 'package:sajil_yatra_loader/sajil_yatra_loader.dart';

   MaterialApp(
     home: SajilYatraSplash(
       load: () async { /* the app's existing startup work */ },
       child: const <ExistingFirstScreen>(),
     ),
   );
   ```
   If the app uses `MaterialApp.router` (e.g. go_router), use
   `builder: (context, child) => SajilYatraSplash(load: startUp, child: child!)` instead.
   Keep anything that must run before `runApp` (like `WidgetsFlutterBinding.ensureInitialized()`)
   where it is. Remove any old splash/loading screen this replaces.
4. Native splash, so there's no white flash before Flutter starts:
   - Copy `packages/sajil_yatra_loader/splash/splash_tile.png` and
     `splash_tile_android12.png` to `assets/splash/` in this project.
   - Copy `packages/sajil_yatra_loader/splash/flutter_native_splash.yaml` to the project
     root (next to `pubspec.yaml`).
   - Run `flutter pub add dev:flutter_native_splash` then `dart run flutter_native_splash:create`.
   - If the app already has a native splash config or `flutter_native_splash` settings in
     `pubspec.yaml`, tell me before replacing them.
5. Keep the loader at its default size (120). The native splash images are made for it.
6. Run `flutter analyze` and the app's tests, then run the app and confirm: the cream
   screen with the empty marigold tile, स draws itself, the dot pops in, it breathes
   while loading, then fades into the first screen. Also check it in dark mode (teal
   background).

Details are in `packages/sajil_yatra_loader/README.md`.
