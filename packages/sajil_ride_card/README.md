# sajil_ride_card

The Home screen **Rides** card for Sajil Yatra:

- **Title:** "Rides · यात्रा"
- **Subtitle:** "Tempo, micro or bus, find your ride"
- **Button:** a Start pill
- **Artwork:** the watercolor bus (back), microbus and tempo (front) grouped in the right-hand corner

It's a full-width card at a 1.38 : 1 shape, matching the current Home layout.

- **Card:** drawn in code (white, 24 px corners, soft shadow; dark teal in dark mode). Text uses the app's theme font.
- **Artwork:** three small transparent WebP images inside the package (about 170 KB total).
- **Motion:** when the card appears, the vehicles slide in a little and settle (about 0.75 s). Pressing the card dips it slightly. If the phone asks for reduced motion, nothing slides.

## Add it

Copy this folder into the app as `packages/sajil_ride_card`, then in `pubspec.yaml`:

```yaml
dependencies:
  sajil_ride_card:
    path: packages/sajil_ride_card
```

## Use it

```dart
import 'package:sajil_ride_card/sajil_ride_card.dart';

SajilRideCard(
  onTap: () => Navigator.of(context).pushNamed('/ride'),   // open the ride map
)
```

| Option | Default | |
|---|---|---|
| `onTap` | required | Card or Start pill tapped |
| `title` | `Rides · यात्रा` | |
| `subtitle` | `Tempo, micro or bus, find your ride` | |
| `actionLabel` | `Start` | `null` hides the pill (card stays tappable) |
| `aspectRatio` | `1.38` | Width / height |
| `animateIn` | `true` | Slide the vehicles in on first show |

It sizes itself from the width it's given, so place it inside the page's horizontal
padding (20 px on Home). Devanagari in the title uses the phone's system font if the
app font has no Devanagari letters.

## Tests

`flutter test`: 6 tests cover the text and tap, the shape, the slide-in, reduce
motion, hiding the pill, and dark mode.
