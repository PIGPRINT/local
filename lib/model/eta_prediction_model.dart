import 'dart:math' as math;

import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_model.dart';
import 'package:sajilyatra/model/road_match_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';

class WeatherForecast {
  final double temperatureC;
  final double precipitationMm;
  final int weatherCode;

  const WeatherForecast({
    required this.temperatureC,
    required this.precipitationMm,
    required this.weatherCode,
  });

  String get summary {
    if (weatherCode >= 95) return 'Thunderstorms';
    if (precipitationMm >= 1) return 'Rain expected';
    if (weatherCode == 45 || weatherCode == 48) return 'Fog expected';
    if (weatherCode >= 1 && weatherCode <= 3) return 'Partly cloudy';
    return 'Mostly clear';
  }

  double get delayFactor {
    if (weatherCode >= 95) return 1.18;
    if (precipitationMm >= 5) return 1.16;
    if (precipitationMm >= 1) return 1.10;
    if (precipitationMm > 0 || weatherCode == 45 || weatherCode == 48) {
      return 1.06;
    }
    return 1;
  }
}

class EtaPrediction {
  final DateTime departureAt;
  final DateTime arrivalAt;
  final int durationMinutes;
  final int historyTrips;
  final bool usedPersonalHistory;
  final bool usedTomTomTraffic;
  final String trafficPeriod;
  final String weatherSummary;
  final int weatherDelayMinutes;

  const EtaPrediction({
    required this.departureAt,
    required this.arrivalAt,
    required this.durationMinutes,
    required this.historyTrips,
    required this.usedPersonalHistory,
    required this.usedTomTomTraffic,
    required this.trafficPeriod,
    required this.weatherSummary,
    required this.weatherDelayMinutes,
  });
}

/// A small hybrid predictor using TomTom traffic when available, local
/// nearest-neighbour ride history, a time-of-day prior and forecast weather.
class EtaPredictionModel {
  const EtaPredictionModel();

  EtaPrediction predict({
    required BusRoute route,
    required int fromIndex,
    required int toIndex,
    required DateTime departureAt,
    required Iterable<TripRecord> history,
    WeatherForecast? weather,
    int? tomTomMinutes,
  }) {
    final distanceKm = routeDistanceKm(route, fromIndex, toIndex);
    final routeKm = routeDistanceKm(route, 0, route.stops.length - 1);
    final double segmentRatio = routeKm == 0 ? 0 : distanceKm / routeKm;
    final period = _periodFor(departureAt.hour);
    final samples = history
        .where(
          (trip) => trip.plate == route.plate && trip.duration.inMinutes > 0,
        )
        .map((trip) {
          final hourDifference = _hourDistance(
            departureAt.hour + departureAt.minute / 60,
            trip.boardedAt.hour + trip.boardedAt.minute / 60,
          );
          final weekdayFactor = departureAt.weekday == trip.boardedAt.weekday
              ? 1.25
              : 1.0;
          final weight = weekdayFactor / (1 + hourDifference * hourDifference);
          return (
            minutes: trip.duration.inMinutes.toDouble() * segmentRatio,
            weight: weight,
          );
        })
        .toList();

    final personalMinutes = _weightedMean(samples);
    final trafficPrior = _trafficFactor(departureAt);
    final baseMinutes = math.max(
      1,
      distanceKm / _typicalSpeed(route.type) * 60 * trafficPrior,
    );
    // Personal samples already contain the trip's time-of-day traffic impact.
    final learnedMinutes = switch ((tomTomMinutes, personalMinutes)) {
      (final tomTom?, final personal?) => tomTom * 0.8 + personal * 0.2,
      (final tomTom?, null) => tomTom.toDouble(),
      (null, final personal?) => personal,
      (null, null) => baseMinutes,
    };
    final weatherFactor = weather?.delayFactor ?? 1;
    final duration = (learnedMinutes * weatherFactor).ceil();
    final delay = (duration - learnedMinutes.ceil()).clamp(0, duration);

    return EtaPrediction(
      departureAt: departureAt,
      arrivalAt: departureAt.add(Duration(minutes: duration)),
      durationMinutes: duration,
      historyTrips: samples.length,
      usedPersonalHistory: personalMinutes != null,
      usedTomTomTraffic: tomTomMinutes != null,
      trafficPeriod: period,
      weatherSummary: weather?.summary ?? 'Forecast unavailable',
      weatherDelayMinutes: delay,
    );
  }

  static double _typicalSpeed(VehicleType type) => switch (type) {
    VehicleType.bigBus => 16.0,
    VehicleType.microbus => 19.0,
    VehicleType.safaTempo => 21.0,
  };

  static const _stopMinutes = 0.25; // standing at each stop on the way

  /// Minutes until a moving vehicle reaches the stop called [stop], from where
  /// it is on the road, the time of day and the weather. Null when the stop is
  /// not one of the next few on its way.
  double? minutesToStop(
    BusRoute route,
    VehicleStatus now,
    String stop, {
    required DateTime at,
    WeatherForecast? weather,
  }) {
    final ahead = [now.nextStop, ...now.thenStops];
    final between = ahead.indexWhere((s) => s.name == stop);
    final index = route.stops.indexWhere((s) => s.name == stop);
    if (between < 0 || index < 0) return null;
    final road = RoadLine.of(route);
    final metres = (road.stopAt[index] - road.match(now.position).along).abs();
    return metres / 1000 / _typicalSpeed(route.type) * 60 *
            _trafficFactor(at) * (weather?.delayFactor ?? 1) +
        between * _stopMinutes;
  }

  static double? _weightedMean(
    List<({double minutes, double weight})> samples,
  ) {
    if (samples.isEmpty) return null;
    final sumWeights = samples.fold<double>(0, (sum, s) => sum + s.weight);
    if (sumWeights == 0) return null;
    return samples.fold<double>(0, (sum, s) => sum + s.minutes * s.weight) /
        sumWeights;
  }

  static double _hourDistance(double a, double b) {
    final difference = (a - b).abs();
    return math.min(difference, 24 - difference);
  }

  static String _periodFor(int hour) {
    if (hour >= 7 && hour < 10) return 'Morning rush';
    if (hour >= 16 && hour < 20) return 'Evening rush';
    if (hour >= 10 && hour < 16) return 'Daytime';
    return 'Quieter hours';
  }

  static double _trafficFactor(DateTime departure) {
    final h = departure.hour;
    var factor = h >= 7 && h < 10
        ? 1.38
        : h >= 16 && h < 20
        ? 1.48
        : h >= 10 && h < 16
        ? 1.08
        : 0.92;
    if (departure.weekday == DateTime.saturday) factor *= 0.94;
    return factor;
  }
}
