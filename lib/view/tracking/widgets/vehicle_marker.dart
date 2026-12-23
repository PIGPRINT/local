import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// Icon and colours that tell the three vehicle types apart (US 4.2).
class VehicleTypeStyle {
  final SajilVehicle vehicle; // draw it with SajilVehicleIcon
  final Color color; // the vehicle's own colour
  final Color onColor; // for an icon drawn on top of [color]
  const VehicleTypeStyle(this.vehicle, this.color, this.onColor);
}

SajilVehicle sajilVehicleOf(VehicleType type) => switch (type) {
      VehicleType.bigBus => SajilVehicle.bus,
      VehicleType.microbus => SajilVehicle.microbus,
      VehicleType.safaTempo => SajilVehicle.tempo,
    };

VehicleTypeStyle styleOf(VehicleType type) {
  final v = sajilVehicleOf(type);
  return VehicleTypeStyle(v, SajilVehicleColors.of(v), Colors.white);
}

/// A vehicle on the map: type icon, direction arrow (hidden when stationary)
/// and a ring when it is the one the camera is locked onto.
class VehicleMarker extends StatelessWidget {
  final VehicleType type;
  final double? bearing; // degrees, null = no arrow
  final bool selected;

  const VehicleMarker({
    super.key,
    required this.type,
    required this.bearing,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final style = styleOf(type);
    return Stack(
      alignment: Alignment.center,
      children: [
        if (bearing != null)
          Transform.rotate(
            angle: bearing! * pi / 180,
            // Dark arrow with a white outline so it stands out on any map colour.
            child: const Align(
              alignment: Alignment.topCenter,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.navigation, size: 32, color: Colors.white),
                  Icon(Icons.navigation, size: 24, color: kText),
                ],
              ),
            ),
          ),
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: style.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? kText : Colors.white,
              width: selected ? 4 : 2,
            ),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
          child: SajilVehicleIcon(style.vehicle, size: 22, color: style.onColor),
        ),
      ],
    );
  }
}
