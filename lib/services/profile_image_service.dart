import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileImageService {
  final ImagePicker _picker = ImagePicker();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Choose and save profile image
  Future<File?> pickAndSaveImage() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 600,
      maxHeight: 600,
    );

    if (image == null) return null;

    final directory = await getApplicationDocumentsDirectory();

    final prefs = await SharedPreferences.getInstance();

    final key = 'profile_image_${user.uid}';
    final oldPath = prefs.getString(key);

    final newPath =
        '${directory.path}/profile_${user.uid}_'
        '${DateTime.now().millisecondsSinceEpoch}.jpg';

    final savedImage = await File(image.path).copy(newPath);

    await prefs.setString(key, savedImage.path);

    if (oldPath != null && oldPath != newPath) {
      final oldImage = File(oldPath);

      if (await oldImage.exists()) {
        await oldImage.delete();
      }
    }

    return savedImage;
  }

  // Load saved profile image
  Future<File?> getProfileImage() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    final prefs = await SharedPreferences.getInstance();

    final path = prefs.getString('profile_image_${user.uid}');

    if (path == null) return null;

    final image = File(path);

    if (await image.exists()) {
      return image;
    }

    return null;
  }

  // Remove profile image
  Future<void> removeProfileImage() async {
    final user = _auth.currentUser;

    if (user == null) return;

    final prefs = await SharedPreferences.getInstance();

    final key = 'profile_image_${user.uid}';
    final path = prefs.getString(key);

    if (path != null) {
      final image = File(path);

      if (await image.exists()) {
        await image.delete();
      }
    }

    await prefs.remove(key);
  }
}
