import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { admin, user }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final DateTime createdAt;
  final UserRole role;
  final int? semester; // ← tambah ini
  final bool isDisabled;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.createdAt,
    this.role = UserRole.user,
    this.semester, // ← tambah ini
    this.isDisabled = false, // ← tambah
  });

  bool get isAdmin => role == UserRole.admin;

  factory UserModel.fromFirestore(Map<String, dynamic> data) {
    return UserModel(
      uid: data['uid'] ?? '',
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      photoUrl: data['photoUrl'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      role: data['role'] == 'admin' ? UserRole.admin : UserRole.user,
      semester: data['semester'], // ← tambah ini
      isDisabled: data['isDisabled'] ?? false, // ← tambah
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'createdAt': createdAt,
      'role': role == UserRole.admin ? 'admin' : 'user',
      if (semester != null) 'semester': semester, // ← tambah ini
      'isDisabled': isDisabled, // ← tambah
    };
  }
}
