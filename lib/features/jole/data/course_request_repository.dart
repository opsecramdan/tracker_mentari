import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/course_request_model.dart';

final courseRequestRepositoryProvider = Provider<CourseRequestRepository>((
  ref,
) {
  return CourseRequestRepository();
});

class CourseRequestRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'jole_course_requests';

  // Stream request milik user
  Stream<List<CourseRequestModel>> watchUserRequests(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(CourseRequestModel.fromFirestore).toList(),
        );
  }

  // Stream semua request (admin)
  Stream<List<CourseRequestModel>> watchAllRequests() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(CourseRequestModel.fromFirestore).toList(),
        );
  }

  // Buat request baru
  Future<void> createRequest({
    required String userId,
    required String userName,
    required String userEmail,
    required String courseName,
    required int sks,
    required int semester,
  }) async {
    await _firestore.collection(_collection).add({
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'courseName': courseName,
      'sks': sks,
      'semester': semester,
      'status': CourseRequestStatus.pending.key,
      'createdAt': DateTime.now(),
    });
  }

  // Update status (admin)
  Future<void> updateStatus(
    String id,
    CourseRequestStatus status, {
    String? adminNote,
  }) async {
    await _firestore.collection(_collection).doc(id).update({
      'status': status.key,
      if (adminNote != null) 'adminNote': adminNote,
      'processedAt': DateTime.now(),
    });
  }
}
