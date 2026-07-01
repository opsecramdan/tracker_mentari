import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../meetings/data/meeting_repository.dart';
import '../../meetings/domain/meeting_model.dart';
import '../../course/data/course_repository.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';
import 'notification_service.dart';

final deadlineNotificationServiceProvider =
    Provider<DeadlineNotificationService>((ref) {
      return DeadlineNotificationService(ref);
    });

class DeadlineNotificationService {
  final Ref _ref;

  DeadlineNotificationService(this._ref);

  // Cek semua deadline dan kirim notifikasi jika perlu
  Future<void> checkAndNotify() async {
    try {
      final user = _ref.read(authServiceProvider).currentUser;
      if (user == null) return;

      final courses = await _ref
          .read(courseRepositoryProvider)
          .watchCourses(user.uid)
          .first;

      int notifId = 100; // mulai dari 100 biar tidak bentrok

      for (final course in courses) {
        final meetings = await _ref
            .read(meetingRepositoryProvider)
            .watchMeetings(course.id)
            .first;

        for (final meeting in meetings) {
          // Skip yang sudah selesai atau tidak ada deadline
          if (meeting.completed || meeting.deadline == null) continue;

          final days = meeting.daysUntilDeadline;
          if (days == null) continue;

          // Kirim notifikasi berdasarkan sisa hari
          if (days == 3) {
            await _sendDeadlineNotification(
              id: notifId++,
              courseName: course.name,
              meetingTitle: meeting.displayTitle,
              days: 3,
              isUrgent: false,
            );
          } else if (days == 1) {
            await _sendDeadlineNotification(
              id: notifId++,
              courseName: course.name,
              meetingTitle: meeting.displayTitle,
              days: 1,
              isUrgent: true,
            );
          } else if (days == 0) {
            await _sendDeadlineNotification(
              id: notifId++,
              courseName: course.name,
              meetingTitle: meeting.displayTitle,
              days: 0,
              isUrgent: true,
            );
          } else if (days < 0) {
            // Sudah overdue
            await _sendOverdueNotification(
              id: notifId++,
              courseName: course.name,
              meetingTitle: meeting.displayTitle,
              daysOverdue: days.abs(),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking deadlines: $e');
    }
  }

  Future<void> _sendDeadlineNotification({
    required int id,
    required String courseName,
    required String meetingTitle,
    required int days,
    required bool isUrgent,
  }) async {
    String title;
    String body;

    if (days == 0) {
      title = '🚨 Deadline Hari Ini!';
      body =
          '$courseName — $meetingTitle harus diselesaikan hari ini sebelum jam 23:59!';
    } else if (days == 1) {
      title = '⚠️ Deadline Besok!';
      body =
          '$courseName — $meetingTitle deadline besok. Jangan sampai terlambat!';
    } else {
      title = '📅 Deadline $days Hari Lagi';
      body =
          '$courseName — $meetingTitle akan berakhir dalam $days hari. Segera kerjakan!';
    }

    await NotificationService().showReminderNotification(
      id: id,
      title: title,
      body: body,
      isAlarm: isUrgent,
    );
  }

  Future<void> _sendOverdueNotification({
    required int id,
    required String courseName,
    required String meetingTitle,
    required int daysOverdue,
  }) async {
    await NotificationService().showReminderNotification(
      id: id,
      title: '❌ Deadline Terlewat!',
      body:
          '$courseName — $meetingTitle sudah melewati deadline $daysOverdue hari yang lalu!',
      isAlarm: true,
    );
  }
}
