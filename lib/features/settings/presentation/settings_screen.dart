import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../notification/presentation/reminder_controller.dart';
import '../../notification/services/notification_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminder = ref.watch(reminderControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Notifikasi section
          Text(
            'Notifikasi & Reminder',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                // Toggle reminder
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('Aktifkan Reminder'),
                  subtitle: const Text('Tampilkan pengingat aktivitas Mentari'),
                  value: reminder.enabled,
                  onChanged: (_) => ref
                      .read(reminderControllerProvider.notifier)
                      .toggleEnabled(),
                ),

                if (reminder.enabled) ...[
                  const Divider(height: 1),

                  // Jam reminder
                  ListTile(
                    leading: const Icon(Icons.access_time_outlined),
                    title: const Text('Jam Reminder'),
                    subtitle: Text(
                      '${reminder.hour.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _pickTime(context, ref, reminder.hour),
                  ),

                  const Divider(height: 1),

                  // Test reminder
                  ListTile(
                    leading: const Icon(
                      Icons.notifications_active_outlined,
                      color: Colors.blue,
                    ),
                    title: const Text('Test Reminder'),
                    subtitle: const Text('Notifikasi dengan suara'),
                    onTap: () async {
                      await NotificationService().showReminderNotification(
                        id: 99,
                        title: '📚 Reminder Mentari',
                        body:
                            'Jangan lupa cek dan selesaikan aktivitas Mentari hari ini!',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ Notifikasi dikirim!'),
                            backgroundColor: Colors.blue,
                          ),
                        );
                      }
                    },
                  ),

                  const Divider(height: 1),

                  // Test alarm
                  ListTile(
                    leading: const Icon(Icons.alarm, color: Colors.red),
                    title: const Text('Test Alarm'),
                    subtitle: const Text('Alarm dengan suara & vibrate keras'),
                    onTap: () async {
                      await NotificationService().showReminderNotification(
                        id: 98,
                        title: '🚨 Alarm Mentari UNPAM',
                        body:
                            'Ada pertemuan yang belum selesai! Segera buka Mentari sekarang.',
                        isAlarm: true,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('🚨 Alarm dikirim!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // About section
          Text(
            'Tentang Aplikasi',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Versi'),
                  trailing: Text('1.0.0', style: TextStyle(color: Colors.grey)),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.school_outlined),
                  title: Text('Universitas'),
                  trailing: Text('UNPAM', style: TextStyle(color: Colors.grey)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.sync_outlined),
                  title: const Text('Mentari Sync'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Coming Soon',
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pickTime(BuildContext context, WidgetRef ref, int currentHour) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Jam Reminder',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [6, 7, 8, 9, 10, 12, 18, 19, 20, 21].map((hour) {
                final selected = hour == currentHour;
                return ChoiceChip(
                  label: Text('${hour.toString().padLeft(2, '0')}:00'),
                  selected: selected,
                  onSelected: (_) {
                    ref.read(reminderControllerProvider.notifier).setHour(hour);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
