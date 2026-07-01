import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../jole/data/jole_repository.dart';
import '../../jole/domain/jole_request_model.dart';
import '../../jole/presentation/jole_detail_screen.dart';

class AdminJoleScreen extends ConsumerWidget {
  const AdminJoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsStream = ref.watch(joleRepositoryProvider).watchAllRequests();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request JOLE'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<JoleRequestModel>>(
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
                  Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Belum ada request JOLE',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          // Group by status
          final pending = requests
              .where((r) => r.status == JoleStatus.pending)
              .toList();
          final active = requests
              .where(
                (r) =>
                    r.status == JoleStatus.confirmed ||
                    r.status == JoleStatus.inProgress,
              )
              .toList();
          final done = requests
              .where(
                (r) =>
                    r.status == JoleStatus.completed ||
                    r.status == JoleStatus.cancelled,
              )
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary
              Row(
                children: [
                  _StatusSummary(
                    label: 'Pending',
                    count: pending.length,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  _StatusSummary(
                    label: 'Aktif',
                    count: active.length,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  _StatusSummary(
                    label: 'Selesai',
                    count: done.length,
                    color: Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pending requests
              if (pending.isNotEmpty) ...[
                _SectionHeader(
                  title: '🔔 Menunggu Konfirmasi',
                  count: pending.length,
                ),
                const SizedBox(height: 8),
                ...pending.map(
                  (r) => _AdminRequestCard(
                    request: r,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JoleDetailScreen(requestId: r.id),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Active requests
              if (active.isNotEmpty) ...[
                _SectionHeader(
                  title: '⚡ Sedang Berjalan',
                  count: active.length,
                ),
                const SizedBox(height: 8),
                ...active.map(
                  (r) => _AdminRequestCard(
                    request: r,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JoleDetailScreen(requestId: r.id),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Done requests
              if (done.isNotEmpty) ...[
                _SectionHeader(title: '✅ Riwayat', count: done.length),
                const SizedBox(height: 8),
                ...done.map(
                  (r) => _AdminRequestCard(
                    request: r,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JoleDetailScreen(requestId: r.id),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatusSummary extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatusSummary({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$count', style: const TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}

class _AdminRequestCard extends StatelessWidget {
  final JoleRequestModel request;
  final VoidCallback onTap;

  const _AdminRequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = request.status;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: status.color.withOpacity(0.3), width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.userName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          request.userEmail,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(status.icon, size: 12, color: status.color),
                        const SizedBox(width: 4),
                        Text(
                          status.label,
                          style: TextStyle(
                            fontSize: 11,
                            color: status.color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                request.courseName,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${request.meetings.length} pertemuan',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  Text(
                    request.formattedPrice,
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
