import 'package:sajilyatra/model/shift_model.dart';

abstract class ShiftRepository {
  /// Makes sure GPS is on and permitted. Returns an error message, or null if OK.
  Future<String?> prepare();

  /// Live positions of this phone. On Android keeps running in the
  /// background through a foreground notification.
  Stream<BroadcastPoint> watchPoints();

  /// Sends one position to passengers.
  void broadcast(Shift shift, BroadcastPoint point);
}
