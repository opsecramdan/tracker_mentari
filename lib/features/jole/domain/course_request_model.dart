import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum CourseRequestStatus { pending, approved, rejected }

extension CourseRequestStatusExt on CourseRequestStatus {
  String get key {
    switch (this) {
      case CourseRequestStatus.pending:
        return 'pending';
      case CourseRequestStatus.approved:
        return 'approved';
      case CourseRequestStatus.rejected:
        return 'rejected';
    }
  }

  String get label {
    switch (this) {
      case CourseRequestStatus.pending:
        return 'Menunggu';
      case CourseRequestStatus.approved:
        return 'Disetujui';
      case CourseRequestStatus.rejected:
        return 'Ditolak';
    }
  }

  Color get color {
    switch (this) {
      case CourseRequestStatus.pending:
        return const Color(0xFFFFA726);
      case CourseRequestStatus.approved:
        return const Color(0xFF43A047);
      case CourseRequestStatus.rejected:
        return const Color(0xFFEF5350);
    }
  }
}

class CourseRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String courseName;
  final int sks;
  final int semester;
  final CourseRequestStatus status;
  final String? adminNote;
  final DateTime createdAt;
  final DateTime? processedAt;

  const CourseRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.courseName,
    required this.sks,
    required this.semester,
    required this.status,
    this.adminNote,
    required this.createdAt,
    this.processedAt,
  });

  factory CourseRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CourseRequestModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userEmail: data['userEmail'] ?? '',
      courseName: data['courseName'] ?? '',
      sks: data['sks'] ?? 3,
      semester: data['semester'] ?? 1,
      status: CourseRequestStatus.values.firstWhere(
        (e) => e.key == (data['status'] ?? 'pending'),
        orElse: () => CourseRequestStatus.pending,
      ),
      adminNote: data['adminNote'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      processedAt: data['processedAt'] != null
          ? (data['processedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'courseName': courseName,
      'sks': sks,
      'semester': semester,
      'status': status.key,
      if (adminNote != null) 'adminNote': adminNote,
      'createdAt': createdAt,
      if (processedAt != null) 'processedAt': processedAt,
    };
  }
}
