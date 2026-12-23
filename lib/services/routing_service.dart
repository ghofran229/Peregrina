import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:latlong2/latlong.dart';

class RoutingService {
  final String apiKey = dotenv.env['GEOAPIFY_API_KEY'] ?? '';

  Future<Map<String, dynamic>> getRoute(
    LatLng start,
    LatLng destination,
  ) async {
    if (apiKey.isEmpty) {
      throw Exception('Geoapify API key is missing');
    }

    final url = Uri.https('api.geoapify.com', '/v1/routing', {
      'waypoints':
          '${start.latitude},${start.longitude}|'
          '${destination.latitude},${destination.longitude}',
      'mode': 'walk',
      'apiKey': apiKey,
    });

    final response = await http.get(url).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Could not calculate route.');
    }

    final data = jsonDecode(response.body);
    final List features = data['features'];

    if (features.isEmpty) {
      throw Exception('No walking route found.');
    }

    final route = features[0];
    final properties = route['properties'];
    final geometry = route['geometry'];

    final List<LatLng> routePoints = [];

    for (final section in geometry['coordinates']) {
      for (final point in section) {
        routePoints.add(LatLng(point[1].toDouble(), point[0].toDouble()));
      }
    }

    if (routePoints.isEmpty) {
      throw Exception('No route coordinates found.');
    }

    return {
      'points': routePoints,
      'distance': properties['distance'],
      'time': properties['time'],
    };
  }
}
