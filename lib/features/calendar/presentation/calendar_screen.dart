import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../course/data/course_repository.dart';
import '../../course/domain/course_model.dart';
import '../../meetings/data/meeting_repository.dart';
import '../../meetings/domain/meeting_model.dart';

// Model untuk event di calendar
class CalendarEvent {
  final String title;
  final bool completed;
  final Color color;
  final String courseId;

  const CalendarEvent({
    required this.title,
    required this.completed,
    required this.color,
    required this.courseId,
  });
}

// Provider untuk semua events (meeting yang punya tanggal)
final calendarEventsProvider =
    FutureProvider<Map<DateTime, List<CalendarEvent>>>((ref) async {
      final user = ref.watch(authServiceProvider).currentUser;
      if (user == null) return {};

      final courses = await ref
          .watch(courseRepositoryProvider)
          .watchCourses(user.uid)
          .first;

      final Map<DateTime, List<CalendarEvent>> events = {};

      for (final course in courses) {
        final color = Color(int.parse('FF${course.colorHex}', radix: 16));
        final meetings = await ref
            .read(meetingRepositoryProvider)
            .watchMeetings(course.id)
            .first;

        for (final meeting in meetings) {
          if (meeting.date == null) continue;

          // Normalize tanggal (hapus jam/menit/detik)
          final date = DateTime(
            meeting.date!.year,
            meeting.date!.month,
            meeting.date!.day,
          );

          events[date] ??= [];
          events[date]!.add(
            CalendarEvent(
              title: '${course.name} — ${meeting.displayTitle}',
              completed: meeting.completed,
              color: color,
              courseId: course.id,
            ),
          );
        }
      }

      return events;
    });

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  List<CalendarEvent> _getEventsForDay(
    Map<DateTime, List<CalendarEvent>> events,
    DateTime day,
  ) {
    return events[_normalizeDate(day)] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(calendarEventsProvider);
    final user = ref.watch(authServiceProvider).currentUser;
    final coursesStream = ref
        .watch(courseRepositoryProvider)
        .watchCourses(user?.uid ?? '');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender'),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.refresh(calendarEventsProvider),
          ),
        ],
      ),
      body: eventsAsync.when(
        data: (events) => Column(
          children: [
            // Calendar
            TableCalendar<CalendarEvent>(
              firstDay: DateTime.utc(2024, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              eventLoader: (day) => _getEventsForDay(events, day),
              calendarFormat: CalendarFormat.month,
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                markerDecoration: const BoxDecoration(
                  color: Colors.transparent,
                ),
                markersMaxCount: 3,
              ),
              // Custom marker builder
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, date, dayEvents) {
                  if (dayEvents.isEmpty) return const SizedBox();

                  // Hitung selesai vs belum
                  final completed = dayEvents.where((e) => e.completed).length;
                  final incomplete = dayEvents.length - completed;

                  return Positioned(
                    bottom: 4,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Dot hijau jika ada yang selesai
                        if (completed > 0)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                        // Dot oranye jika ada yang belum selesai
                        if (incomplete > 0)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: const BoxDecoration(
                              color: Colors.orange,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Legend
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _buildLegend(Colors.green, 'Selesai'),
                  const SizedBox(width: 16),
                  _buildLegend(Colors.orange, 'Belum selesai'),
                  const Spacer(),
                  // Total event hari ini
                  Builder(
                    builder: (context) {
                      final todayEvents = _getEventsForDay(
                        events,
                        _selectedDay,
                      );
                      if (todayEvents.isEmpty) return const SizedBox();
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${todayEvents.length} pertemuan',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Header tanggal terpilih
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Icon(
                    Icons.event,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatSelectedDay(_selectedDay),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),

            // List pertemuan di tanggal terpilih
            Expanded(
              child: Builder(
                builder: (context) {
                  final selectedEvents = _getEventsForDay(events, _selectedDay);

                  if (selectedEvents.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.event_available,
                            size: 48,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Tidak ada pertemuan di hari ini',
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Set tanggal pertemuan di tab Pertemuan',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: selectedEvents.length,
                    itemBuilder: (context, index) {
                      final event = selectedEvents[index];
                      return _EventCard(event: event);
                    },
                  );
                },
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Gagal memuat kalender')),
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  String _formatSelectedDay(DateTime day) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${days[day.weekday - 1]}, ${day.day} ${months[day.month - 1]} ${day.year}';
  }
}

// Card event per pertemuan
class _EventCard extends StatelessWidget {
  final CalendarEvent event;

  const _EventCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: event.completed
              ? Colors.green.withOpacity(0.3)
              : Colors.orange.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: event.completed
              ? Colors.green.withOpacity(0.15)
              : Colors.orange.withOpacity(0.15),
          child: Icon(
            event.completed
                ? Icons.check_circle_rounded
                : Icons.pending_rounded,
            color: event.completed ? Colors.green : Colors.orange,
            size: 22,
          ),
        ),
        title: Text(
          event.title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: event.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              event.completed ? 'Sudah selesai' : 'Belum selesai',
              style: TextStyle(
                fontSize: 12,
                color: event.completed ? Colors.green : Colors.orange,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        trailing: Icon(
          event.completed ? Icons.check_circle : Icons.radio_button_unchecked,
          color: event.completed ? Colors.green : Colors.orange,
        ),
      ),
    );
  }
}

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
