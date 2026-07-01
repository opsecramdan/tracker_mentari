import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentStatus { unpaid, pending, paid, failed }

extension PaymentStatusExtension on PaymentStatus {
  String get label {
    switch (this) {
      case PaymentStatus.unpaid:
        return 'Belum Bayar';
      case PaymentStatus.pending:
        return 'Menunggu Konfirmasi';
      case PaymentStatus.paid:
        return 'Sudah Dibayar';
      case PaymentStatus.failed:
        return 'Gagal';
    }
  }

  String get key {
    switch (this) {
      case PaymentStatus.unpaid:
        return 'unpaid';
      case PaymentStatus.pending:
        return 'pending';
      case PaymentStatus.paid:
        return 'paid';
      case PaymentStatus.failed:
        return 'failed';
    }
  }
}

class PaymentModel {
  final String id;
  final String requestId;
  final String userId;
  final int amount;
  final PaymentStatus status;
  final String? paymentProofUrl;
  final DateTime createdAt;
  final DateTime? paidAt;

  const PaymentModel({
    required this.id,
    required this.requestId,
    required this.userId,
    required this.amount,
    required this.status,
    this.paymentProofUrl,
    required this.createdAt,
    this.paidAt,
  });

  factory PaymentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentModel(
      id: doc.id,
      requestId: data['requestId'] ?? '',
      userId: data['userId'] ?? '',
      amount: data['amount'] ?? 0,
      status: PaymentStatus.values.firstWhere(
        (e) => e.key == (data['status'] ?? 'unpaid'),
        orElse: () => PaymentStatus.unpaid,
      ),
      paymentProofUrl: data['paymentProofUrl'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      paidAt: data['paidAt'] != null
          ? (data['paidAt'] as Timestamp).toDate()
          : null,
    );
  }

  String get formattedAmount =>
      'Rp ${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
}
