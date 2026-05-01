import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/order_model.dart';
import '../models/cart_item.dart';
import 'config_service.dart';

class OrderService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _configService = ConfigService();

  String? get uid => _auth.currentUser?.uid;

  Stream<List<OrderModel>> streamUserOrders() {
    if (uid == null) return Stream.value([]);
    return _db
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
  }

  Future<bool> hasActiveOrder() async {
    if (uid == null) return false;
    final activeDoc = await _db
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .where('status', whereIn: ['placed', 'paid', 'preparing'])
        .limit(1)
        .get();
    return activeDoc.docs.isNotEmpty;
  }

  // REPLACED Cloud Function with local Firestore Transaction
  Future<String> createOrder({
    required List<CartItem> cartItems,
    required double totalAmount,
    required DateTime pickupSlotTime,
    required String slotId,
    String paymentMethod = 'razorpay',
  }) async {
    if (uid == null) throw Exception("User not authenticated");

    return await _db.runTransaction((transaction) async {
      /* 
      // 1. Check for active orders
      final activeOrders = await _db
          .collection('orders')
          .where('userId', isEqualTo: uid)
          .where('status', whereIn: ['placed', 'paid', 'preparing'])
          .limit(1)
          .get();

      if (activeOrders.docs.isNotEmpty) {
        throw Exception("Complete existing order first");
      }
      */

      // 2. Validate Slot Capacity & Lead Time
      final slotRef = _db.collection('pickup_slots').doc(slotId);
      final slotSnapshot = await transaction.get(slotRef);
      if (!slotSnapshot.exists) throw Exception("Slot not found");

      final slotData = slotSnapshot.data()!;
      if ((slotData['currentOrders'] + slotData['reservedOrders']) >= slotData['maxOrders']) {
        throw Exception("Slot is full");
      }

      final now = DateTime.now();
      final config = _configService.config;
      
      // 0. Check Canteen Hours
      if (now.hour >= config.slotEndHour) {
        throw Exception("Canteen is closed for today. Opening hours: ${config.slotStartHour}:00 - ${config.slotEndHour}:00");
      }

      final minLeadTime = config.minLeadTimeMinutes;
      if (pickupSlotTime.difference(now).inMinutes < minLeadTime) {
        throw Exception("Please select a later pickup slot");
      }

      // 3. Create Order
      final userRef = _db.collection('users').doc(uid);
      final userSnapshot = await transaction.get(userRef);
      final userName = userSnapshot.data()?['name'] ?? 'Student';

      final orderRef = _db.collection('orders').doc();
      final cancelWindow = _configService.config.cancelWindowMinutes;
      final cancelAllowedTill = now.add(Duration(minutes: cancelWindow));

      final orderData = {
        'orderId': orderRef.id,
        'userId': uid,
        'userName': userName,
        'items': cartItems.map((item) => {
          'name': item.foodItem.name,
          'price': item.foodItem.price,
          'quantity': item.quantity,
          'isReward': item.isReward,
        }).toList(),
        'totalAmount': totalAmount,
        'createdAt': FieldValue.serverTimestamp(),
        'cancelAllowedTill': Timestamp.fromDate(cancelAllowedTill),
        'pickupSlotTime': Timestamp.fromDate(pickupSlotTime),
        'slotId': slotId,
        'status': paymentMethod == 'wallet' ? 'paid' : 'placed',
        'paymentStatus': paymentMethod == 'wallet' ? 'paid' : 'pending',
        'paymentMethod': paymentMethod,
      };

      if (paymentMethod == 'wallet') {
        final currentBalance = (userSnapshot.data()?['walletBalance'] ?? 0.0).toDouble();

        if (currentBalance < totalAmount) {
          throw Exception("Insufficient wallet balance");
        }

        transaction.update(userRef, {
          'walletBalance': FieldValue.increment(-totalAmount),
        });

        transaction.update(slotRef, {
          'currentOrders': FieldValue.increment(1),
          'reservedOrders': FieldValue.increment(0) // No need to increment reserved if paying instantly
        });
      } else {
        transaction.update(slotRef, {
          'reservedOrders': FieldValue.increment(1)
        });
      }

      transaction.set(orderRef, orderData);

      return orderRef.id;
    });
  }

  Future<void> cancelOrder(OrderModel order) async {
    final now = DateTime.now();
    if (now.isAfter(order.cancelAllowedTill)) {
      throw Exception("Cancellation window expired");
    }

    return await _db.runTransaction((transaction) async {
      final orderRef = _db.collection('orders').doc(order.orderId);
      final slotRef = _db.collection('pickup_slots').doc(order.slotId);
      
      // Get slot snapshot to check existence
      final slotSnapshot = await transaction.get(slotRef);

      transaction.update(orderRef, {
        'status': 'cancelled',
        'paymentStatus': order.paymentStatus == 'paid' ? 'refunded' : 'failed',
      });

      // Release slot capacity only if slot exists
      if (slotSnapshot.exists) {
        if (order.status == 'paid') {
          transaction.update(slotRef, {'currentOrders': FieldValue.increment(-1)});
        } else {
          transaction.update(slotRef, {'reservedOrders': FieldValue.increment(-1)});
        }
      }
    });
  }

  Future<void> refundToWallet(OrderModel order) async {
    if (uid == null) throw Exception("User not authenticated");
    
    return await _db.runTransaction((transaction) async {
      final userRef = _db.collection('users').doc(order.userId);
      final orderRef = _db.collection('orders').doc(order.orderId);
      final slotRef = _db.collection('pickup_slots').doc(order.slotId);

      // Check slot existence
      final slotSnapshot = await transaction.get(slotRef);
      // Check user existence
      final userSnapshot = await transaction.get(userRef);

      // Auto-recreate user profile if missing during refund
      if (userSnapshot.exists) {
        transaction.update(userRef, {
          'walletBalance': FieldValue.increment(order.totalAmount),
        });
      } else {
        transaction.set(userRef, {
          'walletBalance': order.totalAmount,
          'name': order.userName ?? 'Student',
          'email': _auth.currentUser?.email ?? '',
          'role': 'student',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      transaction.update(orderRef, {
        'status': 'cancelled',
        'paymentStatus': 'refunded',
        'refundStatus': 'completed',
        'refundMethod': 'wallet'
      });

      if (slotSnapshot.exists) {
        transaction.update(slotRef, {'currentOrders': FieldValue.increment(-1)});
      }
    });
  }

  // Simulated Cleanup (Client-side workaround for Cloud Scheduler)
  Future<void> cleanupExpiredOrders() async {
    try {
      final now = Timestamp.now();
      final expiredOrders = await _db
          .collection('orders')
          .where('status', isEqualTo: 'placed')
          .where('cancelAllowedTill', isLessThan: now)
          .get();

      if (expiredOrders.docs.isEmpty) return;

      for (var doc in expiredOrders.docs) {
        final orderData = doc.data();
        final slotId = orderData['slotId'];
        
        await _db.runTransaction((transaction) async {
          final orderRef = doc.reference;
          final slotRef = _db.collection('pickup_slots').doc(slotId);
          
          final slotSnapshot = await transaction.get(slotRef);

          transaction.update(orderRef, {'status': 'expired'});
          
          if (slotSnapshot.exists) {
            transaction.update(slotRef, {
              'reservedOrders': FieldValue.increment(-1)
            });
          }
        });
      }
      print("CLEANUP: Processed ${expiredOrders.docs.length} expired orders.");
    } catch (e) {
      print("Cleanup Error: $e");
    }
  }
}
