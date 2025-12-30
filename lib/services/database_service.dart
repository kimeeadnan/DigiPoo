import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Saves the analysis result to the user's history
  Future<void> saveAnalysisRecord({
    required String imageUrl,
    required String color,
    required String shape,
    required String consistency,
    required String status,
  }) async {
    try {
      await _db.collection('history').add({
        'date': DateTime.now(), // Auto-save the current time
        'imageUrl': imageUrl,
        'color': color,
        'shape': shape,
        'consistency': consistency,
        'status': status,
        'userId': 'zlfhmznl', // For now, use your name as a dummy ID
      });
      print("History record saved successfully!");
    } catch (e) {
      print("Error saving to Firestore: $e");
    }
  }
}
