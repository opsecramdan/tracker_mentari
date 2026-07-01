import 'package:cloud_firestore/cloud_firestore.dart';

enum ActivityType { pretest, forum, posttest, questionnaire, submit }

extension ActivityTypeExtension on ActivityType {
  String get label {
    switch (this) {
      case ActivityType.pretest:
        return 'Pretest';
      case ActivityType.forum:
        return 'Forum Diskusi';
      case ActivityType.posttest:
        return 'Posttest';
      case ActivityType.questionnaire:
        return 'Kuesioner';
      case ActivityType.submit:
        return 'Submit UTS/UAS';
    }
  }

  String get key {
    switch (this) {
      case ActivityType.pretest:
        return 'pretest';
      case ActivityType.forum:
        return 'forum';
      case ActivityType.posttest:
        return 'posttest';
      case ActivityType.questionnaire:
        return 'questionnaire';
      case ActivityType.submit:
        return 'submit';
    }
  }
}

enum MeetingType { regular, uts, uas }

extension MeetingTypeExtension on MeetingType {
  String get label {
    switch (this) {
      case MeetingType.regular:
        return 'Pertemuan';
      case MeetingType.uts:
        return 'UTS';
      case MeetingType.uas:
        return 'UAS';
    }
  }

  String get key {
    switch (this) {
      case MeetingType.regular:
        return 'regular';
      case MeetingType.uts:
        return 'uts';
      case MeetingType.uas:
        return 'uas';
    }
  }
}

class ActivityModel {
  final String id;
  final String meetingId;
  final ActivityType type;
  final bool completed;

  const ActivityModel({
    required this.id,
    required this.meetingId,
    required this.type,
    required this.completed,
  });

  factory ActivityModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ActivityModel(
      id: doc.id,
      meetingId: data['meetingId'] ?? '',
      type: ActivityType.values.firstWhere(
        (e) => e.key == data['type'],
        orElse: () => ActivityType.pretest,
      ),
      completed: data['completed'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {'meetingId': meetingId, 'type': type.key, 'completed': completed};
  }

  ActivityModel copyWith({bool? completed}) {
    return ActivityModel(
      id: id,
      meetingId: meetingId,
      type: type,
      completed: completed ?? this.completed,
    );
  }
}

class MeetingModel {
  final String id;
  final String courseId;
  final int meetingNumber;
  final int week;
  final bool completed;
  final DateTime? date;
  final DateTime? deadline;
  final MeetingType meetingType;
  final String? customTitle;
  final List<ActivityModel> activities;

  const MeetingModel({
    required this.id,
    required this.courseId,
    required this.meetingNumber,
    required this.week,
    required this.completed,
    this.date,
    this.deadline,
    this.meetingType = MeetingType.regular,
    this.customTitle,
    this.activities = const [],
  });

  factory MeetingModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MeetingModel(
      id: doc.id,
      courseId: data['courseId'] ?? '',
      meetingNumber: data['meetingNumber'] ?? 1,
      week: data['week'] ?? 1,
      completed: data['completed'] ?? false,
      date: data['date'] != null ? (data['date'] as Timestamp).toDate() : null,
      deadline:
          data['deadline'] !=
              null // ← tambah ini
          ? (data['deadline'] as Timestamp).toDate()
          : null,
      meetingType: MeetingType.values.firstWhere(
        (e) => e.key == (data['meetingType'] ?? 'regular'),
        orElse: () => MeetingType.regular,
      ),
      customTitle: data['customTitle'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'courseId': courseId,
      'meetingNumber': meetingNumber,
      'week': week,
      'completed': completed,
      if (date != null) 'date': date,
      if (deadline != null) 'deadline': deadline, // new
      'meetingType': meetingType.key,
      if (customTitle != null) 'customTitle': customTitle,
    };
  }

  // Cek apakah sudah melewati deadline
  bool get isOverdue {
    if (completed) return false;
    if (deadline == null) return false;
    return DateTime.now().isAfter(deadline!);
  }

  // Cek apakah deadline hari ini
  bool get isDueToday {
    if (completed) return false;
    if (deadline == null) return false;
    final now = DateTime.now();
    return deadline!.year == now.year &&
        deadline!.month == now.month &&
        deadline!.day == now.day;
  }

  // Sisa hari sampai deadline
  int? get daysUntilDeadline {
    if (deadline == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadlineDay = DateTime(
      deadline!.year,
      deadline!.month,
      deadline!.day,
    );
    return deadlineDay.difference(today).inDays;
  }

  // Title yang ditampilkan
  String get displayTitle {
    switch (meetingType) {
      case MeetingType.uts:
        return 'UTS';
      case MeetingType.uas:
        return 'UAS';
      case MeetingType.regular:
        return customTitle ?? 'Pertemuan $meetingNumber';
    }
  }

  int get completedActivities => activities.where((a) => a.completed).length;

  int get totalActivities => activities.length;

  double get progressPercent =>
      totalActivities == 0 ? 0 : completedActivities / totalActivities;

  bool get isFullyCompleted =>
      totalActivities > 0 && completedActivities == totalActivities;
}
