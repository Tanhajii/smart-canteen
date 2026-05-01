import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  
  User? get currentUser => _auth.currentUser;

  Future<User?> signInWithEmail(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
        email: email, password: password);
    return result.user;
  }

  Future<User?> signUpWithEmail(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    
    // Create user profile doc
    if (result.user != null) {
      await _db.collection('users').doc(result.user!.uid).set({
        'name': email.split('@')[0],
        'email': email,
        'role': 'student',
        'rewardPoints': 0,
        'walletBalance': 0.0,
        'profileImageUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return result.user;
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final user = _auth.currentUser;
    if (user != null && user.email != null) {
      final cred = EmailAuthProvider.credential(
          email: user.email!, password: currentPassword);
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } else {
      throw Exception('No user is currently logged in');
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}

