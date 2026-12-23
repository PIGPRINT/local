import 'package:sajilyatra/model/eta_prediction_model.dart';
import 'package:sajilyatra/repository/weather_forecast_service.dart';

/// The weather right now, for the arrival times on the live map (US 3.1).
/// Asked for at most every half hour; null while it is not known.
class WeatherNow {
  WeatherNow({this.service = const WeatherForecastService()});
  static final instance = WeatherNow();

  final WeatherForecastService service;
  WeatherForecast? current;
  DateTime? _askedAt;

  Future<void> refresh() async {
    final now = DateTime.now();
    final asked = _askedAt;
    if (asked != null && now.difference(asked).inMinutes < 30) return;
    _askedAt = now;
    final w = await service.forDeparture(now);
    if (w == null) _askedAt = null; // no internet: try again next time
    current = w ?? current;
  }
}
