import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../jole/data/course_request_repository.dart';
import '../../jole/data/jole_course_repository.dart';
import '../../jole/domain/course_request_model.dart';
import '../../jole/domain/jole_course_model.dart';
import '../../notification/data/notification_repository.dart';
import '../../notification/domain/notification_model.dart';

class AdminCourseRequestScreen extends ConsumerWidget {
  const AdminCourseRequestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsStream = ref
        .watch(courseRequestRepositoryProvider)
        .watchAllRequests();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Matkul Baru'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<CourseRequestModel>>(
        stream: requestsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final requests = snapshot.data ?? [];

          if (requests.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada request matkul',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          final pending = requests
              .where((r) => r.status == CourseRequestStatus.pending)
              .toList();
          final processed = requests
              .where((r) => r.status != CourseRequestStatus.pending)
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (pending.isNotEmpty) ...[
                Row(
                  children: [
                    const Text(
                      'Menunggu Review',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${pending.length}',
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
                ...pending.map(
                  (r) => _CourseRequestCard(
                    request: r,
                    onApprove: () => _approveRequest(context, ref, r),
                    onReject: () => _rejectRequest(context, ref, r),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (processed.isNotEmpty) ...[
                const Text(
                  'Riwayat',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                ...processed.map(
                  (r) => _CourseRequestCard(
                    request: r,
                    onApprove: null,
                    onReject: null,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _approveRequest(
    BuildContext context,
    WidgetRef ref,
    CourseRequestModel request,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Setujui Request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Matkul: ${request.courseName}'),
            Text('SKS: ${request.sks} SKS'),
            Text('Semester: ${request.semester}'),
            const SizedBox(height: 8),
            const Text(
              'Matkul akan otomatis ditambahkan ke daftar JOLE.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);

              // Generate meetings berdasarkan SKS
              final price = 5000;
              final meetings = List.generate(
                request.sks == 3 ? 21 : 14,
                (i) => JoleCourseItem(
                  title: 'Pertemuan ${i + 1}',
                  pricePerMeeting: price,
                ),
              );

              // Tambah ke jole_courses
              await ref
                  .read(joleCourseRepositoryProvider)
                  .addCourse(
                    courseName: request.courseName,
                    description:
                        '${request.sks} SKS · Semester ${request.semester}',
                    pricePerMeeting: price,
                    meetings: meetings,
                    sks: request.sks,
                  );

              // Update status request
              await ref
                  .read(courseRequestRepositoryProvider)
                  .updateStatus(
                    request.id,
                    CourseRequestStatus.approved,
                    adminNote: 'Mata kuliah telah ditambahkan ke daftar JOLE.',
                  );

              // Kirim notifikasi ke user
              await ref
                  .read(notificationRepositoryProvider)
                  .sendNotification(
                    userId: request.userId,
                    title: '✅ Request Matkul Disetujui!',
                    message:
                        'Mata kuliah "${request.courseName}" telah ditambahkan ke daftar JOLE. Kamu sekarang bisa request joki untuk matkul ini!',
                    type: NotificationType.courseRequestApproved,
                    referenceId: request.id,
                  );

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Request disetujui & matkul ditambahkan!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
  }

  void _rejectRequest(
    BuildContext context,
    WidgetRef ref,
    CourseRequestModel request,
  ) {
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Tolak request "${request.courseName}"?'),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Alasan penolakan (opsional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);

              await ref
                  .read(courseRequestRepositoryProvider)
                  .updateStatus(
                    request.id,
                    CourseRequestStatus.rejected,
                    adminNote: noteController.text.trim(),
                  );

              // Notif ke user
              await ref
                  .read(notificationRepositoryProvider)
                  .sendNotification(
                    userId: request.userId,
                    title: '❌ Request Matkul Ditolak',
                    message:
                        'Request mata kuliah "${request.courseName}" ditolak.'
                        '${noteController.text.trim().isNotEmpty ? ' Alasan: ${noteController.text.trim()}' : ''}',
                    type: NotificationType.courseRequestRejected,
                    referenceId: request.id,
                  );

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Request ditolak'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }
}

class _CourseRequestCard extends StatelessWidget {
  final CourseRequestModel request;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  const _CourseRequestCard({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final status = request.status;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: status.color.withOpacity(0.3), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.courseName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: status.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.label,
                    style: TextStyle(
                      fontSize: 11,
                      color: status.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '👤 ${request.userName} · ${request.userEmail}',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            Text(
              '📚 ${request.sks} SKS · Semester ${request.semester}',
              style: const TextStyle(fontSize: 13),
            ),

            if (request.adminNote != null && request.adminNote!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Catatan: ${request.adminNote}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],

            // Action buttons
            if (onApprove != null && onReject != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onReject,
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Tolak',
                        style: TextStyle(color: Colors.red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onApprove,
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Setujui'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
