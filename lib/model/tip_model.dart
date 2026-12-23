/// Where a tip's "Try it" button goes. [none] = a tip with no button.
enum TipAction {
  none,
  ride,
  fareChecker,
  profile,
  personalDetails,
  emergencyContacts,
  panicAlert,
  offlineMap,
}

enum TipTheme { map, safety, saving, profile }

class Tip {
  final TipTheme theme;
  final String text; // English; translated when shown
  final TipAction action;
  const Tip(this.theme, this.text, [this.action = TipAction.none]);
}

/// Short hints that help a rider use the app better. Home rotates through them.
const tips = [
  // Using the map
  Tip(TipTheme.map, 'Tap a vehicle on the map to follow it and see its next stop and ETA.', TipAction.ride),
  Tip(TipTheme.map, 'Drag the panel at the bottom of the map down to see more of the map.', TipAction.ride),
  Tip(TipTheme.map, 'Tap a stop on the map to see which routes pass through it.', TipAction.ride),
  Tip(TipTheme.map, 'Use the arrow button on the map to find stops near you.', TipAction.ride),
  // Safety
  Tip(TipTheme.safety, 'Tap "I\'m on this vehicle" when you board. The SOS button appears while you ride.', TipAction.ride),
  Tip(TipTheme.safety, 'Add emergency contacts so SOS can alert the people you trust.', TipAction.emergencyContacts),
  Tip(TipTheme.safety, 'Turn on Panic alert and shake your phone to raise an alarm without unlocking it.', TipAction.panicAlert),
  Tip(TipTheme.safety, 'Share your trip with family while you ride. They can follow your vehicle live.', TipAction.ride),
  Tip(TipTheme.safety, 'Travelling after 7 PM? Turn on "Safe stops only" to see well-lit, safer stops.', TipAction.ride),
  // Saving money and data
  Tip(TipTheme.saving, 'Check the fare before you board. Know what you should pay.', TipAction.fareChecker),
  Tip(TipTheme.saving, 'Students, seniors and people with disability get a concession. Verify your ID to use it.', TipAction.profile),
  Tip(TipTheme.saving, 'Charged too much? Report the overcharge from the fare checker.', TipAction.fareChecker),
  Tip(TipTheme.saving, 'Save routes for offline use so you can see them without internet.', TipAction.offlineMap),
  Tip(TipTheme.saving, 'Low-data mode swaps the map for a simple list. Turn it on in Profile & settings.', TipAction.profile),
  // Profile
  Tip(TipTheme.profile, 'Finish your profile with your email and gender so we can look after your account.', TipAction.personalDetails),
  Tip(TipTheme.profile, 'Turn on fingerprint login to skip the code next time.', TipAction.profile),
  Tip(TipTheme.profile, 'You can switch the app between English and Nepali any time in Profile & settings.', TipAction.profile),
  Tip(TipTheme.profile, 'Save your favourite routes and stops to open them in one tap.', TipAction.ride),
];
