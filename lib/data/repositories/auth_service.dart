import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../app_config.dart';
import '../../models/user_profile.dart';

class AuthService {
  bool get _firebaseReady =>
      AppConfig.firebaseConfigured && !AppConfig.useDemoData && Firebase.apps.isNotEmpty;

  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    if (!_firebaseReady) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return UserProfile(
        uid: 'demo-user',
        displayName: email.split('@').first,
        email: email.trim().toLowerCase(),
        createdAt: DateTime.now(),
      );
    }

    final UserCredential credential =
        await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final User user = credential.user!;
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    return UserProfile.fromMap(
      snapshot.data() ?? <String, dynamic>{
        'uid': user.uid,
        'displayName': user.displayName ?? user.email?.split('@').first ?? 'User',
        'email': user.email ?? email,
        'createdAt': DateTime.now(),
      },
    );
  }

  Future<UserProfile> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    if (!_firebaseReady) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return UserProfile(
        uid: 'demo-user',
        displayName: displayName.trim(),
        email: email.trim().toLowerCase(),
        createdAt: DateTime.now(),
      );
    }

    final UserCredential credential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final User user = credential.user!;
    await user.updateDisplayName(displayName.trim());
    final UserProfile profile = UserProfile(
      uid: user.uid,
      displayName: displayName.trim(),
      email: email.trim().toLowerCase(),
      createdAt: DateTime.now(),
    );
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(profile.toMap());
    return profile;
  }

  Future<void> sendPasswordReset(String email) async {
    if (!_firebaseReady) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      return;
    }
    await FirebaseAuth.instance.sendPasswordResetEmail(
      email: email.trim().toLowerCase(),
    );
  }

  Future<void> signOut() async {
    if (!_firebaseReady) return;
    await FirebaseAuth.instance.signOut();
  }
}