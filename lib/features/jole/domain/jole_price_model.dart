import 'package:cloud_firestore/cloud_firestore.dart';

class JolePriceModel {
  final String id;
  final String courseId;
  final String courseName;
  final int pricePerMeeting;
  final bool isActive;
  final DateTime updatedAt;

  const JolePriceModel({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.pricePerMeeting,
    required this.isActive,
    required this.updatedAt,
  });

  factory JolePriceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return JolePriceModel(
      id: doc.id,
      courseId: data['courseId'] ?? '',
      courseName: data['courseName'] ?? '',
      pricePerMeeting: data['pricePerMeeting'] ?? 5000,
      isActive: data['isActive'] ?? true,
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'courseId': courseId,
      'courseName': courseName,
      'pricePerMeeting': pricePerMeeting,
      'isActive': isActive,
      'updatedAt': updatedAt,
    };
  }

  String get formattedPrice =>
      'Rp ${pricePerMeeting.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
}
