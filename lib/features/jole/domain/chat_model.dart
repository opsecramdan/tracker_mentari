import 'package:cloud_firestore/cloud_firestore.dart';

enum ChatSender { user, admin }

class ChatMessage {
  final String id;
  final String requestId;
  final String senderId;
  final String senderName;
  final ChatSender senderType;
  final String message;
  final String? imageUrl; // ← tambah ini
  final DateTime createdAt;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.requestId,
    required this.senderId,
    required this.senderName,
    required this.senderType,
    required this.message,
    this.imageUrl, // ← tambah ini
    required this.createdAt,
    this.isRead = false,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      requestId: data['requestId'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      senderType: data['senderType'] == 'admin'
          ? ChatSender.admin
          : ChatSender.user,
      message: data['message'] ?? '',
      imageUrl: data['imageUrl'], // ← tambah ini
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      isRead: data['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'requestId': requestId,
      'senderId': senderId,
      'senderName': senderName,
      'senderType': senderType == ChatSender.admin ? 'admin' : 'user',
      'message': message,
      if (imageUrl != null) 'imageUrl': imageUrl, // ← tambah ini
      'createdAt': createdAt,
      'isRead': isRead,
    };
  }
}
