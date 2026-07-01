import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../domain/user_model.dart';
import 'auth_controller.dart';
import '../data/auth_service.dart';

// Provider untuk ambil data user lengkap dari Firestore (termasuk role)
final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final authUser = ref.watch(authServiceProvider).currentUser;
  if (authUser == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection(AppConstants.usersCollection)
      .doc(authUser.uid)
      .snapshots()
      .map((doc) {
        if (!doc.exists) return null;
        final data = doc.data()!;
        data['uid'] = doc.id;
        return UserModel.fromFirestore(data);
      });
});
