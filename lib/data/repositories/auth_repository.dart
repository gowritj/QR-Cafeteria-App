import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthRepository {
  AuthRepository(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<User> ensureAnonymousCustomer() async {
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) return current;
    if (current != null) await _auth.signOut();
    return (await _auth.signInAnonymously()).user!;
  }

  Future<String> signInStaffOrAdmin({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = credential.user?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'missing-user',
        message: 'Unable to identify signed-in user.',
      );
    }

    final snapshot = await _firestore.collection('users').doc(uid).get();
    final role = snapshot.data()?['role']?.toString().trim().toLowerCase();
    if (role == 'staff') return 'staff';
    if (role == 'admin') return 'admin';

    await _auth.signOut();
    throw FirebaseAuthException(
      code: 'invalid-role',
      message: 'Only staff and admin accounts can sign in here.',
    );
  }

  Future<String?> currentStaffOrAdminRole() async {
    final user = await _auth.authStateChanges().first;
    if (user == null || user.isAnonymous) return null;

    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    final role = snapshot.data()?['role']?.toString().trim().toLowerCase();
    return role == 'staff' || role == 'admin' ? role : null;
  }

  Future<void> signOut() => _auth.signOut();
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(FirebaseAuth.instance, FirebaseFirestore.instance);
});

final authUserProvider = Provider<User?>((ref) {
  return FirebaseAuth.instance.currentUser;
});

final currentStaffOrAdminRoleProvider = FutureProvider<String?>((ref) {
  return ref.watch(authRepositoryProvider).currentStaffOrAdminRole();
});
