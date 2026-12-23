import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/places_service.dart';
import '../services/location_service.dart';
import '../services/routing_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController mapController = MapController();
  final LocationService locationService = LocationService();
  final RoutingService routingService = RoutingService();
  LatLng? currentLocation;
  List<LatLng> routePoints = [];
  double? routeDistance;
  double? routeTime;
  bool isLocating = false;
  bool isRouting = false;
  int routeRequest = 0;

  void clearRoute() {
    routeRequest++;
    routePoints = [];
    routeDistance = null;
    routeTime = null;
    isRouting = false;
  }

  Future<LatLng?> findLocation({bool moveMap = true}) async {
    if (isLocating) return null;
    setState(() {
      isLocating = true;
    });
    try {
      final position = await locationService.getCurrentLocation();
      if (!mounted) return null;
      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        currentLocation = point;
      });
      if (moveMap) {
        setState(clearRoute);
        mapController.move(point, 15);
      }
      return point;
    } catch (e) {
      if (mounted) showMessage(e.toString().replaceFirst('Exception: ', ''));
      return null;
    } finally {
      if (mounted)
        setState(() {
          isLocating = false;
        });
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> getDirections() async {
    final place = selectedPlace;
    if (place == null || isRouting || isLocating) return;
    setState(() {
      clearRoute();
      isRouting = true;
    });
    final request = routeRequest;
    try {
      final start = await findLocation(moveMap: false);
      if (!mounted || request != routeRequest || start == null) return;
      final destination = LatLng(
        (place['lat'] as num).toDouble(),
        (place['lon'] as num).toDouble(),
      );
      if (const Distance().as(LengthUnit.Kilometer, start, destination) > 20) {
        showMessage('You are too far from Venice for a local walking route.');
        return;
      }
      final result = await routingService.getRoute(start, destination);
      if (!mounted || request != routeRequest) return;
      setState(() {
        routePoints = result['points'] as List<LatLng>;
        routeDistance = (result['distance'] as num).toDouble();
        routeTime = (result['time'] as num).toDouble();
      });
      mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints([start, destination, ...routePoints]),
          padding: const EdgeInsets.fromLTRB(30, 150, 30, 220),
          maxZoom: 17,
        ),
      );
    } catch (e) {
      if (mounted && request == routeRequest) {
        showMessage('Could not display a walking route. Please try again.');
      }
    } finally {
      if (mounted && request == routeRequest) {
        setState(() {
          isRouting = false;
        });
      }
    }
  }

  final PlacesService placesService = PlacesService();
  final TextEditingController searchController = TextEditingController();

  final List<String> categories = [
    'All',
    'Museums',
    'Hotels',
    'Restaurants',
    'Parks',
    'Transport',
  ];

  String selectedCategory = 'All';

  List<Map<String, dynamic>> places = [];
  Map<String, dynamic>? selectedPlace;

  bool isLoading = true;
  String? errorMessage;
  int requestId = 0;
  final Map<String, List<Map<String, dynamic>>> placesCache = {};

  final Color purple = const Color(0xFF9678A8);
  final Color darkPurple = const Color(0xFF493A4D);

  String placeCategory(Map<String, dynamic> place) {
    final type = place['type'].toString();
    if (type.contains('entertainment.museum')) return 'Museums';
    if (type.contains('accommodation.hotel')) return 'Hotels';
    if (type.contains('catering.restaurant')) return 'Restaurants';
    if (type.contains('leisure.park')) return 'Parks';
    if (type.contains('public_transport')) return 'Transport';
    return 'All';
  }

  Color categoryColor(String category) {
    switch (category) {
      case 'Museums':
        return purple;
      case 'Hotels':
        return const Color(0xFF788CA8);
      case 'Restaurants':
        return const Color(0xFFC18C76);
      case 'Parks':
        return const Color(0xFF789783);
      case 'Transport':
        return const Color(0xFF658DAB);
      default:
        return purple;
    }
  }

  IconData categoryIcon(String category) {
    switch (category) {
      case 'Museums':
        return Icons.account_balance;
      case 'Hotels':
        return Icons.hotel;
      case 'Restaurants':
        return Icons.restaurant;
      case 'Parks':
        return Icons.park;
      case 'Transport':
        return Icons.directions_boat;
      default:
        return Icons.location_on;
    }
  }

  @override
  void initState() {
    super.initState();
    loadPlaces();
  }

  Future<void> loadPlaces() async {
    final currentRequest = ++requestId;
    final category = selectedCategory;
    setState(() {
      isLoading = true;
      places = [];
      errorMessage = null;
      selectedPlace = null;
      clearRoute();
    });

    try {
      final result =
          placesCache[category] ?? await placesService.getPlaces(category);
      placesCache[category] = result;

      if (!mounted || currentRequest != requestId) return;

      setState(() {
        places = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted || currentRequest != requestId) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Could not load places. Please try again.';
      });
    }
  }

  List<Map<String, dynamic>> get filteredPlaces {
    final search = searchController.text.toLowerCase().trim();

    if (search.isEmpty) return places;

    return places.where((place) {
      return place['name'].toString().toLowerCase().contains(search) ||
          place['address'].toString().toLowerCase().contains(search);
    }).toList();
  }

  @override
  void dispose() {
    mapController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visiblePlaces = filteredPlaces;

    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: const MapOptions(
            initialCenter: LatLng(45.4408, 12.3155),
            initialZoom: 14,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.peregrina',
            ),

            if (routePoints.isNotEmpty)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: routePoints,
                    color: purple,
                    strokeWidth: 5,
                    borderColor: Colors.white,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
            MarkerLayer(
              markers: visiblePlaces.map((place) {
                final point = LatLng(
                  (place['lat'] as num).toDouble(),
                  (place['lon'] as num).toDouble(),
                );

                return Marker(
                  point: point,
                  width: 38,
                  height: 38,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        if (selectedPlace != place) {
                          selectedPlace = place;
                          clearRoute();
                        }
                      });
                    },
                    child: Center(
                      child: Container(
                        width: selectedPlace == place ? 36 : 28,
                        height: selectedPlace == place ? 36 : 28,
                        decoration: BoxDecoration(
                          color: selectedPlace == place
                              ? darkPurple
                              : categoryColor(placeCategory(place)),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 5),
                          ],
                        ),
                        child: Icon(
                          selectedPlace == place
                              ? Icons.location_on
                              : categoryIcon(placeCategory(place)),
                          color: Colors.white,
                          size: selectedPlace == place ? 23 : 15,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            if (currentLocation != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: currentLocation!,
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                ],
              ),
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),

        SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      selectedPlace = null;
                      clearRoute();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search places in Venice...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF9678A8),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        setState(() {
                          selectedPlace = null;
                          clearRoute();
                        });
                      },
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              SizedBox(
                height: 45,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: categories.map((category) {
                    final isSelected = selectedCategory == category;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(
                          categoryIcon(category),
                          size: 17,
                          color: isSelected
                              ? Colors.white
                              : categoryColor(category),
                        ),
                        showCheckmark: false,
                        label: Text(category),
                        selected: isSelected,
                        selectedColor: categoryColor(category),
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF493A4D),
                        ),
                        onSelected: (selected) {
                          if (!selected || selectedCategory == category) return;
                          setState(() {
                            selectedCategory = category;
                          });
                          loadPlaces();
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Color(0xFF9678A8)),
                          SizedBox(width: 12),
                          Text('Loading places...'),
                        ],
                      ),
                    ),
                  ),
                ),

              if (errorMessage != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Text(errorMessage!),
                        TextButton(
                          onPressed: loadPlaces,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),

              if (!isLoading && errorMessage == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Text(
                      visiblePlaces.isEmpty
                          ? 'No places found'
                          : '${visiblePlaces.length} places found',
                      style: const TextStyle(
                        color: Color(0xFF493A4D),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              const Spacer(),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 14, bottom: 8),
                  child: FloatingActionButton.small(
                    heroTag: 'mapLocation',
                    tooltip: 'My Location',
                    backgroundColor: Colors.white,
                    foregroundColor: darkPurple,
                    onPressed: isLocating || isRouting
                        ? null
                        : () async {
                            await findLocation();
                          },
                    child: isLocating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                  ),
                ),
              ),

              if (selectedPlace != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 12),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              selectedPlace!['name'].toString(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF493A4D),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                selectedPlace = null;
                                clearRoute();
                              });
                            },
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        placeCategory(selectedPlace!),
                        style: TextStyle(
                          color: categoryColor(placeCategory(selectedPlace!)),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        selectedPlace!['address'].toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      if (routeDistance != null && routeTime != null)
                        Row(
                          children: [
                            Icon(Icons.directions_walk, color: purple),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${(routeDistance! / 1000).toStringAsFixed(2)} km · ${(routeTime! / 60).ceil()} min',
                                style: TextStyle(
                                  color: darkPurple,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isRouting || isLocating
                              ? null
                              : routePoints.isNotEmpty
                              ? () => setState(clearRoute)
                              : getDirections,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: purple,
                            foregroundColor: Colors.white,
                          ),
                          icon: Icon(
                            routePoints.isNotEmpty
                                ? Icons.close
                                : Icons.directions_walk,
                          ),
                          label: Text(
                            isRouting
                                ? 'Calculating route...'
                                : routePoints.isNotEmpty
                                ? 'Clear Route'
                                : 'Get Directions',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
