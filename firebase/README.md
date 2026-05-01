# Smart Canteen Backend Integration Guide

This backend is built entirely within the Firebase ecosystem using **Firestore** for data and **Cloud Functions** for secure business logic.

## 1. Firebase Setup
1. Add Firebase to your Flutter app (`firebase_core`, `firebase_auth`, `cloud_firestore`, `cloud_functions`).
2. Run `firebase login` and `firebase init` in your terminal to deploy `firestore.rules` and the `functions/` directory.

## 2. Flutter Integration Points & API Calls

### Authentication (login_screen.dart & profile_screen.dart)
```dart
// Login
await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);

// Signup (The User document is automatically created by the Auth Trigger in Cloud Functions)
await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);

// Logout
await FirebaseAuth.instance.signOut();
```

### Fetching Menu (home_screen.dart)
```dart
// Fetch all Breakfast items
final query = FirebaseFirestore.instance
    .collection('menu')
    .where('category', isEqualTo: 'Breakfast')
    .where('available', isEqualTo: true)
    .get();
```

### Ordering via Cloud Function (cart_screen.dart)
Use the callable function instead of writing directly to Firestore. This prevents cheating/tampering and automatically handles assigning the `+10` points.

```dart
final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('createOrder');

try {
  final result = await callable.call({
    'items': _cart.map((c) => {
      'itemId': c.foodItem.id,
      'name': c.foodItem.name,
      'price': c.foodItem.price,
      'qty': c.quantity
    }).toList(),
    'totalAmount': _totalAmount,
    'timeSlot': _selectedTimeSlot,
  });
  
  final shortOrderId = result.data['orderId'];
  // Navigate to ReceiptScreen with orderId
} on FirebaseFunctionsException catch (error) {
  print(error.code);
  print(error.message);
}
```

### Redeeming Reward via Cloud Function (redeem_screen.dart)
Callable function validates points before safely decrementing them.
```dart
final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('redeemReward');

try {
  final result = await callable.call({
    'rewardId': 'reward_coke_id',
  });
  print(result.data['message']); // Output: "Free Coke redeemed successfully!"
} catch(e) {
  // Insufficient points / error
}
```

### Realtime User Profile (rewards_screen.dart & profile_screen.dart)
Use real-time stream to automatically update user points when they buy food or redeem!
```dart
final userStream = FirebaseFirestore.instance
    .collection('users')
    .doc(FirebaseAuth.instance.currentUser!.uid)
    .snapshots();

// inside StreamBuilder:
// final points = snapshot.data!['points'];
```

This ensures your frontend has zero complex logic, remaining "fast, minimal, and clean"!
