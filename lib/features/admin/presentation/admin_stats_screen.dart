import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../auth/domain/user_model.dart';
import '../../jole/domain/jole_request_model.dart';
import '../../jole/data/jole_repository.dart';

class AdminStatsScreen extends ConsumerWidget {
  const AdminStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik Admin'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<_AdminStat>>(
        future: _loadStats(ref),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final stats = snapshot.data ?? [];

          if (stats.isEmpty) {
            return const Center(child: Text('Belum ada data statistik'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary total
              _buildTotalSummary(context, stats),
              const SizedBox(height: 20),

              // Per admin stats
              Text(
                'Statistik per Admin',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...stats.map((stat) => _AdminStatCard(stat: stat)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTotalSummary(BuildContext context, List<_AdminStat> stats) {
    final totalHandled = stats.fold(0, (sum, s) => sum + s.totalHandled);
    final totalCompleted = stats.fold(0, (sum, s) => sum + s.completed);
    final totalPending = stats.fold(0, (sum, s) => sum + s.pending);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Keseluruhan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Total Request',
                    value: '$totalHandled',
                    color: Colors.blue,
                    icon: Icons.assignment,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Selesai',
                    value: '$totalCompleted',
                    color: Colors.green,
                    icon: Icons.check_circle,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Pending',
                    value: '$totalPending',
                    color: Colors.orange,
                    icon: Icons.pending,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<List<_AdminStat>> _loadStats(WidgetRef ref) async {
    // Ambil semua admin
    final usersSnap = await FirebaseFirestore.instance
        .collection(AppConstants.usersCollection)
        .where('role', isEqualTo: 'admin')
        .get();

    final admins = usersSnap.docs.map((doc) {
      final data = doc.data();
      data['uid'] = doc.id;
      return UserModel.fromFirestore(data);
    }).toList();

    // Ambil semua request
    final requests = await ref
        .read(joleRepositoryProvider)
        .watchAllRequests()
        .first;

    // Hitung statistik per admin
    final stats = <_AdminStat>[];
    for (final admin in admins) {
      final handled = requests
          .where((r) => r.assignedAdminId == admin.uid)
          .toList();
      final completed = handled
          .where((r) => r.status == JoleStatus.completed)
          .length;
      final pending = handled
          .where(
            (r) =>
                r.status == JoleStatus.pending ||
                r.status == JoleStatus.confirmed ||
                r.status == JoleStatus.inProgress,
          )
          .length;
      final cancelled = handled
          .where((r) => r.status == JoleStatus.cancelled)
          .length;

      stats.add(
        _AdminStat(
          admin: admin,
          totalHandled: handled.length,
          completed: completed,
          pending: pending,
          cancelled: cancelled,
        ),
      );
    }

    // Sort by most handled
    stats.sort((a, b) => b.totalHandled.compareTo(a.totalHandled));
    return stats;
  }
}

class _AdminStat {
  final UserModel admin;
  final int totalHandled;
  final int completed;
  final int pending;
  final int cancelled;

  _AdminStat({
    required this.admin,
    required this.totalHandled,
    required this.completed,
    required this.pending,
    required this.cancelled,
  });

  double get completionRate => totalHandled == 0 ? 0 : completed / totalHandled;
}

class _AdminStatCard extends StatelessWidget {
  final _AdminStat stat;
  const _AdminStatCard({required this.stat});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Admin info
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  backgroundImage: stat.admin.photoUrl != null
                      ? NetworkImage(stat.admin.photoUrl!)
                      : null,
                  child: stat.admin.photoUrl == null
                      ? Text(
                          stat.admin.name.isNotEmpty
                              ? stat.admin.name[0].toUpperCase()
                              : 'A',
                          style: const TextStyle(color: Colors.white),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stat.admin.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        stat.admin.email,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${stat.totalHandled} request',
                    style: const TextStyle(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Progress completion rate
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tingkat Penyelesaian',
                  style: TextStyle(fontSize: 12),
                ),
                Text(
                  '${(stat.completionRate * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: stat.completionRate >= 0.8
                        ? Colors.green
                        : stat.completionRate >= 0.5
                        ? Colors.orange
                        : Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: stat.completionRate,
              backgroundColor: Colors.grey.shade200,
              color: stat.completionRate >= 0.8
                  ? Colors.green
                  : stat.completionRate >= 0.5
                  ? Colors.orange
                  : Colors.red,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 12),

            // Detail stats
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Selesai',
                    value: '${stat.completed}',
                    color: Colors.green,
                    icon: Icons.check_circle_outline,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Pending',
                    value: '${stat.pending}',
                    color: Colors.orange,
                    icon: Icons.pending_outlined,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Batal',
                    value: '${stat.cancelled}',
                    color: Colors.red,
                    icon: Icons.cancel_outlined,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 16,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
