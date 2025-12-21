import 'package:cloud_firestore/cloud_firestore.dart';

class ClassificationResult {
  final String id;
  final String type; // 'CNN', 'ANN', 'Stock', 'Vocal'
  final String title;
  final String result;
  final double confidence;
  final String imageBase64; // Base64 encoded image
  final DateTime timestamp;

  ClassificationResult({
    required this.id,
    required this.type,
    required this.title,
    required this.result,
    required this.confidence,
    required this.imageBase64,
    required this.timestamp,
  });

  // Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'title': title,
      'result': result,
      'confidence': confidence,
      'imageBase64': imageBase64,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  // Create from Firestore document
  factory ClassificationResult.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data()!;
    return ClassificationResult(
      id: snapshot.id,
      type: data['type'] ?? '',
      title: data['title'] ?? '',
      result: data['result'] ?? '',
      confidence: (data['confidence'] ?? 0.0).toDouble(),
      imageBase64: data['imageBase64'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Create from map (for local use)
  factory ClassificationResult.fromMap(Map<String, dynamic> map, String id) {
    return ClassificationResult(
      id: id,
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      result: map['result'] ?? '',
      confidence: (map['confidence'] ?? 0.0).toDouble(),
      imageBase64: map['imageBase64'] ?? '',
      timestamp: map['timestamp'] is Timestamp
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
