import 'package:cloud_firestore/cloud_firestore.dart';

class SystemConfig {
  final int minLeadTimeMinutes;
  final int cancelWindowMinutes;
  final int slotDurationMinutes;
  final int maxOrdersPerSlot;
  final int paymentTimeoutMinutes;
  final int slotStartHour;
  final int slotStartMinute;
  final int slotEndHour;
  final int slotEndMinute;
  final int daysToGenerateSlots;

  SystemConfig({
    required this.minLeadTimeMinutes,
    required this.cancelWindowMinutes,
    required this.slotDurationMinutes,
    required this.maxOrdersPerSlot,
    required this.paymentTimeoutMinutes,
    required this.slotStartHour,
    required this.slotStartMinute,
    required this.slotEndHour,
    required this.slotEndMinute,
    required this.daysToGenerateSlots,
  });

  factory SystemConfig.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>? ?? {};
    return SystemConfig(
      minLeadTimeMinutes: data['minLeadTimeMinutes'] ?? 15,
      cancelWindowMinutes: data['cancelWindowMinutes'] ?? 5,
      slotDurationMinutes: data['slotDurationMinutes'] ?? 10,
      maxOrdersPerSlot: data['maxOrdersPerSlot'] ?? 20,
      paymentTimeoutMinutes: data['paymentTimeoutMinutes'] ?? 5,
      slotStartHour: data['slotStartHour'] ?? 8,
      slotStartMinute: data['slotStartMinute'] ?? 0,
      slotEndHour: data['slotEndHour'] ?? 18,
      slotEndMinute: data['slotEndMinute'] ?? 0,
      daysToGenerateSlots: data['daysToGenerateSlots'] ?? 7,
    );
  }

  factory SystemConfig.defaultConfig() {
    return SystemConfig(
      minLeadTimeMinutes: 15,
      cancelWindowMinutes: 5,
      slotDurationMinutes: 10,
      maxOrdersPerSlot: 20,
      paymentTimeoutMinutes: 5,
      slotStartHour: 8,
      slotStartMinute: 0,
      slotEndHour: 18,
      slotEndMinute: 0,
      daysToGenerateSlots: 7,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'minLeadTimeMinutes': minLeadTimeMinutes,
      'cancelWindowMinutes': cancelWindowMinutes,
      'slotDurationMinutes': slotDurationMinutes,
      'maxOrdersPerSlot': maxOrdersPerSlot,
      'paymentTimeoutMinutes': paymentTimeoutMinutes,
      'slotStartHour': slotStartHour,
      'slotStartMinute': slotStartMinute,
      'slotEndHour': slotEndHour,
      'slotEndMinute': slotEndMinute,
      'daysToGenerateSlots': daysToGenerateSlots,
    };
  }
}
