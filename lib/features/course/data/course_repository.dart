import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../domain/course_model.dart';
import '../../meetings/domain/meeting_model.dart';

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  return CourseRepository();
});

class CourseRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<CourseModel>> watchCourses(String userId) {
    return _firestore
        .collection(AppConstants.coursesCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(CourseModel.fromFirestore).toList());
  }

  Future<void> addCourse(CourseModel course) async {
    final docRef = await _firestore
        .collection(AppConstants.coursesCollection)
        .add(course.toFirestore());
    await _generateMeetings(docRef.id, course.sks);
  }

  // Edit nama, dosen, warna course
  Future<void> updateCourse(
    String courseId, {
    String? name,
    String? lecturer,
    String? colorHex,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (lecturer != null) data['lecturer'] = lecturer;
    if (colorHex != null) data['colorHex'] = colorHex;
    await _firestore
        .collection(AppConstants.coursesCollection)
        .doc(courseId)
        .update(data);
  }

  // Hapus course + semua meetings + activities
  Future<void> deleteCourse(String courseId) async {
    final batch = _firestore.batch();

    // Ambil semua meetings
    final meetings = await _firestore
        .collection(AppConstants.meetingsCollection)
        .where('courseId', isEqualTo: courseId)
        .get();

    for (final meeting in meetings.docs) {
      // Hapus semua activities tiap meeting
      final activities = await _firestore
          .collection(AppConstants.activitiesCollection)
          .where('meetingId', isEqualTo: meeting.id)
          .get();
      for (final activity in activities.docs) {
        batch.delete(activity.reference);
      }
      batch.delete(meeting.reference);
    }

    // Hapus course
    batch.delete(
      _firestore.collection(AppConstants.coursesCollection).doc(courseId),
    );

    await batch.commit();
  }

  Future<void> _generateMeetings(String courseId, int sks) async {
    final batch = _firestore.batch();
    final meetingsRef = _firestore.collection(AppConstants.meetingsCollection);

    // 3 SKS = 21 pertemuan, 2 SKS = 14 pertemuan
    final totalMeetings = sks == 3 ? 21 : 14;

    for (int i = 1; i <= totalMeetings; i++) {
      int week;
      if (sks == 3) {
        // 3 SKS: minggu ganjil = 2 pertemuan, minggu genap = 1 pertemuan
        // Pola per 3 pertemuan = 2 minggu
        // Pertemuan 1-2 = minggu 1, pertemuan 3 = minggu 2
        // Pertemuan 4-5 = minggu 3, pertemuan 6 = minggu 4, dst
        week = ((i - 1) ~/ 3) * 2 + ((i - 1) % 3 < 2 ? 1 : 2);
      } else {
        // 2 SKS: selalu 1 pertemuan per minggu
        week = i;
      }

      final meetingRef = meetingsRef.doc();
      batch.set(meetingRef, {
        'courseId': courseId,
        'meetingNumber': i,
        'week': week,
        'completed': false,
      });

      for (final type in ActivityType.values) {
        final activityRef = _firestore
            .collection(AppConstants.activitiesCollection)
            .doc();
        batch.set(activityRef, {
          'meetingId': meetingRef.id,
          'type': type.key,
          'completed': false,
        });
      }
    }
    await batch.commit();
  }
}
