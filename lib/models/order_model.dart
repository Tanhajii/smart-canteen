import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String orderId;
  final String userId;
  final String? userName;
  final List<OrderItem> items;
  final double totalAmount;
  final DateTime createdAt;
  final DateTime cancelAllowedTill;
  final DateTime pickupSlotTime;
  final String slotId;
  final String status; // placed, paid, preparing, ready, completed, cancelled, rejected, expired
  final String paymentStatus; // pending, paid, failed, refunded
  final String? paymentId;
  final String? refundStatus; // requested, completed, failed
  final String paymentMethod; // razorpay, wallet

  OrderModel({
    required this.orderId,
    required this.userId,
    this.userName,
    required this.items,
    required this.totalAmount,
    required this.createdAt,
    required this.cancelAllowedTill,
    required this.pickupSlotTime,
    required this.slotId,
    required this.status,
    required this.paymentStatus,
    this.paymentId,
    this.refundStatus,
    this.paymentMethod = 'razorpay',
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      orderId: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'],
      items: ((data['items'] as List?) ?? [])
          .map((item) => OrderItem.fromMap(item))
          .toList(),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
      cancelAllowedTill: data['cancelAllowedTill'] != null ? (data['cancelAllowedTill'] as Timestamp).toDate() : DateTime.now(),
      pickupSlotTime: data['pickupSlotTime'] != null ? (data['pickupSlotTime'] as Timestamp).toDate() : DateTime.now(),
      slotId: data['slotId'] ?? '',
      status: data['status'] ?? 'placed',
      paymentStatus: data['paymentStatus'] ?? 'pending',
      paymentId: data['paymentId'],
      refundStatus: data['refundStatus'],
      paymentMethod: data['paymentMethod'] ?? 'razorpay',
    );
  }

  bool get canCancel {
    final s = status.toLowerCase();
    return DateTime.now().isBefore(cancelAllowedTill) && (s == 'placed' || s == 'paid');
  }
}

class OrderItem {
  final String name;
  final double price;
  final int quantity;
  final bool isReward;

  OrderItem({
    required this.name,
    required this.price,
    required this.quantity,
    this.isReward = false,
  });

  factory OrderItem.fromMap(Map<String, dynamic> data) {
    return OrderItem(
      name: data['name'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      quantity: data['quantity'] ?? 1,
      isReward: data['isReward'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'quantity': quantity,
      'isReward': isReward,
    };
  }
}
