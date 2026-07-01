import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../domain/meeting_model.dart';

final meetingRepositoryProvider = Provider<MeetingRepository>((ref) {
  return MeetingRepository();
});

class MeetingRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream meetings
  Stream<List<MeetingModel>> watchMeetings(String courseId) {
    return _firestore
        .collection(AppConstants.meetingsCollection)
        .where('courseId', isEqualTo: courseId)
        .orderBy('meetingNumber')
        .snapshots()
        .map((snap) => snap.docs.map(MeetingModel.fromFirestore).toList());
  }

  // Stream activities
  Stream<List<ActivityModel>> watchActivities(String meetingId) {
    return _firestore
        .collection(AppConstants.activitiesCollection)
        .where('meetingId', isEqualTo: meetingId)
        .snapshots()
        .map((snap) => snap.docs.map(ActivityModel.fromFirestore).toList());
  }

  // Tambah pertemuan regular baru
  Future<void> addMeeting({
    required String courseId,
    required int meetingNumber,
    required int week,
    MeetingType meetingType = MeetingType.regular,
    String? customTitle,
    DateTime? date,
  }) async {
    final batch = _firestore.batch();

    final meetingRef = _firestore
        .collection(AppConstants.meetingsCollection)
        .doc();

    batch.set(meetingRef, {
      'courseId': courseId,
      'meetingNumber': meetingNumber,
      'week': week,
      'completed': false,
      'meetingType': meetingType.key,
      if (customTitle != null) 'customTitle': customTitle,
      if (date != null) 'date': date,
    });

    // Generate activities berdasarkan tipe meeting
    if (meetingType == MeetingType.regular) {
      // Regular: 4 activities seperti biasa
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
    } else {
      // UTS/UAS: hanya 1 activity (submit)
      final activityRef = _firestore
          .collection(AppConstants.activitiesCollection)
          .doc();
      batch.set(activityRef, {
        'meetingId': meetingRef.id,
        'type': 'submit',
        'completed': false,
      });
    }

    await batch.commit();
  }

  // Hapus meeting + activities
  Future<void> deleteMeeting(String meetingId) async {
    final batch = _firestore.batch();

    // Hapus activities
    final activities = await _firestore
        .collection(AppConstants.activitiesCollection)
        .where('meetingId', isEqualTo: meetingId)
        .get();
    for (final doc in activities.docs) {
      batch.delete(doc.reference);
    }

    // Hapus meeting
    batch.delete(
      _firestore.collection(AppConstants.meetingsCollection).doc(meetingId),
    );

    await batch.commit();
  }

  // Edit judul custom meeting
  Future<void> updateMeetingTitle(String meetingId, String customTitle) async {
    await _firestore
        .collection(AppConstants.meetingsCollection)
        .doc(meetingId)
        .update({'customTitle': customTitle});
  }

  // Toggle activity
  Future<void> toggleActivity(String activityId, bool completed) async {
    await _firestore
        .collection(AppConstants.activitiesCollection)
        .doc(activityId)
        .update({'completed': completed});
  }

  // Update meeting status
  Future<void> updateMeetingStatus(String meetingId, bool completed) async {
    await _firestore
        .collection(AppConstants.meetingsCollection)
        .doc(meetingId)
        .update({'completed': completed});
  }

  // Set tanggal meeting
  Future<void> setMeetingDate(String meetingId, DateTime date) async {
    await _firestore
        .collection(AppConstants.meetingsCollection)
        .doc(meetingId)
        .update({'date': date});
  }

  // Hapus tanggal meeting
  Future<void> removeMeetingDate(String meetingId) async {
    await _firestore
        .collection(AppConstants.meetingsCollection)
        .doc(meetingId)
        .update({'date': FieldValue.delete()});
  }

  // Set deadline manual
  Future<void> setDeadline(String meetingId, DateTime deadline) async {
    await _firestore
        .collection(AppConstants.meetingsCollection)
        .doc(meetingId)
        .update({'deadline': deadline});
  }

  // Set deadline otomatis — Sabtu di minggu yang sama dengan date
  Future<void> setAutoDeadline(String meetingId, DateTime date) async {
    // Hitung hari Sabtu di minggu yang sama
    // weekday: 1=Senin, 6=Sabtu, 7=Minggu
    final daysUntilSaturday = 6 - date.weekday;
    final saturday = daysUntilSaturday >= 0
        ? date.add(Duration(days: daysUntilSaturday))
        : date.add(Duration(days: 6 - date.weekday + 7));

    // Set deadline jam 23:59 hari Sabtu
    final deadline = DateTime(
      saturday.year,
      saturday.month,
      saturday.day,
      23,
      59,
      59,
    );

    await _firestore
        .collection(AppConstants.meetingsCollection)
        .doc(meetingId)
        .update({'deadline': deadline});
  }

  // Hapus deadline
  Future<void> removeDeadline(String meetingId) async {
    await _firestore
        .collection(AppConstants.meetingsCollection)
        .doc(meetingId)
        .update({'deadline': FieldValue.delete()});
  }
}
