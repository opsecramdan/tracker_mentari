import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../course/data/course_repository.dart';
import '../../meetings/data/meeting_repository.dart';

class ProfileStats {
  final int totalCourses;
  final int totalMeetings;
  final int completedMeetings;
  final int totalActivities;
  final int completedActivities;

  const ProfileStats({
    required this.totalCourses,
    required this.totalMeetings,
    required this.completedMeetings,
    required this.totalActivities,
    required this.completedActivities,
  });

  double get meetingPercent =>
      totalMeetings == 0 ? 0 : completedMeetings / totalMeetings;

  double get activityPercent =>
      totalActivities == 0 ? 0 : completedActivities / totalActivities;

  int get incompleteMeetings => totalMeetings - completedMeetings;
}

final profileStatsProvider = FutureProvider<ProfileStats>((ref) async {
  final user = ref.watch(authServiceProvider).currentUser;
  if (user == null) {
    return const ProfileStats(
      totalCourses: 0,
      totalMeetings: 0,
      completedMeetings: 0,
      totalActivities: 0,
      completedActivities: 0,
    );
  }

  final courses = await ref
      .watch(courseRepositoryProvider)
      .watchCourses(user.uid)
      .first;

  int totalMeetings = 0;
  int completedMeetings = 0;
  int totalActivities = 0;
  int completedActivities = 0;

  for (final course in courses) {
    final meetings = await ref
        .read(meetingRepositoryProvider)
        .watchMeetings(course.id)
        .first;

    totalMeetings += meetings.length;
    completedMeetings += meetings.where((m) => m.completed).length;

    for (final meeting in meetings) {
      final activities = await ref
          .read(meetingRepositoryProvider)
          .watchActivities(meeting.id)
          .first;

      totalActivities += activities.length;
      completedActivities += activities.where((a) => a.completed).length;
    }
  }

  return ProfileStats(
    totalCourses: courses.length,
    totalMeetings: totalMeetings,
    completedMeetings: completedMeetings,
    totalActivities: totalActivities,
    completedActivities: completedActivities,
  );
});
