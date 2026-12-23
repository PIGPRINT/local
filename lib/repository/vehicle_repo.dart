import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';

/// Where live vehicle positions come from. [SimulatedVehicleRepository] drives
/// a fake bus; a Firebase / API version with the same `watch` replaces it when
/// a backend exists.
abstract class VehicleRepository {
  /// The position of the vehicle on [route], one update after another.
  Stream<VehicleStatus> watch(BusRoute route);
}
