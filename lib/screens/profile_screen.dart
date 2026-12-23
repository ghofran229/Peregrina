import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/saved_places_service.dart';
import '../services/profile_image_service.dart';
import 'saved_places_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final Color purple = const Color(0xFF9678A8);
  final Color darkPurple = const Color(0xFF493A4D);
  final ProfileImageService imageService = ProfileImageService();
  File? profileImage;
  bool isChangingPhoto = false;

  @override
  void initState() {
    super.initState();
    loadProfileImage();
  }

  Future<void> loadProfileImage() async {
    try {
      final image = await imageService.getProfileImage();
      if (!mounted) return;
      setState(() => profileImage = image);
    } catch (e) {
      if (!mounted) return;
      showPhotoError();
    }
  }

  void showPhotoError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not update profile photo.')),
    );
  }

  Future<void> changePhoto() async {
    if (isChangingPhoto) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFFFEF6F0),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text(
              'Profile Photo',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkPurple,
              ),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: purple),
              title: const Text('Choose Photo'),
              onTap: () => Navigator.pop(sheetContext, 'choose'),
            ),
            if (profileImage != null)
              ListTile(
                leading: Icon(Icons.delete_outline, color: purple),
                title: const Text('Remove Photo'),
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
            ListTile(
              title: const Text('Cancel', textAlign: TextAlign.center),
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    setState(() => isChangingPhoto = true);
    try {
      if (action == 'choose') {
        final image = await imageService.pickAndSaveImage();
        if (!mounted) return;
        if (image != null) setState(() => profileImage = image);
      } else if (action == 'remove') {
        await imageService.removeProfileImage();
        if (!mounted) return;
        setState(() => profileImage = null);
      }
    } catch (e) {
      if (mounted) showPhotoError();
    } finally {
      if (mounted) setState(() => isChangingPhoto = false);
    }
  }

  Widget profileAvatar() {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: purple.withOpacity(0.2),
            backgroundImage: profileImage == null
                ? null
                : FileImage(profileImage!),
            child: profileImage == null
                ? Icon(Icons.person_outline, size: 55, color: purple)
                : null,
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Material(
              color: purple,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Change profile photo',
                onPressed: isChangingPhoto ? null : changePhoto,
                icon: isChangingPhoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: const EdgeInsets.all(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(
        child: Text('Sign in to create your travel profile.'),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load your profile.'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: purple));
        }
        final data = snapshot.data?.data();
        final String name = data?['fullName'] ?? 'Traveler';
        final String email = user.email ?? '';
        final String bio = data?['bio'] ?? 'Do i dare disturb the universe?';
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'My Profile',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),
              const SizedBox(height: 30),
              profileAvatar(),
              const SizedBox(height: 16),
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                bio,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: darkPurple.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 15),
              Center(
                child: Chip(
                  avatar: Icon(Icons.flight_takeoff, color: purple, size: 18),
                  label: const Text('Explorer'),
                  backgroundColor: purple.withOpacity(0.1),
                  side: BorderSide.none,
                ),
              ),
              const SizedBox(height: 25),
              Center(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profile'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: purple,
                    side: BorderSide(color: purple),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            EditProfileScreen(name: name, bio: bio),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 25),
              profileCard(
                Icons.location_on_outlined,
                'Current Destination',
                'Venice, Italy',
              ),
              const SizedBox(height: 12),
              profileCard(Icons.email_outlined, 'Email Address', email),
              const SizedBox(height: 12),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: SavedPlacesService().getSavedPlaces(),
                builder: (context, snapshot) {
                  final count = snapshot.data?.docs.length ?? 0;
                  final subtitle = snapshot.hasError
                      ? 'Could not load saved places'
                      : !snapshot.hasData
                      ? 'Loading saved places...'
                      : count == 1
                      ? '1 saved place'
                      : '$count saved places';
                  return profileCard(
                    Icons.favorite_border,
                    'Saved Places',
                    subtitle,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SavedPlacesScreen(),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 30),
              Center(
                child: Text(
                  'Wherever you wander.',
                  style: TextStyle(
                    color: purple,
                    fontStyle: FontStyle.italic,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget profileCard(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: purple.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: purple),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: darkPurple,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(color: darkPurple.withOpacity(0.7)),
                    ),
                  ],
                ),
              ),
              if (onTap != null) Icon(Icons.chevron_right, color: purple),
            ],
          ),
        ),
      ),
    );
  }
}
