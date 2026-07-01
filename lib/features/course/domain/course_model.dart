import 'package:cloud_firestore/cloud_firestore.dart';

class CourseModel {
  final String id;
  final String userId;
  final String name;
  final String lecturer;
  final int sks;
  final String colorHex;
  final DateTime createdAt;

  const CourseModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.lecturer,
    required this.sks,
    required this.colorHex,
    required this.createdAt,
  });

  factory CourseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CourseModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      lecturer: data['lecturer'] ?? '',
      sks: data['sks'] ?? 3,
      colorHex: data['colorHex'] ?? 'FF1565C0',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'name': name,
      'lecturer': lecturer,
      'sks': sks,
      'colorHex': colorHex,
      'createdAt': createdAt,
    };
  }
}
