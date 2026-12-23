import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/favourites_store.dart';

/// A heart that saves a route or a stop as a favourite, or takes it back (US 4.6).
class FavouriteButton extends StatelessWidget {
  final BusRoute? route; // set one of these two
  final String? stopName;
  final FavouritesStore? store; // tests pass their own

  const FavouriteButton({super.key, this.route, this.stopName, this.store})
      : assert((route == null) != (stopName == null));

  @override
  Widget build(BuildContext context) {
    final s = store ?? FavouritesStore.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final saved = route != null ? s.isRouteSaved(route!) : s.isStopSaved(stopName!);
        return IconButton(
          key: const Key('favourite'),
          tooltip: context.tr(saved ? 'Remove from favourites' : 'Save as favourite'),
          icon: Icon(saved ? Icons.favorite : Icons.favorite_border,
              color: saved ? Colors.red.shade600 : kMuted),
          onPressed: () =>
              route != null ? s.toggleRoute(route!) : s.toggleStop(stopName!),
        );
      },
    );
  }
}
