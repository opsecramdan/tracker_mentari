import 'package:cloud_firestore/cloud_firestore.dart';

class JoleCourseItem {
  final String title;
  final int pricePerMeeting;

  const JoleCourseItem({required this.title, required this.pricePerMeeting});

  factory JoleCourseItem.fromMap(Map<String, dynamic> data) {
    return JoleCourseItem(
      title: data['title'] ?? '',
      pricePerMeeting: data['pricePerMeeting'] ?? 5000,
    );
  }

  Map<String, dynamic> toMap() {
    return {'title': title, 'pricePerMeeting': pricePerMeeting};
  }
}

class JoleCourseModel {
  final String id;
  final String courseName;
  final String description;
  final int pricePerMeeting;
  final bool isActive;
  final int sks; // ← tambah ini
  final List<JoleCourseItem> meetings;
  final DateTime createdAt;
  final DateTime updatedAt;

  const JoleCourseModel({
    required this.id,
    required this.courseName,
    required this.description,
    required this.pricePerMeeting,
    required this.isActive,
    this.sks = 3, // ← tambah ini
    required this.meetings,
    required this.createdAt,
    required this.updatedAt,
  });

  factory JoleCourseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return JoleCourseModel(
      id: doc.id,
      courseName: data['courseName'] ?? '',
      description: data['description'] ?? '',
      pricePerMeeting: data['pricePerMeeting'] ?? 5000,
      isActive: data['isActive'] ?? true,
      sks: data['sks'] ?? 3, // ← tambah ini
      meetings: (data['meetings'] as List<dynamic>? ?? [])
          .map((m) => JoleCourseItem.fromMap(m as Map<String, dynamic>))
          .toList(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'courseName': courseName,
      'description': description,
      'pricePerMeeting': pricePerMeeting,
      'isActive': isActive,
      'sks': sks, // ← tambah ini
      'meetings': meetings.map((m) => m.toMap()).toList(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  String get formattedPrice =>
      'Rp ${pricePerMeeting.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
}
