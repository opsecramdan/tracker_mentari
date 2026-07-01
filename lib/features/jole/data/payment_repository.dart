import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/payment_model.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository();
});

class PaymentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'jole_payments';

  // Buat payment baru
  Future<String> createPayment({
    required String requestId,
    required String userId,
    required int amount,
  }) async {
    final doc = await _firestore.collection(_collection).add({
      'requestId': requestId,
      'userId': userId,
      'amount': amount,
      'status': PaymentStatus.unpaid.key,
      'createdAt': DateTime.now(),
    });
    return doc.id;
  }

  // Stream payment by requestId
  Stream<PaymentModel?> watchPayment(String requestId) {
    return _firestore
        .collection(_collection)
        .where('requestId', isEqualTo: requestId)
        .limit(1)
        .snapshots()
        .map((snap) {
          if (snap.docs.isEmpty) return null;
          return PaymentModel.fromFirestore(snap.docs.first);
        });
  }

  // Update status payment
  Future<void> updateStatus(String paymentId, PaymentStatus status) async {
    final data = <String, dynamic>{'status': status.key};
    if (status == PaymentStatus.paid) {
      data['paidAt'] = DateTime.now();
    }
    await _firestore.collection(_collection).doc(paymentId).update(data);
  }

  // Stream semua payment (admin)
  Stream<List<PaymentModel>> watchAllPayments() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PaymentModel.fromFirestore).toList());
  }
}
