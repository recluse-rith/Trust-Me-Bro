import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user_profile.dart';

class AuthService {
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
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
    await FirebaseAuth.instance.sendPasswordResetEmail(
      email: email.trim().toLowerCase(),
    );
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
  }
}