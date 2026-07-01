import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/jole_course_model.dart';

final joleCourseRepositoryProvider = Provider<JoleCourseRepository>((ref) {
  return JoleCourseRepository();
});

class JoleCourseRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'jole_courses';

  // Stream semua matkul jole (aktif)
  Stream<List<JoleCourseModel>> watchActiveCourses() {
    return _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.map(JoleCourseModel.fromFirestore).toList());
  }

  // Stream semua matkul (untuk admin)
  Stream<List<JoleCourseModel>> watchAllCourses() {
    return _firestore
        .collection(_collection)
        .snapshots()
        .map((snap) => snap.docs.map(JoleCourseModel.fromFirestore).toList());
  }

  // Tambah matkul baru
  Future<void> addCourse({
    required String courseName,
    required String description,
    required int pricePerMeeting,
    required List<JoleCourseItem> meetings,
    int sks = 3, // ← tambah ini
  }) async {
    await _firestore.collection(_collection).add({
      'courseName': courseName,
      'description': description,
      'pricePerMeeting': pricePerMeeting,
      'isActive': true,
      'sks': sks, // ← tambah ini
      'meetings': meetings.map((m) => m.toMap()).toList(),
      'createdAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    });
  }

  // Update matkul
  Future<void> updateCourse(
    String id, {
    String? courseName,
    String? description,
    int? pricePerMeeting,
    List<JoleCourseItem>? meetings,
    int? sks, // ← tambah ini
  }) async {
    final data = <String, dynamic>{'updatedAt': DateTime.now()};
    if (courseName != null) data['courseName'] = courseName;
    if (description != null) data['description'] = description;
    if (pricePerMeeting != null) {
      data['pricePerMeeting'] = pricePerMeeting;
    }
    if (meetings != null) {
      data['meetings'] = meetings.map((m) => m.toMap()).toList();
    }
    if (sks != null) data['sks'] = sks; // ← tambah ini
    await _firestore.collection(_collection).doc(id).update(data);
  }

  // Toggle aktif/nonaktif
  Future<void> toggleActive(String id, bool isActive) async {
    await _firestore.collection(_collection).doc(id).update({
      'isActive': isActive,
      'updatedAt': DateTime.now(),
    });
  }

  // Hapus matkul
  Future<void> deleteCourse(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }
}
