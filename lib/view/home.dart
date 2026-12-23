import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/home/staff_home_screen.dart';
import 'package:sajilyatra/view/staff/staff_role_screen.dart';
import 'package:sajilyatra/view/home/commuter_home_screen.dart';

/// Where a logged-in user lands: staff on their own Home (Start shift),
/// everyone else on the rider Home page.
Widget homeScreen() {
  final p = ProfileStore.instance;
  if (!p.isStaff) return const CommuterHomeScreen();
  // Staff choose Driver or Conductor once, right after the first login.
  return p.staffRole == null ? const StaffRoleScreen() : const StaffHomeScreen();
}

/// After login or "Continue as guest": riders first choose their vehicle,
/// conductors go straight to their shift. Clears the screens behind it (no
/// going back to login).
void goHome(BuildContext context) {
  // Bring this account's favourites from the server (does nothing for a guest).
  unawaited(FavouritesStore.instance.syncWithAccount());
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => homeScreen()),
    (_) => false,
  );
}
