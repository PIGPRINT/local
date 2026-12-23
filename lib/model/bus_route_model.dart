import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/road_path_model.dart';

class Stop {
  final String name;
  final LatLng position;
  const Stop(this.name, this.position);
}

enum VehicleType {
  bigBus('Big Bus'),
  microbus('Microbus'),
  safaTempo('Safa Tempo');

  const VehicleType(this.label);
  final String label;
}

class BusRoute {
  final String vehicleName;
  final String from;
  final String to;
  final String plate;
  final String operator;
  final List<Stop> stops;
  final VehicleType type;

  const BusRoute({
    required this.vehicleName,
    required this.from,
    required this.to,
    required this.plate,
    required this.operator,
    required this.stops,
    this.type = VehicleType.microbus,
  });

  /// The way from stop [i] to the next one along real roads. A route with no
  /// saved road shape falls back to a straight line.
  List<LatLng> leg(int i) {
    final legs = roadPaths[vehicleName];
    return legs != null && i < legs.length
        ? legs[i]
        : [stops[i].position, stops[i + 1].position];
  }

  /// The whole route along the road, for drawing it on the map.
  List<LatLng> get roadLine => [
        for (var i = 0; i < stops.length - 1; i++) ...leg(i),
      ];

  // shortcut: stop coordinates are approximate, and the road shapes were made
  // once from them; take both from real data when the backend exists.
  static const kalankiKoteshwor = BusRoute(
    vehicleName: 'Micro 12',
    from: 'Kalanki',
    to: 'Koteshwor',
    plate: 'Ba 2 Kha 4471',
    operator: 'Nepal Yatayat Samiti',
    stops: [
      Stop('Kalanki', LatLng(27.6935, 85.2812)),
      Stop('Kalimati', LatLng(27.6978, 85.2985)),
      Stop('Tripureshwor', LatLng(27.6944, 85.3139)),
      Stop('Thapathali', LatLng(27.6925, 85.3185)),
      Stop('Maitighar', LatLng(27.6945, 85.3235)),
      Stop('Baneshwor', LatLng(27.6893, 85.3425)),
      Stop('Koteshwor', LatLng(27.6788, 85.3495)),
    ],
  );

  static const ratnaparkBhaktapur = BusRoute(
    vehicleName: 'Micro 5',
    from: 'Ratnapark',
    to: 'Bhaktapur',
    plate: 'Ba 1 Kha 2210',
    operator: 'Nepal Yatayat Samiti',
    stops: [
      Stop('Ratnapark', LatLng(27.7062, 85.3151)),
      Stop('Baneshwor', LatLng(27.6893, 85.3425)),
      Stop('Koteshwor', LatLng(27.6788, 85.3495)),
      Stop('Bhaktapur', LatLng(27.6710, 85.4298)),
    ],
  );

  static const kalankiRatnapark = BusRoute(
    vehicleName: 'Bus 21',
    from: 'Kalanki',
    to: 'Ratnapark',
    plate: 'Ba 3 Kha 1102',
    operator: 'Sajha Yatayat',
    type: VehicleType.bigBus,
    stops: [
      Stop('Kalanki', LatLng(27.6935, 85.2812)),
      Stop('Kalimati', LatLng(27.6978, 85.2985)),
      Stop('Tripureshwor', LatLng(27.6944, 85.3139)),
      Stop('Ratnapark', LatLng(27.7062, 85.3151)),
    ],
  );

  static const ratnaparkKoteshwor = BusRoute(
    vehicleName: 'Tempo 7',
    from: 'Ratnapark',
    to: 'Koteshwor',
    plate: 'Ba 4 Pa 7788',
    operator: 'Safa Tempo Committee',
    type: VehicleType.safaTempo,
    stops: [
      Stop('Ratnapark', LatLng(27.7062, 85.3151)),
      Stop('Maitighar', LatLng(27.6945, 85.3235)),
      Stop('Baneshwor', LatLng(27.6893, 85.3425)),
      Stop('Koteshwor', LatLng(27.6788, 85.3495)),
    ],
  );

  static const all = [
    kalankiKoteshwor,
    ratnaparkBhaktapur,
    kalankiRatnapark,
    ratnaparkKoteshwor,
  ];
}
