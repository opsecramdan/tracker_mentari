import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../domain/user_model.dart';
import '../../../core/constants/app_constants.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserModel?> signInWithGoogle() async {
    try {
      UserCredential userCredential;

      if (kIsWeb) {
        // Web login
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();

        googleProvider.addScope('email');
        googleProvider.addScope('profile');

        userCredential = await _auth.signInWithPopup(googleProvider);
      } else {
        // Android login
        throw UnimplementedError('Android belum disetup');
      }

      final User? user = userCredential.user;

      if (user == null) return null;

      final userModel = UserModel(
        uid: user.uid,
        name: user.displayName ?? '',
        email: user.email ?? '',
        photoUrl: user.photoURL,
        createdAt: DateTime.now(),
      );

      // Simpan user baru ke Firestore
      final docRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid);

      final doc = await docRef.get();

      if (!doc.exists) {
        await docRef.set(userModel.toFirestore());
      }

      return userModel;
    } catch (e) {
      throw Exception('Gagal login: $e');
    }
  }

  Future<void> updateProfile({String? name, String? photoUrl}) async {
    final user = _auth.currentUser;

    if (user == null) return;

    // Update Firebase Auth
    if (name != null) {
      await user.updateDisplayName(name);
    }

    if (photoUrl != null) {
      await user.updatePhotoURL(photoUrl);
    }

    // Update Firestore
    final data = <String, dynamic>{};

    if (name != null) {
      data['name'] = name;
    }

    if (photoUrl != null) {
      data['photoUrl'] = photoUrl;
    }

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .update(data);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  User? get currentUser => _auth.currentUser;
}
