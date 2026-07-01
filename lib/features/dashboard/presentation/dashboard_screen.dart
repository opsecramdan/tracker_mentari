import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_service.dart'; // ← tambahkan
import '../../auth/presentation/auth_controller.dart';
import '../../course/data/course_repository.dart';
import '../../course/domain/course_model.dart';
import '../../meetings/data/meeting_repository.dart';
import '../../meetings/domain/meeting_model.dart';
import '../../../core/widgets/reminder_banner.dart';
import '../../meetings/domain/meeting_model.dart';
import '../../course/domain/course_model.dart';
import '../../notification/data/notification_repository.dart';
import '../../notification/presentation/notification_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authServiceProvider).currentUser;
    final coursesStream = ref
        .watch(courseRepositoryProvider)
        .watchCourses(user?.uid ?? '');

    final greeting = _getGreeting();
    final firstName = user?.displayName?.split(' ').first ?? 'Mahasiswa';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tracker Mentari'),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final user = ref.watch(authServiceProvider).currentUser;
              if (user == null) return const SizedBox();

              final unreadAsync = ref.watch(
                StreamProvider(
                  (ref) => ref
                      .read(notificationRepositoryProvider)
                      .watchUnreadCount(user.uid),
                ),
              );

              final unread = unreadAsync.value ?? 0;

              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationScreen(),
                      ),
                    ),
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<CourseModel>>(
          stream: coursesStream,
          builder: (context, snapshot) {
            final courses = snapshot.data ?? [];

            return RefreshIndicator(
              onRefresh: () async {},
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header greeting
                  _buildHeader(context, greeting, firstName),
                  const SizedBox(height: 16),

                  // Reminder banner
                  const ReminderBanner(),
                  const SizedBox(height: 4),

                  // Summary cards
                  _buildSummaryCards(context, ref, courses),
                  const SizedBox(height: 20),

                  // Deadline Alert Section
                  if (courses.isNotEmpty)
                    _DeadlineAlertSection(courses: courses),

                  // Progress mata kuliah
                  if (courses.isNotEmpty) ...[
                    Text(
                      'Progress Mata Kuliah',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...courses.map(
                      (course) => _CourseProgressCard(course: course),
                    ),
                  ],

                  if (courses.isEmpty) _buildEmptyState(context),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  Widget _buildHeader(BuildContext context, String greeting, String firstName) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $firstName! 👋',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Yuk cek aktivitas Mentari hari ini',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
            ],
          ),
        ),
        // Tanggal
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                _getDayName(),
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${DateTime.now().day}',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Text(
                _getMonthName(),
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getDayName() {
    const days = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
    return days[DateTime.now().weekday % 7];
  }

  String _getMonthName() {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return months[DateTime.now().month - 1];
  }

  Widget _buildSummaryCards(
    BuildContext context,
    WidgetRef ref,
    List<CourseModel> courses,
  ) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            icon: Icons.book_outlined,
            label: 'Mata Kuliah',
            value: '${courses.length}',
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: _IncompleteMeetingsCard(courses: courses)),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 60),
          Icon(Icons.school_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Belum ada mata kuliah',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            'Tambahkan di tab Pertemuan',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// Summary card sederhana
class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: color.withOpacity(0.8)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Card khusus untuk incomplete meetings (butuh stream)
class _IncompleteMeetingsCard extends ConsumerWidget {
  final List<CourseModel> courses;

  const _IncompleteMeetingsCard({required this.courses});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (courses.isEmpty) {
      return _buildCard(context, '0', Colors.orange);
    }

    return FutureBuilder<int>(
      future: _countIncompleteMeetings(ref, courses),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        final color = count == 0 ? Colors.green : Colors.orange;
        return _buildCard(context, '$count', color);
      },
    );
  }

  Future<int> _countIncompleteMeetings(
    WidgetRef ref,
    List<CourseModel> courses,
  ) async {
    int total = 0;
    for (final course in courses) {
      final meetings = await ref
          .read(meetingRepositoryProvider)
          .watchMeetings(course.id)
          .first;
      total += meetings.where((m) => !m.completed).length;
    }
    return total;
  }

  Widget _buildCard(BuildContext context, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.pending_actions_outlined, color: color, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                'Belum\nSelesai',
                style: TextStyle(fontSize: 12, color: color.withOpacity(0.8)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Card progress per mata kuliah
class _CourseProgressCard extends ConsumerWidget {
  final CourseModel course;

  const _CourseProgressCard({required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = Color(int.parse('FF${course.colorHex}', radix: 16));

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<List<MeetingModel>>(
          stream: ref.watch(meetingRepositoryProvider).watchMeetings(course.id),
          builder: (context, snapshot) {
            final meetings = snapshot.data ?? [];
            final completed = meetings.where((m) => m.completed).length;
            final total = meetings.length;
            final percent = total == 0 ? 0.0 : completed / total;

            // Cari meeting belum selesai pertama
            final nextMeeting = meetings.where((m) => !m.completed).isNotEmpty
                ? meetings.firstWhere((m) => !m.completed)
                : null;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: color,
                      child: Text(
                        course.name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            course.lecturer,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Persentase
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: percent == 1.0
                            ? Colors.green.withOpacity(0.1)
                            : color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${(percent * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: percent == 1.0 ? Colors.green : color,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Progress bar
                LinearProgressIndicator(
                  value: percent,
                  backgroundColor: Colors.grey.shade200,
                  color: percent == 1.0 ? Colors.green : color,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),

                // Info pertemuan
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$completed/$total pertemuan selesai',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    if (nextMeeting != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Pertemuan ${nextMeeting.meetingNumber} belum selesai',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.orange,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    else
                      const Text(
                        '✅ Semua selesai!',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

//Card _DeadlineAlertCard
class _DeadlineAlertCard extends StatelessWidget {
  final MeetingModel meeting;
  final CourseModel course;

  const _DeadlineAlertCard({required this.meeting, required this.course});

  @override
  Widget build(BuildContext context) {
    final days = meeting.daysUntilDeadline;
    if (days == null) return const SizedBox();

    Color cardColor;
    Color textColor;
    IconData icon;
    String label;

    if (meeting.isOverdue) {
      cardColor = Colors.red.shade50;
      textColor = Colors.red;
      icon = Icons.warning_amber_rounded;
      label = 'Terlambat ${days.abs()} hari!';
    } else if (days == 0) {
      cardColor = Colors.red.shade50;
      textColor = Colors.red;
      icon = Icons.alarm;
      label = 'Deadline hari ini!';
    } else if (days <= 3) {
      cardColor = Colors.orange.shade50;
      textColor = Colors.orange.shade800;
      icon = Icons.access_time;
      label = '$days hari lagi';
    } else {
      return const SizedBox();
    }

    final color = Color(int.parse('FF${course.colorHex}', radix: 16));

    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: textColor.withOpacity(0.3)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          radius: 20,
          child: Text(
            course.name.substring(0, 1).toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          meeting.displayTitle,
          style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
        ),
        subtitle: Text(course.name, style: const TextStyle(fontSize: 12)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: textColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: textColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//card _DeadlineAlertSection
class _DeadlineAlertSection extends ConsumerWidget {
  final List<CourseModel> courses;

  const _DeadlineAlertSection({required this.courses});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<_DeadlineItem>>(
      future: _getUpcomingDeadlines(ref),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const SizedBox();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.alarm, size: 18, color: Colors.red),
                const SizedBox(width: 6),
                Text(
                  'Deadline Mendekat',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${items.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...items.map(
              (item) => _DeadlineAlertCard(
                meeting: item.meeting,
                course: item.course,
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Future<List<_DeadlineItem>> _getUpcomingDeadlines(WidgetRef ref) async {
    final items = <_DeadlineItem>[];

    for (final course in courses) {
      final meetings = await ref
          .read(meetingRepositoryProvider)
          .watchMeetings(course.id)
          .first;

      for (final meeting in meetings) {
        if (meeting.completed || meeting.deadline == null) continue;
        final days = meeting.daysUntilDeadline;
        if (days != null && days <= 3) {
          items.add(_DeadlineItem(meeting: meeting, course: course));
        }
      }
    }

    // Sort: yang paling dekat deadline di atas
    items.sort(
      (a, b) => (a.meeting.daysUntilDeadline ?? 99).compareTo(
        b.meeting.daysUntilDeadline ?? 99,
      ),
    );

    return items;
  }
}

class _DeadlineItem {
  final MeetingModel meeting;
  final CourseModel course;

  _DeadlineItem({required this.meeting, required this.course});
}
