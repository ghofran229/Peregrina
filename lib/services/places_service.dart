import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PlacesService {
  final String apiKey = dotenv.env['GEOAPIFY_API_KEY'] ?? '';

  Future<List<Map<String, dynamic>>> getPlaces(String category) async {
    if (apiKey.isEmpty) {
      throw Exception('Geoapify API key is missing');
    }

    final Map<String, String> categories = {
      'All': 'entertainment.museum,accommodation.hotel,catering.restaurant,leisure.park,public_transport',
      'Museums': 'entertainment.museum',
      'Hotels': 'accommodation.hotel',
      'Restaurants': 'catering.restaurant',
      'Parks': 'leisure.park',
      'Transport': 'public_transport',
    };

    final String selectedCategories =
        categories[category] ?? categories['All']!;

    final url = Uri.https('api.geoapify.com', '/v2/places', {
      'categories': selectedCategories,
      'filter': 'circle:12.3155,45.4408,5000',
      'bias': 'proximity:12.3155,45.4408',
      'limit': '100',
      'apiKey': apiKey,
    });

    final response = await http.get(url).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Geoapify error: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final List features = data['features'];

    final List<Map<String, dynamic>> places = [];
    final Set<String> addedPlaces = {};

    for (final feature in features) {
      final properties = feature['properties'];
      final coordinates = feature['geometry']?['coordinates'];

      final String name = (properties['name'] ?? '').toString().trim();

      if (name.isEmpty) {
        continue;
      }

      if (coordinates == null || coordinates.length < 2) {
        continue;
      }

      if (coordinates[0] is! num || coordinates[1] is! num) {
        continue;
      }

      final double lat = coordinates[1].toDouble();
      final double lon = coordinates[0].toDouble();

      if (!lat.isFinite ||
          !lon.isFinite ||
          lat < -90 ||
          lat > 90 ||
          lon < -180 ||
          lon > 180) {
        continue;
      }

      final String placeId =
          properties['place_id']?.toString() ??
          '${name.toLowerCase()}_${lat}_$lon';

      if (addedPlaces.contains(placeId)) {
        continue;
      }

      addedPlaces.add(placeId);

      places.add({
        'name': name,
        'type': properties['categories']?.join(', ') ?? 'Place',
        'address': properties['formatted'] ?? 'Address unavailable',
        'lat': lat,
        'lon': lon,
      });
    }

    return places;
  }
}
