import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/notification_model.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository();
});

class NotificationRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'notifications';

  // Stream notif untuk user tertentu
  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(AppNotification.fromFirestore).toList());
  }

  // Hitung unread
  Stream<int> watchUnreadCount(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  // Kirim notifikasi
  Future<void> sendNotification({
    required String userId,
    required String title,
    required String message,
    required NotificationType type,
    String? referenceId,
  }) async {
    await _firestore.collection(_collection).add({
      'userId': userId,
      'title': title,
      'message': message,
      'isRead': false,
      'type': type.key,
      if (referenceId != null) 'referenceId': referenceId,
      'createdAt': DateTime.now(),
    });
  }

  // Kirim notif ke semua admin
  Future<void> sendToAllAdmins({
    required String title,
    required String message,
    required NotificationType type,
    String? referenceId,
  }) async {
    final admins = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'admin')
        .get();

    final batch = _firestore.batch();
    for (final admin in admins.docs) {
      final ref = _firestore.collection(_collection).doc();
      batch.set(ref, {
        'userId': admin.id,
        'title': title,
        'message': message,
        'isRead': false,
        'type': type.key,
        if (referenceId != null) 'referenceId': referenceId,
        'createdAt': DateTime.now(),
      });
    }
    await batch.commit();
  }

  // Mark as read
  Future<void> markAsRead(String notifId) async {
    await _firestore.collection(_collection).doc(notifId).update({
      'isRead': true,
    });
  }

  // Mark all as read
  Future<void> markAllAsRead(String userId) async {
    final snap = await _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // Hapus notifikasi
  Future<void> deleteNotification(String notifId) async {
    await _firestore.collection(_collection).doc(notifId).delete();
  }
}
