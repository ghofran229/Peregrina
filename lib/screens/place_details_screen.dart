import 'package:flutter/material.dart';

class PlaceDetailsScreen extends StatelessWidget {
  final String name;
  final String description;
  final String imageUrl;

  const PlaceDetailsScreen({
    super.key,
    required this.name,
    required this.description,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    const Color darkPurple = Color(0xFF493A4D);
    const Color purple = Color(0xFF9678A8);
    const Color background = Color(0xFFFEF6F0);

    return Scaffold(
      backgroundColor: background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Place image
            Stack(
              children: [
                Image.network(
                  imageUrl,
                  height: 340,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 340,
                      color: Colors.black12,
                      child: const Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          size: 50,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  },
                ),

                Positioned(
                  top: 45,
                  left: 18,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: darkPurple),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),

                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 100,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x66000000)],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Place name
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Location
                  const Row(
                    children: [
                      Icon(Icons.location_on_outlined, color: purple, size: 21),
                      SizedBox(width: 6),
                      Text(
                        'Venice, Italy',
                        style: TextStyle(color: purple, fontSize: 15),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // About section
                  const Text(
                    'About this place',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      description,
                      textAlign: TextAlign.justify,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.8,
                        color: darkPurple,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // Bottom information card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE4EF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.explore_outlined, color: purple, size: 28),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Discover the beauty and history '
                            'of Venice with Peregrina.',
                            style: TextStyle(
                              color: darkPurple,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
