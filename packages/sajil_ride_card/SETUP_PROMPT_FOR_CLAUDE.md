Paste everything below the line into the Claude session that works on the Sajil Yatra Flutter app.

---

Please replace the yellow "Ride" card at the top of the Home screen with our new Rides
card. It's a ready-made local package, already tested (6 passing tests, `flutter analyze`
clean). Don't redraw the vehicles or restyle the card. Previews are next to the package:
`ride_card_preview.png` (light and dark) and `ride_card_preview.gif` (the slide-in).

The package folder is at:
`C:\Users\Acer\Downloads\New folder (2)\sajil_ride_card`

What it is: a full-width card (1.38 : 1, the same size as the current yellow card).
- Left side: title "Rides · यात्रा", subtitle "Tempo, micro or bus, find your ride", and a
  black "Start →" pill.
- Right corner: the watercolor bus, microbus and tempo grouped, tempo in front.
- Card style: white, 24 px corners, soft shadow; dark teal (#14404B) with a marigold pill
  in dark mode. Text uses the app's theme font.
- Motion: the vehicles slide in and settle when Home opens, and the card dips slightly
  when pressed. Both are skipped when the phone has reduced motion on.

Steps:

1. Copy that whole folder into this project as `packages/sajil_ride_card`
   (skip any `.dart_tool` or `build` folders inside it).
2. In `pubspec.yaml` add under `dependencies:`
   ```yaml
   sajil_ride_card:
     path: packages/sajil_ride_card
   ```
   then run `flutter pub get`. The images live inside the package, so there's nothing
   to add to the app's own `assets:`.
3. On the Home screen, find the current yellow Ride card (the one with three small
   vehicle icons, the "Ride" title, "Find your bus, microbus or tempo live on the map."
   and the black Start button). Replace that whole card with:
   ```dart
   import 'package:sajil_ride_card/sajil_ride_card.dart';

   SajilRideCard(
     onTap: <the same action the old Start button / card ran, e.g. opening the ride map>,
   )
   ```
   Keep it in the same spot, inside the screen's existing 20 px side padding, under
   "Good morning, <name>" and above the "Ride again" chip. Don't put it in a fixed-height
   box: it sets its own height from its width.
4. Keep the old card's behaviour: the same navigation on tap, and any analytics event
   it logged. If the old card had other logic (e.g. disabling when offline), tell me and
   keep it around the new card.
5. If the app is translated or the Home text comes from localisation files, pass
   `title:` and `subtitle:` from there instead of the defaults.
   `actionLabel: null` hides the Start pill if you ever need that.
6. Remove the old yellow card's widget code if nothing else uses it.
7. Run `flutter analyze` and the app's tests. Update any widget test that looked for the
   old "Ride" text: the new title is "Rides · यात्रा". Then run the app and check:
   - the card fills the width like the old one;
   - the vehicles slide in on opening Home;
   - tapping the card and the Start pill both open the ride flow;
   - dark mode shows the teal card with a marigold Start pill;
   - the Devanagari "यात्रा" renders properly, not as boxes.

Details are in `packages/sajil_ride_card/README.md`.
