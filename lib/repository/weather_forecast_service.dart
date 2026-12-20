import 'dart:convert';
import 'dart:io';

import 'package:sajilyatra/model/eta_prediction_model.dart';

/// Open-Meteo hourly weather for the Kathmandu Valley. The free non-commercial
/// endpoint needs no key; failures simply leave the ETA model weather-neutral.
class WeatherForecastService {
  const WeatherForecastService();

  static const _latitude = 27.6945;
  static const _longitude = 85.3139;

  Future<WeatherForecast?> forDeparture(DateTime departureAt) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$_latitude',
      'longitude': '$_longitude',
      'hourly': 'temperature_2m,precipitation,weather_code',
      'timezone': 'auto',
      'forecast_days': '16',
    });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 6));
      final response = await request.close().timeout(
        const Duration(seconds: 8),
      );
      if (response.statusCode != HttpStatus.ok) return null;
      final payload = jsonDecode(
        await response.transform(utf8.decoder).join(),
      ) as Map<String, dynamic>;
      final hourly = payload['hourly'] as Map<String, dynamic>;
      final times = hourly['time'] as List<dynamic>;
      final temperatures = hourly['temperature_2m'] as List<dynamic>;
      final precipitation = hourly['precipitation'] as List<dynamic>;
      final codes = hourly['weather_code'] as List<dynamic>;
      if (times.isEmpty) return null;

      var closest = 0;
      var closestDifference = double.infinity;
      for (var i = 0; i < times.length; i++) {
        final time = DateTime.tryParse(times[i] as String);
        if (time == null) continue;
        final difference = time
            .difference(departureAt)
            .inMinutes
            .abs()
            .toDouble();
        if (difference < closestDifference) {
          closest = i;
          closestDifference = difference;
        }
      }

      return WeatherForecast(
        temperatureC: (temperatures[closest] as num).toDouble(),
        precipitationMm: (precipitation[closest] as num).toDouble(),
        weatherCode: (codes[closest] as num).toInt(),
      );
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
