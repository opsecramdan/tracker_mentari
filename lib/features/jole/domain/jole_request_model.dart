import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart'; // ← tambah ini untuk Color dan Icons

enum JoleStatus { pending, confirmed, inProgress, completed, cancelled }

extension JoleStatusExtension on JoleStatus {
  String get label {
    switch (this) {
      case JoleStatus.pending:
        return 'Menunggu';
      case JoleStatus.confirmed:
        return 'Dikonfirmasi';
      case JoleStatus.inProgress:
        return 'Sedang Dikerjakan';
      case JoleStatus.completed:
        return 'Selesai';
      case JoleStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  String get key {
    switch (this) {
      case JoleStatus.pending:
        return 'pending';
      case JoleStatus.confirmed:
        return 'confirmed';
      case JoleStatus.inProgress:
        return 'inProgress';
      case JoleStatus.completed:
        return 'completed';
      case JoleStatus.cancelled:
        return 'cancelled';
    }
  }

  Color get color {
    switch (this) {
      case JoleStatus.pending:
        return const Color(0xFFFFA726);
      case JoleStatus.confirmed:
        return const Color(0xFF42A5F5);
      case JoleStatus.inProgress:
        return const Color(0xFF7E57C2);
      case JoleStatus.completed:
        return const Color(0xFF43A047);
      case JoleStatus.cancelled:
        return const Color(0xFFEF5350);
    }
  }

  IconData get icon {
    switch (this) {
      case JoleStatus.pending:
        return Icons.hourglass_empty;
      case JoleStatus.confirmed:
        return Icons.thumb_up_outlined;
      case JoleStatus.inProgress:
        return Icons.engineering;
      case JoleStatus.completed:
        return Icons.check_circle;
      case JoleStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }
}

class JoleMeetingItem {
  final String meetingId;
  final int meetingNumber;
  final String meetingTitle;
  final int price;

  const JoleMeetingItem({
    required this.meetingId,
    required this.meetingNumber,
    required this.meetingTitle,
    required this.price,
  });

  factory JoleMeetingItem.fromMap(Map<String, dynamic> data) {
    return JoleMeetingItem(
      meetingId: data['meetingId'] ?? '',
      meetingNumber: data['meetingNumber'] ?? 0,
      meetingTitle: data['meetingTitle'] ?? '',
      price: data['price'] ?? 5000,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'meetingId': meetingId,
      'meetingNumber': meetingNumber,
      'meetingTitle': meetingTitle,
      'price': price,
    };
  }
}

class JoleRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String courseId;
  final String courseName;
  final List<JoleMeetingItem> meetings;
  final int totalPrice;
  final JoleStatus status;
  final String? adminNote;
  final String? adminId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? notes; // ← tambah ini
  final String? assignedAdminId; // ← admin yang handle
  final String? assignedAdminName; // ← nama admin

  const JoleRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.courseId,
    required this.courseName,
    required this.meetings,
    required this.totalPrice,
    required this.status,
    this.adminNote,
    this.adminId,
    required this.createdAt,
    this.updatedAt,
    this.notes, // ← tambah ini
    this.assignedAdminId,
    this.assignedAdminName,
  });

  factory JoleRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return JoleRequestModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userEmail: data['userEmail'] ?? '',
      courseId: data['courseId'] ?? '',
      courseName: data['courseName'] ?? '',
      meetings: (data['meetings'] as List<dynamic>? ?? [])
          .map((m) => JoleMeetingItem.fromMap(m as Map<String, dynamic>))
          .toList(),
      totalPrice: data['totalPrice'] ?? 0,
      status: JoleStatus.values.firstWhere(
        (e) => e.key == (data['status'] ?? 'pending'),
        orElse: () => JoleStatus.pending,
      ),
      adminNote: data['adminNote'],
      adminId: data['adminId'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
      notes: data['notes'], // ← tambah ini
      assignedAdminId: data['assignedAdminId'],
      assignedAdminName: data['assignedAdminName'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'courseId': courseId,
      'courseName': courseName,
      'meetings': meetings.map((m) => m.toMap()).toList(),
      'totalPrice': totalPrice,
      'status': status.key,
      'adminNote': adminNote,
      'adminId': adminId,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      if (notes != null) 'notes': notes, // ← tambah ini
      if (assignedAdminId != null) 'assignedAdminId': assignedAdminId,
      if (assignedAdminName != null) 'assignedAdminName': assignedAdminName,
    };
  }

  String get formattedPrice =>
      'Rp ${totalPrice.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
}
