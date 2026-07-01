import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/data/auth_service.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/course/data/course_repository.dart';
import '../../features/course/domain/course_model.dart';
import '../../features/meetings/data/meeting_repository.dart';
import '../../features/meetings/domain/meeting_model.dart';
import '../../features/notification/presentation/reminder_controller.dart';
import '../../features/notification/services/notification_service.dart';

// Provider untuk cek reminder
final reminderDataProvider = StreamProvider<List<_ReminderItem>>((ref) async* {
  final user = ref.watch(authServiceProvider).currentUser;
  if (user == null) {
    yield [];
    return;
  }

  final coursesStream = ref
      .watch(courseRepositoryProvider)
      .watchCourses(user.uid);

  await for (final courses in coursesStream) {
    final reminders = <_ReminderItem>[];

    for (final course in courses) {
      final meetings = await ref
          .read(meetingRepositoryProvider)
          .watchMeetings(course.id)
          .first;

      final incomplete = meetings.where((m) => !m.completed).toList();
      if (incomplete.isNotEmpty) {
        reminders.add(
          _ReminderItem(course: course, incompleteMeetings: incomplete),
        );
      }
    }

    yield reminders;
  }
});

class _ReminderItem {
  final CourseModel course;
  final List<MeetingModel> incompleteMeetings;

  _ReminderItem({required this.course, required this.incompleteMeetings});
}

// Banner reminder di dashboard
class ReminderBanner extends ConsumerStatefulWidget {
  const ReminderBanner({super.key});

  @override
  ConsumerState<ReminderBanner> createState() => _ReminderBannerState();
}

class _ReminderBannerState extends ConsumerState<ReminderBanner> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final reminderSettings = ref.watch(reminderControllerProvider);

    if (!reminderSettings.enabled || _dismissed) return const SizedBox();

    final reminderData = ref.watch(reminderDataProvider);

    return reminderData.when(
      data: (items) {
        if (items.isEmpty) return const SizedBox();

        final totalIncomplete = items.fold(
          0,
          (sum, i) => sum + i.incompleteMeetings.length,
        );

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.orange.shade700, Colors.orange.shade500],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    const Icon(
                      Icons.notifications_active,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Reminder Mentari! 📚',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Deskripsi
                Text(
                  'Kamu punya $totalIncomplete pertemuan yang belum selesai di ${items.length} mata kuliah.',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 12),

                // List mata kuliah belum selesai
                ...items.take(3).map((item) {
                  final color = Color(
                    int.parse('FF${item.course.colorHex}', radix: 16),
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: color, width: 2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${item.course.name} — ${item.incompleteMeetings.length} pertemuan belum selesai',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                if (items.length > 3)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '+${items.length - 3} mata kuliah lainnya',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),

                const SizedBox(height: 12),

                // Tombol aksi
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          for (int i = 0; i < items.length; i++) {
                            await NotificationService()
                                .showIncompleteMeetingNotification(
                                  courseName: items[i].course.name,
                                  incompleteMeetings:
                                      items[i].incompleteMeetings.length,
                                  notifId: i + 1,
                                );
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  '🔔 Reminder dikirim! (aktif di Android)',
                                ),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.notifications_active,
                          color: Colors.white,
                          size: 16,
                        ),
                        label: const Text(
                          'Kirim Reminder',
                          style: TextStyle(color: Colors.white),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => setState(() => _dismissed = true),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox(),
      error: (_, __) => const SizedBox(),
    );
  }
}
