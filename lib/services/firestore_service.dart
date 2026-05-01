import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/food_item.dart';

class FirestoreService {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  String? get uid => _auth.currentUser?.uid;

  // Stream user profile points
  Stream<DocumentSnapshot> streamUserProfile() {
    final currentUid = uid;
    if (currentUid == null) return const Stream.empty();
    return db.collection('users').doc(currentUid).snapshots();
  }

  // Stream current menu by category
  Stream<List<FoodItem>> streamMenu(String category) {
    return db
        .collection('menu')
        .where('category', isEqualTo: category.toLowerCase())
        .where('available', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final List<FoodItem> items = snapshot.docs.map((doc) {
        final data = doc.data();
        return FoodItem(
          id: doc.id,
          name: data['name'] ?? '',
          price: (data['price'] ?? 0).toDouble(),
          category: data['category'] ?? '',
          available: data['available'] ?? true,
          imageUrl: data['imageUrl'] ?? '',
          preparationTime: data['preparationTime'] ?? 10,
        );
      }).toList();

      // Issue 2: Filter duplicates where same name AND same category
      final Map<String, FoodItem> uniqueMap = {};
      for (var item in items) {
        final key = '${item.name.toLowerCase().trim()}_${item.category.toLowerCase().trim()}';
        if (!uniqueMap.containsKey(key)) {
          uniqueMap[key] = item;
        }
      }
      return uniqueMap.values.toList();
    });
  }

  // Stream user's past orders
  Stream<QuerySnapshot> streamUserOrders() {
    final currentUid = uid;
    if (currentUid == null) {
      print("DEBUG: No UID found for orders stream");
      return const Stream.empty();
    }
    
    print("DEBUG: Streaming orders for UID: $currentUid using orderTime");
    
    return db
        .collection('orders')
        .where('userId', isEqualTo: currentUid)
        .orderBy('orderTime', descending: true)
        .snapshots();
  }

  // Phase 1: Migration for missing orderTime or createdAt
  Future<void> migrateOrders() async {
    final orders = await db.collection('orders').get();
    final batch = db.batch();
    int fixedCount = 0;

    for (var doc in orders.docs) {
      final data = doc.data();
      bool needsUpdate = false;
      Map<String, dynamic> updates = {};

      // If orderTime is missing, try to get from createdAt or use now
      if (data['orderTime'] == null) {
        updates['orderTime'] = data['createdAt'] ?? Timestamp.now();
        needsUpdate = true;
      }
      
      // Also ensure createdAt exists for legacy compatibility if needed
      if (data['createdAt'] == null) {
        updates['createdAt'] = updates['orderTime'] ?? Timestamp.now();
        needsUpdate = true;
      }

      if (needsUpdate) {
        batch.update(doc.reference, updates);
        fixedCount++;
      }
    }
    
    if (fixedCount > 0) {
      await batch.commit();
      print("DEBUG: Migrated $fixedCount orders with missing timestamp fields");
    }
  }

  Future<void> populateSampleMenu() async {
    final batch = db.batch();
    final menuCollection = db.collection('menu');
    
    final sampleItems = [
      // Breakfast
      {'name': 'Idli', 'price': 30, 'category': 'breakfast', 'available': true, 'imageUrl': '', 'preparationTime': 10},
      {'name': 'Dosa', 'price': 50, 'category': 'breakfast', 'available': true, 'imageUrl': '', 'preparationTime': 15},
      {'name': 'Poha', 'price': 25, 'category': 'breakfast', 'available': true, 'imageUrl': '', 'preparationTime': 5},
      {'name': 'Upma', 'price': 30, 'category': 'breakfast', 'available': true, 'imageUrl': '', 'preparationTime': 10},
      // Lunch
      {'name': 'Veg Thali', 'price': 90, 'category': 'lunch', 'available': true, 'imageUrl': '', 'preparationTime': 15},
      {'name': 'Paneer Curry', 'price': 80, 'category': 'lunch', 'available': true, 'imageUrl': '', 'preparationTime': 15},
      {'name': 'Dal Rice', 'price': 60, 'category': 'lunch', 'available': true, 'imageUrl': '', 'preparationTime': 10},
      {'name': 'Chapati Bhaji', 'price': 50, 'category': 'lunch', 'available': true, 'imageUrl': '', 'preparationTime': 10},
      // Snacks
      {'name': 'Samosa', 'price': 15, 'category': 'snacks', 'available': true, 'imageUrl': '', 'preparationTime': 5},
      {'name': 'Vada Pav', 'price': 20, 'category': 'snacks', 'available': true, 'imageUrl': '', 'preparationTime': 5},
      {'name': 'Sandwich', 'price': 40, 'category': 'snacks', 'available': true, 'imageUrl': '', 'preparationTime': 10},
      {'name': 'French Fries', 'price': 60, 'category': 'snacks', 'available': true, 'imageUrl': '', 'preparationTime': 10},
      // Drinks
      {'name': 'Tea', 'price': 10, 'category': 'drinks', 'available': true, 'imageUrl': '', 'preparationTime': 5},
      {'name': 'Coffee', 'price': 15, 'category': 'drinks', 'available': true, 'imageUrl': '', 'preparationTime': 5},
      {'name': 'Buttermilk', 'price': 20, 'category': 'drinks', 'available': true, 'imageUrl': '', 'preparationTime': 5},
      {'name': 'Lemon Juice', 'price': 25, 'category': 'drinks', 'available': true, 'imageUrl': '', 'preparationTime': 5},
    ];

    // Clean existing menu first to avoid duplicates
    final existingMenu = await menuCollection.get();
    for (var doc in existingMenu.docs) {
      batch.delete(doc.reference);
    }
    
    for (var item in sampleItems) {
      batch.set(menuCollection.doc(), item);
    }
    
    await batch.commit();
  }

  Future<void> populateSampleOrders() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    final batch = db.batch();
    final ordersCollection = db.collection('orders');

    final order1 = {
      'userId': user.uid,
      'userEmail': user.email,
      'items': [
        {'name': 'Idli', 'price': 30, 'quantity': 2, 'itemId': 'sample_idli'},
        {'name': 'Tea', 'price': 10, 'quantity': 1, 'itemId': 'sample_tea'},
      ],
      'totalPrice': 70,
      'status': 'pending',
      'orderTime': FieldValue.serverTimestamp(),
    };

    final order2 = {
      'userId': user.uid,
      'userEmail': user.email,
      'items': [
        {'name': 'Dosa', 'price': 50, 'quantity': 1, 'itemId': 'sample_dosa'},
        {'name': 'Coffee', 'price': 15, 'quantity': 1, 'itemId': 'sample_coffee'},
      ],
      'totalPrice': 65,
      'status': 'ready',
      'orderTime': FieldValue.serverTimestamp(),
    };

    batch.set(ordersCollection.doc(), order1);
    batch.set(ordersCollection.doc(), order2);

    await batch.commit();
  }
}

