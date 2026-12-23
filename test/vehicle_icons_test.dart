import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

void main() {
  test('each vehicle type maps to its own icon and colour', () {
    expect(sajilVehicleOf(VehicleType.bigBus), SajilVehicle.bus);
    expect(sajilVehicleOf(VehicleType.microbus), SajilVehicle.microbus);
    expect(sajilVehicleOf(VehicleType.safaTempo), SajilVehicle.tempo);
    expect(styleOf(VehicleType.safaTempo).color, SajilVehicleColors.tempo);
    expect(styleOf(VehicleType.bigBus).color, SajilVehicleColors.bus);
  });

  testWidgets('map marker draws every type with and without a heading', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          for (final type in VehicleType.values) ...[
            VehicleMarker(type: type, bearing: 90, selected: false),
            VehicleMarker(type: type, bearing: null, selected: true),
          ],
        ]),
      ),
    ));
    expect(find.byType(SajilVehicleIcon), findsNWidgets(6));
    expect(tester(t), isNull);
  });
}

Object? tester(WidgetTester t) => t.takeException();
