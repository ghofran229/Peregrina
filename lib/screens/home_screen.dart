import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/auth_service.dart';
import '../services/saved_places_service.dart';
import 'map_screen.dart';
import 'translation_screen.dart';
import 'place_details_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool isNewUser;

  const HomeScreen({super.key, this.isNewUser = false});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final Color purple = const Color(0xFF9678A8);
  final Color darkPurple = const Color(0xFF493A4D);

  @override
  Widget build(BuildContext context) {
    final User? user = AuthService().currentUser;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (selectedIndex != 0) {
          setState(() {
            selectedIndex = 0;
          });
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFEF6F0),

        appBar: selectedIndex != 0
            ? null
            : AppBar(
                backgroundColor: const Color(0xFFFEF6F0),
                title: const Text(
                  'Peregrina',
                  style: TextStyle(
                    color: Color(0xFF493A4D),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                actions: [
                  if (user != null)
                    IconButton(
                      icon: const Icon(Icons.logout),
                      onPressed: () async {
                        await AuthService().logout();

                        if (!context.mounted) return;

                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/',
                          (route) => false,
                        );
                      },
                    ),
                ],
              ),

        body: selectedIndex == 0
            ? homePage(user)
            : selectedIndex == 1
            ? const MapScreen()
            : selectedIndex == 2
            ? const TranslationScreen()
            : const ProfileScreen(),

        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: selectedIndex,
          onTap: (index) {
            setState(() {
              selectedIndex = index;
            });
          },
          backgroundColor: Colors.white,
          selectedItemColor: purple,
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined),
              label: 'Map',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.translate),
              label: 'Translation',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget homePage(User? user) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (user != null)
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              String name = 'Traveler';

              if (snapshot.hasData && snapshot.data!.exists) {
                name = snapshot.data!.data()?['fullName'] ?? 'Traveler';
              }

              return Text(
                widget.isNewUser ? 'Welcome, $name!' : 'Welcome back, $name!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              );
            },
          )
        else
          Text(
            'Welcome to Peregrina!',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: darkPurple,
            ),
          ),

        const SizedBox(height: 10),

        Text(
          'Where are you wandering today?',
          style: TextStyle(fontSize: 16, color: darkPurple.withOpacity(0.7)),
        ),

        const SizedBox(height: 25),

        const Text(
          'Explore destinations',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF493A4D),
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            cityButton('Venice', true),
            cityButton('Paris', false),
            cityButton('Rome', false),
            cityButton('London', false),
          ],
        ),

        const SizedBox(height: 28),

        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.network(
            'https://images.unsplash.com/photo-1514890547357-a9ee288728e0',
            height: 210,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),

        const SizedBox(height: 18),

        Text(
          'Discover Venice',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: darkPurple,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'A city of timeless beauty, romantic canals, '
          'and unforgettable places.',
          style: TextStyle(fontSize: 15, color: darkPurple.withOpacity(0.7)),
        ),

        const SizedBox(height: 25),

        Text(
          'Popular Places',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: darkPurple,
          ),
        ),

        const SizedBox(height: 15),

        placeCard(
          'Rialto Bridge',
          'The Rialto Bridge is one of the most famous landmarks in Venice. Its history dates back to around 1172, when a floating bridge made of boats connected the two sides of the Grand Canal. After several wooden reconstructions, the current stone bridge was completed in 1591. It became an important centre of trade and remains famous for its beautiful architecture, shops, and stunning canal views.',
          'https://images.unsplash.com/photo-1523906834658-6e24ef2386f9?auto=format&fit=crop&w=1200&q=85',
        ),

        placeCard(
          "St. Mark's Basilica",
          'St. Mark’s Basilica is one of the most remarkable churches in Venice. It was originally founded in 828 AD to house the relics of Saint Mark the Evangelist. The construction of the present basilica began in 1063, and it was consecrated in 1094. It is famous for its Byzantine architecture, detailed decorations, and magnificent golden mosaics covering its interior ceilings.',
          'https://images.unsplash.com/photo-1787087466293-7f744cb30513?auto=format&fit=crop&w=1200&q=85',
        ),

        placeCard(
          "Doge's Palace",
          'Doge’s Palace was the political and administrative centre of the former Venetian Republic. The current building was mainly developed between the 14th and 15th centuries. It served as the residence of the Doge and housed government offices, courtrooms, archives, and prisons. Today, it is a museum known for its Gothic architecture, grand halls, and connection to the famous Bridge of Sighs.',
          'https://images.unsplash.com/photo-1793868530578-5ba4861c35a7?auto=format&fit=crop&w=1200&q=85',
        ),

        placeCard(
          'Grand Canal',
          'The Grand Canal is the main waterway running through the heart of Venice. It is lined with historic palaces, churches, and beautiful bridges that reflect different periods of Venetian architecture. For centuries, it served as an important route for trade and transportation. Today, visitors can explore the canal by gondola, water taxi, or Vaporetto while enjoying some of the most beautiful views of the city.',
          'https://images.unsplash.com/photo-1545157000-85f257f7b040?auto=format&fit=crop&w=1200&q=85',
        ),
      ],
    );
  }

  Widget cityButton(String name, bool isActive) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 5),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? purple : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          name,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget placeCard(String name, String description, String imageUrl) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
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
            Stack(
              children: [
                Image.network(
                  imageUrl,
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: favoriteButton(name, description, imageUrl),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: TextStyle(color: darkPurple.withOpacity(0.7)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget favoriteButton(String name, String description, String imageUrl) {
    final user = FirebaseAuth.instance.currentUser;
    final service = SavedPlacesService();
    final placeId = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

    Widget heart(bool saved, VoidCallback? onPressed) {
      return Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: saved ? 'Remove from saved places' : 'Save place',
          icon: Icon(
            saved ? Icons.favorite : Icons.favorite_border,
            color: purple,
          ),
          onPressed: onPressed,
        ),
      );
    }

    if (user == null) {
      return heart(false, () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to save places.')),
        );
      });
    }

    return StreamBuilder<bool>(
      stream: service.isPlaceSaved(placeId),
      builder: (context, snapshot) {
        if (snapshot.hasError || !snapshot.hasData) {
          return heart(false, null);
        }
        final saved = snapshot.data!;
        return heart(saved, () async {
          try {
            if (saved) {
              await service.removePlace(placeId);
            } else {
              await service.savePlace(
                placeId: placeId,
                name: name,
                description: description,
                imageUrl: imageUrl,
              );
            }
          } catch (_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not update saved places.')),
            );
          }
        });
      },
    );
  }
}
