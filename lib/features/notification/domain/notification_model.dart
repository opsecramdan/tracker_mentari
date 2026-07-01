import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  newMessage,
  joleStatusUpdate,
  courseRequestApproved,
  courseRequestRejected,
  newJoleRequest,
}

extension NotificationTypeExt on NotificationType {
  String get key {
    switch (this) {
      case NotificationType.newMessage:
        return 'newMessage';
      case NotificationType.joleStatusUpdate:
        return 'joleStatusUpdate';
      case NotificationType.courseRequestApproved:
        return 'courseRequestApproved';
      case NotificationType.courseRequestRejected:
        return 'courseRequestRejected';
      case NotificationType.newJoleRequest:
        return 'newJoleRequest';
    }
  }
}

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String message;
  final bool isRead;
  final NotificationType type;
  final String? referenceId;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.isRead,
    required this.type,
    this.referenceId,
    required this.createdAt,
  });

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppNotification(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      isRead: data['isRead'] ?? false,
      type: NotificationType.values.firstWhere(
        (e) => e.key == (data['type'] ?? 'newMessage'),
        orElse: () => NotificationType.newMessage,
      ),
      referenceId: data['referenceId'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'message': message,
      'isRead': isRead,
      'type': type.key,
      if (referenceId != null) 'referenceId': referenceId,
      'createdAt': createdAt,
    };
  }
}
