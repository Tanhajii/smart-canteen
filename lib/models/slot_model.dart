import 'package:cloud_firestore/cloud_firestore.dart';

class SlotModel {
  final String slotId;
  final DateTime slotTime;
  final int maxOrders;
  final int currentOrders;
  final int reservedOrders;
  final bool isActive;

  SlotModel({
    required this.slotId,
    required this.slotTime,
    required this.maxOrders,
    required this.currentOrders,
    required this.reservedOrders,
    required this.isActive,
  });

  factory SlotModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>? ?? {};
    return SlotModel(
      slotId: doc.id,
      slotTime: (data['slotTime'] as Timestamp).toDate(),
      maxOrders: data['maxOrders'] ?? 20,
      currentOrders: data['currentOrders'] ?? 0,
      reservedOrders: data['reservedOrders'] ?? 0,
      isActive: data['isActive'] ?? true,
    );
  }

  bool get isFull => (currentOrders + reservedOrders) >= maxOrders;

  String get formattedTime {
    final hour = slotTime.hour.toString().padLeft(2, '0');
    final minute = slotTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
