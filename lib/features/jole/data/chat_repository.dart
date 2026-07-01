import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/chat_model.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository();
});

class ChatRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'jole_chats';

  // Stream pesan untuk satu request
  Stream<List<ChatMessage>> watchMessages(String requestId) {
    return _firestore
        .collection(_collection)
        .where('requestId', isEqualTo: requestId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(ChatMessage.fromFirestore).toList());
  }

  // Kirim pesan
  Future<void> sendMessage(ChatMessage message) async {
    await _firestore.collection(_collection).add(message.toFirestore());
  }

  // Hitung unread messages
  Future<int> countUnread(String requestId, String userId) async {
    final snap = await _firestore
        .collection(_collection)
        .where('requestId', isEqualTo: requestId)
        .where('isRead', isEqualTo: false)
        .where('senderId', isNotEqualTo: userId)
        .get();
    return snap.docs.length;
  }

  // Mark as read
  Future<void> markAsRead(String requestId, String userId) async {
    final snap = await _firestore
        .collection(_collection)
        .where('requestId', isEqualTo: requestId)
        .where('isRead', isEqualTo: false)
        .where('senderId', isNotEqualTo: userId)
        .get();

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<int> countUserImages(String requestId, String senderId) async {
    final snap = await _firestore
        .collection(_collection)
        .where('requestId', isEqualTo: requestId)
        .where('senderId', isEqualTo: senderId)
        .where('imageUrl', isNull: false)
        .get();
    return snap.docs.length;
  }
}
