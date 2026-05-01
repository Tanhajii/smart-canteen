import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WalletService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get uid => _auth.currentUser?.uid;

  Future<void> addMoney(double amount) async {
    final currentUid = uid;
    if (currentUid == null) throw Exception("User not logged in");

    // Use set with merge: true to automatically create user doc if missing
    await _db.collection('users').doc(currentUid).set({
      'walletBalance': FieldValue.increment(amount),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deductMoney(double amount) async {
    final currentUid = uid;
    if (currentUid == null) throw Exception("User not logged in");

    final userDoc = await _db.collection('users').doc(currentUid).get();
    
    // Safety check: if doc missing, balance is effectively 0
    final currentBalance = userDoc.exists 
        ? (userDoc.data()?['walletBalance'] ?? 0.0).toDouble()
        : 0.0;

    if (currentBalance < amount) {
      throw Exception("Insufficient wallet balance");
    }

    if (userDoc.exists) {
      await userDoc.reference.update({
        'walletBalance': FieldValue.increment(-amount),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      // Re-create doc with negative increment if it survived the balance check (unlikely for deductions)
      await userDoc.reference.set({
        'walletBalance': FieldValue.increment(-amount),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Stream<double> streamBalance() {
    final currentUid = uid;
    if (currentUid == null) return Stream.value(0.0);

    return _db.collection('users').doc(currentUid).snapshots().map((doc) {
      return (doc.data()?['walletBalance'] ?? 0.0).toDouble();
    });
  }
}
