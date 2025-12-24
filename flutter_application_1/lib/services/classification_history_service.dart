import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/classification_result.dart';

class ClassificationHistoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionName = 'classification_history';

  // Save a new classification result
  Future<void> saveClassification({
    required String type,
    required String title,
    required String result,
    required double confidence,
    required Uint8List imageBytes,
  }) async {
    try {
      // Convert image bytes to base64
      final String imageBase64 = base64Encode(imageBytes);
      final user = FirebaseAuth.instance.currentUser;

      final classificationData = {
        'userId': user?.uid,
        'type': type,
        'title': title,
        'result': result,
        'confidence': confidence,
        'imageBase64': imageBase64,
        'timestamp': FieldValue.serverTimestamp(),
      };

      await _firestore.collection(_collectionName).add(classificationData);
    } catch (e) {
      throw Exception('Failed to save classification: $e');
    }
  }

  // Get all classifications ordered by timestamp (newest first)
  Stream<List<ClassificationResult>> getAllClassifications() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => ClassificationResult.fromFirestore(doc))
              .toList();
        });
  }

  // Get classifications filtered by type
  Stream<List<ClassificationResult>> getClassificationsByType(String type) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: user.uid)
        .where('type', isEqualTo: type)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => ClassificationResult.fromFirestore(doc))
              .toList();
        });
  }

  // Get latest N classifications
  Stream<List<ClassificationResult>> getLatestClassifications({
    int limit = 10,
  }) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => ClassificationResult.fromFirestore(doc))
              .toList();
        });
  }

  // Get latest classifications by type
  Stream<List<ClassificationResult>> getLatestByType(
    String type, {
    int limit = 5,
  }) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: user.uid)
        .where('type', isEqualTo: type)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => ClassificationResult.fromFirestore(doc))
              .toList();
        });
  }

  // Delete a classification
  Future<void> deleteClassification(String id) async {
    try {
      await _firestore.collection(_collectionName).doc(id).delete();
    } catch (e) {
      throw Exception('Failed to delete classification: $e');
    }
  }

  // Delete all classifications
  Future<void> clearAllHistory() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: user.uid)
          .get();

      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to clear history: $e');
    }
  }

  // Get count by type
  Future<Map<String, int>> getCountsByType() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return {};
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: user.uid)
          .get();
      final counts = <String, int>{};

      for (var doc in snapshot.docs) {
        final type = doc.data()['type'] as String;
        counts[type] = (counts[type] ?? 0) + 1;
      }

      return counts;
    } catch (e) {
      return {};
    }
  }
}
