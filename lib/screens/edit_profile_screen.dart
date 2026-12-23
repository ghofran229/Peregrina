import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProfileScreen extends StatefulWidget {
  final String name;
  final String bio;

  const EditProfileScreen({super.key, required this.name, required this.bio});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final Color purple = const Color(0xFF9678A8);
  final Color darkPurple = const Color(0xFF493A4D);

  late TextEditingController nameController;
  late TextEditingController bioController;

  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.name);

    bioController = TextEditingController(text: widget.bio);
  }

  Future<void> saveProfile() async {
    final name = nameController.text.trim();
    final bio = bioController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter your name.')));
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fullName': name,
        'bio': bio,
      }, SetOptions(merge: true));

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update profile.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF6F0),

      appBar: AppBar(
        backgroundColor: const Color(0xFFFEF6F0),
        foregroundColor: darkPurple,
        title: const Text('Edit Profile'),
      ),

      body: ListView(
        padding: const EdgeInsets.all(24),

        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: purple.withOpacity(0.2),
            child: Icon(Icons.person_outline, size: 55, color: purple),
          ),

          const SizedBox(height: 30),

          Text(
            'Full Name',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: darkPurple,
            ),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: nameController,
            maxLength: 60,
            decoration: inputDecoration('Enter your name'),
          ),

          const SizedBox(height: 20),

          Text(
            'About Me',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: darkPurple,
            ),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: bioController,
            maxLines: 4,
            maxLength: 150,
            decoration: inputDecoration('Tell us about yourself...'),
          ),

          const SizedBox(height: 25),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: isSaving ? null : saveProfile,

              style: ElevatedButton.styleFrom(
                backgroundColor: purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),

              child: isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Save Changes', style: TextStyle(fontSize: 16)),
            ),
          ),

          const SizedBox(height: 30),

          Text(
            'Wherever you wander.',
            textAlign: TextAlign.center,
            style: TextStyle(color: purple, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  InputDecoration inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: purple),
      ),
    );
  }
}
