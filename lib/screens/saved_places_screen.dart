import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/saved_places_service.dart';
import 'place_details_screen.dart';

class SavedPlacesScreen extends StatelessWidget {
  const SavedPlacesScreen({super.key});

  final Color purple = const Color(0xFF9678A8);
  final Color darkPurple = const Color(0xFF493A4D);

  @override
  Widget build(BuildContext context) {
    final service = SavedPlacesService();

    return Scaffold(
      backgroundColor: const Color(0xFFFEF6F0),

      appBar: AppBar(
        backgroundColor: const Color(0xFFFEF6F0),
        foregroundColor: darkPurple,
        title: const Text('Saved Places'),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: service.getSavedPlaces(),

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load saved places.'));
          }

          if (!snapshot.hasData) {
            return Center(child: CircularProgressIndicator(color: purple));
          }

          final places = snapshot.data!.docs;

          if (places.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 75, color: purple),
                  const SizedBox(height: 20),
                  Text(
                    'No saved places yet',
                    style: TextStyle(fontSize: 22, color: darkPurple),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Save the places you would love to visit.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Little pieces of the world you love.',
                style: TextStyle(
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                '${places.length} saved places',
                style: TextStyle(color: purple),
              ),

              const SizedBox(height: 20),

              ...places.map((doc) {
                final data = doc.data();

                final String name = data['name'] ?? '';
                final String description = data['description'] ?? '';
                final String imageUrl = data['imageUrl'] ?? '';
                final String city = data['city'] ?? 'Venice, Italy';

                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 20),
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),

                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PlaceDetailsScreen(
                            name: name,
                            description: description,
                            imageUrl: imageUrl,
                          ),
                        ),
                      );
                    },

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.network(
                          imageUrl,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) {
                            return Container(
                              height: 180,
                              color: purple.withOpacity(0.1),
                              child: Center(
                                child: Icon(
                                  Icons.location_on_outlined,
                                  size: 50,
                                  color: purple,
                                ),
                              ),
                            );
                          },
                        ),

                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: darkPurple,
                                      ),
                                    ),

                                    const SizedBox(height: 5),

                                    Text(
                                      city,
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),

                              IconButton(
                                icon: Icon(
                                  Icons.favorite,
                                  color: purple,
                                  size: 28,
                                ),
                                onPressed: () async {
                                  try {
                                    await service.removePlace(doc.id);
                                  } catch (e) {
                                    if (!context.mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not remove place.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
