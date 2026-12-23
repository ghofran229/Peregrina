import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SavedPlacesService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get savedPlaces {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('saved_places');
  }

  Future<void> savePlace({
    required String placeId,
    required String name,
    required String description,
    required String imageUrl,
  }) async {
    await savedPlaces.doc(placeId).set({
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'city': 'Venice, Italy',
      'savedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removePlace(String placeId) async {
    await savedPlaces.doc(placeId).delete();
  }

  Stream<bool> isPlaceSaved(String placeId) {
    return savedPlaces
        .doc(placeId)
        .snapshots()
        .map((snapshot) => snapshot.exists);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getSavedPlaces() {
    return savedPlaces.orderBy('savedAt', descending: true).snapshots();
  }
}
