import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/jole_request_model.dart';

final joleRepositoryProvider = Provider<JoleRepository>((ref) {
  return JoleRepository();
});

class JoleRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'jole_requests';

  // Stream request milik user
  Stream<List<JoleRequestModel>> watchUserRequests(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(JoleRequestModel.fromFirestore).toList());
  }

  // Stream semua request (untuk admin)
  Stream<List<JoleRequestModel>> watchAllRequests() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(JoleRequestModel.fromFirestore).toList());
  }

  // Stream request by status (untuk admin)
  Stream<List<JoleRequestModel>> watchRequestsByStatus(JoleStatus status) {
    return _firestore
        .collection(_collection)
        .where('status', isEqualTo: status.key)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(JoleRequestModel.fromFirestore).toList());
  }

  // Buat request jole baru
  Future<String> createRequest(JoleRequestModel request) async {
    final doc = await _firestore
        .collection(_collection)
        .add(request.toFirestore());
    return doc.id;
  }

  // Update status request
  Future<void> updateStatus(
    String requestId,
    JoleStatus status, {
    String? adminNote,
    String? adminId,
  }) async {
    final data = <String, dynamic>{
      'status': status.key,
      'updatedAt': DateTime.now(),
    };
    if (adminNote != null) data['adminNote'] = adminNote;
    if (adminId != null) data['adminId'] = adminId;

    await _firestore.collection(_collection).doc(requestId).update(data);
  }

  // Batalkan request
  Future<void> cancelRequest(String requestId) async {
    await _firestore.collection(_collection).doc(requestId).update({
      'status': JoleStatus.cancelled.key,
      'updatedAt': DateTime.now(),
    });
  }

  // Ambil satu request
  Future<JoleRequestModel?> getRequest(String requestId) async {
    final doc = await _firestore.collection(_collection).doc(requestId).get();
    if (!doc.exists) return null;
    return JoleRequestModel.fromFirestore(doc);
  }

  // Assign admin ke request
  Future<void> assignAdmin(
    String requestId, {
    required String adminId,
    required String adminName,
  }) async {
    await _firestore.collection(_collection).doc(requestId).update({
      'assignedAdminId': adminId,
      'assignedAdminName': adminName,
      'updatedAt': DateTime.now(),
    });
  }
}
