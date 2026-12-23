import 'dart:convert';
import 'dart:io';

import 'package:sajilyatra/model/bus_route_model.dart';

/// TomTom's route summary for the selected road waypoints and planned time.
/// The app remains usable when the optional key is not configured.
class TomTomEtaService {
  const TomTomEtaService();

  static const _apiKey = String.fromEnvironment('TOMTOM_API_KEY');

  Future<int?> estimateMinutes({
    required BusRoute route,
    required int fromIndex,
    required int toIndex,
    required DateTime departureAt,
  }) async {
    if (_apiKey.isEmpty) return null;

    // Vehicles run both ways, so the trip may go down the list or up it.
    final stops = fromIndex <= toIndex
        ? route.stops.sublist(fromIndex, toIndex + 1)
        : route.stops.sublist(toIndex, fromIndex + 1).reversed;
    final coordinates = stops
        .map((stop) => '${stop.position.latitude},${stop.position.longitude}')
        .join(':');
    final uri = Uri.https(
      'api.tomtom.com',
      '/routing/1/calculateRoute/$coordinates/json',
      {
        'key': _apiKey,
        'traffic': 'true',
        'departAt': departureAt.toUtc().toIso8601String(),
        'routeType': 'fastest',
        'computeTravelTimeFor': 'all',
        'routeRepresentation': 'summaryOnly',
      },
    );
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
      final routes = payload['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;
      final summary = routes.first['summary'] as Map<String, dynamic>?;
      final seconds =
          summary?['historicTrafficTravelTimeInSeconds'] as num? ??
          summary?['travelTimeInSeconds'] as num?;
      if (seconds == null || seconds <= 0) return null;
      return (seconds / 60).ceil();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
