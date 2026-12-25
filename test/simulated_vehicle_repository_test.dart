import 'package:flutter_test/flutter_test.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/vehicle_repo_impl.dart';

void main() {
  test('simulated bus moves, stops at stops and stays on the route', () async {
    final repo = SimulatedVehicleRepository(
      tick: const Duration(milliseconds: 1),
      timeScale: 100000, // 100 simulated seconds per tick
    );
    final updates =
        await repo.watch(BusRoute.kalankiKoteshwor).take(400).toList();

    expect(updates.every((u) => u.speedKmh >= 0 && u.speedKmh <= 26), isTrue);
    expect(updates.any((u) => u.isStanding), isTrue);
    expect(updates.any((u) => u.speedKmh > 0), isTrue);
    expect(updates.map((u) => u.nextStop.name).toSet().length, greaterThan(1));
    // Kathmandu valley bounding box.
    expect(
      updates.every((u) =>
          u.position.latitude > 27.6 &&
          u.position.latitude < 27.8 &&
          u.position.longitude > 85.2 &&
          u.position.longitude < 85.4),
      isTrue,
    );
  });

  test('it waits 15 updates (15 seconds) at every stop', () async {
    final route = BusRoute.kalankiKoteshwor;
    final updates = await SimulatedVehicleRepository(
      tick: const Duration(milliseconds: 1),
      timeScale: 100000,
    ).watch(route).take(200).toList();
    // The lengths of the unbroken runs of standing still, except a cut-off one.
    final waits = <int>[];
    var run = 0;
    for (final u in updates) {
      if (u.isStanding) {
        run++;
      } else if (run > 0) {
        waits.add(run);
        run = 0;
      }
    }
    expect(waits, isNotEmpty);
    expect(waits.every((w) => w == 15), isTrue, reason: '$waits');
  });

  test('it drives back from the end of the line', () async {
    final route = BusRoute.kalankiKoteshwor;
    final updates = await SimulatedVehicleRepository(
      tick: const Duration(milliseconds: 1),
      timeScale: 100000,
    ).watch(route).take(250).toList();
    final names = updates.map((u) => u.nextStop.name).toList();
    final end = names.indexOf(route.stops.last.name);
    final back = names.sublist(end);
    expect(back, contains('Baneshwor'));
    expect(back, contains(route.stops.first.name));
  });
}
