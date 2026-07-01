import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/jole_price_model.dart';

final jolePriceRepositoryProvider = Provider<JolePriceRepository>((ref) {
  return JolePriceRepository();
});

class JolePriceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'jole_prices';

  // Stream semua harga
  Stream<List<JolePriceModel>> watchAllPrices() {
    return _firestore
        .collection(_collection)
        .orderBy('courseName')
        .snapshots()
        .map((snap) => snap.docs.map(JolePriceModel.fromFirestore).toList());
  }

  // Ambil harga berdasarkan courseId
  Future<JolePriceModel?> getPriceByCourseId(String courseId) async {
    final snap = await _firestore
        .collection(_collection)
        .where('courseId', isEqualTo: courseId)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return JolePriceModel.fromFirestore(snap.docs.first);
  }

  // Tambah harga baru
  Future<void> addPrice({
    required String courseId,
    required String courseName,
    int pricePerMeeting = 5000,
  }) async {
    await _firestore.collection(_collection).add({
      'courseId': courseId,
      'courseName': courseName,
      'pricePerMeeting': pricePerMeeting,
      'isActive': true,
      'updatedAt': DateTime.now(),
    });
  }

  // Update harga
  Future<void> updatePrice(String id, int newPrice) async {
    await _firestore.collection(_collection).doc(id).update({
      'pricePerMeeting': newPrice,
      'updatedAt': DateTime.now(),
    });
  }

  // Toggle aktif/nonaktif
  Future<void> toggleActive(String id, bool isActive) async {
    await _firestore.collection(_collection).doc(id).update({
      'isActive': isActive,
      'updatedAt': DateTime.now(),
    });
  }

  // Hapus harga
  Future<void> deletePrice(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }

  // Update nama course (sinkron jika course diubah)
  Future<void> updateCourseName(String courseId, String newName) async {
    final snap = await _firestore
        .collection(_collection)
        .where('courseId', isEqualTo: courseId)
        .get();

    for (final doc in snap.docs) {
      await doc.reference.update({'courseName': newName});
    }
  }

  // Set harga global semua matkul
  Future<void> setGlobalPrice(int price) async {
    final snap = await _firestore.collection(_collection).get();
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {
        'pricePerMeeting': price,
        'updatedAt': DateTime.now(),
      });
    }
    await batch.commit();
  }
}
