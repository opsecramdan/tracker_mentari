import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/notification_repository.dart';
import '../domain/notification_model.dart';

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authServiceProvider).currentUser;
    if (user == null) return const SizedBox();

    final notifsStream = ref
        .watch(notificationRepositoryProvider)
        .watchNotifications(user.uid);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          TextButton(
            onPressed: () => ref
                .read(notificationRepositoryProvider)
                .markAllAsRead(user.uid),
            child: const Text('Tandai semua dibaca'),
          ),
        ],
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: notifsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifs = snapshot.data ?? [];

          if (notifs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada notifikasi',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: notifs.length,
            itemBuilder: (context, index) {
              final notif = notifs[index];
              return _NotifTile(notif: notif);
            },
          );
        },
      ),
    );
  }
}

class _NotifTile extends ConsumerWidget {
  final AppNotification notif;
  const _NotifTile({required this.notif});

  IconData get _icon {
    switch (notif.type) {
      case NotificationType.newMessage:
        return Icons.chat_bubble_outline;
      case NotificationType.joleStatusUpdate:
        return Icons.assignment_turned_in_outlined;
      case NotificationType.courseRequestApproved:
        return Icons.check_circle_outline;
      case NotificationType.courseRequestRejected:
        return Icons.cancel_outlined;
      case NotificationType.newJoleRequest:
        return Icons.notification_important_outlined;
    }
  }

  Color get _color {
    switch (notif.type) {
      case NotificationType.newMessage:
        return Colors.blue;
      case NotificationType.joleStatusUpdate:
        return Colors.purple;
      case NotificationType.courseRequestApproved:
        return Colors.green;
      case NotificationType.courseRequestRejected:
        return Colors.red;
      case NotificationType.newJoleRequest:
        return Colors.orange;
    }
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: Key(notif.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) =>
          ref.read(notificationRepositoryProvider).deleteNotification(notif.id),
      child: ListTile(
        tileColor: notif.isRead ? null : _color.withOpacity(0.05),
        leading: CircleAvatar(
          backgroundColor: _color.withOpacity(0.15),
          child: Icon(_icon, color: _color, size: 20),
        ),
        title: Text(
          notif.title,
          style: TextStyle(
            fontWeight: notif.isRead ? FontWeight.normal : FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(notif.message, maxLines: 2, overflow: TextOverflow.ellipsis),
            Text(
              _formatTime(notif.createdAt),
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        trailing: !notif.isRead
            ? Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _color,
                  shape: BoxShape.circle,
                ),
              )
            : null,
        onTap: () {
          ref.read(notificationRepositoryProvider).markAsRead(notif.id);
        },
      ),
    );
  }
}
