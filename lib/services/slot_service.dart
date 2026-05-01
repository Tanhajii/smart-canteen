import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/slot_model.dart';
import 'config_service.dart';

class SlotService {
  static final SlotService _instance = SlotService._internal();
  factory SlotService() => _instance;
  SlotService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _configService = ConfigService();

  // Streams available slots for the CURRENT day only
  Stream<List<SlotModel>> getAvailableSlots() {
    final now = DateTime.now();
    final config = _configService.config;
    final endOfCanteenDay = DateTime(now.year, now.month, now.day, config.slotEndHour, config.slotEndMinute);
    
    final minLeadTime = config.minLeadTimeMinutes;
    final minTimeThreshold = now.add(Duration(minutes: minLeadTime));

    return _db
        .collection('pickup_slots')
        .where('slotTime', isGreaterThanOrEqualTo: Timestamp.fromDate(minTimeThreshold))
        .where('slotTime', isLessThanOrEqualTo: Timestamp.fromDate(endOfCanteenDay))
        .orderBy('slotTime')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => SlotModel.fromFirestore(doc))
          .where((slot) => 
            slot.isActive && 
            !slot.isFull && 
            slot.slotTime.isBefore(endOfCanteenDay))
          .toList();
    });
  }

  // Client-side slot seeding (Zero-Cost workaround for Cloud Functions)
  Future<void> checkAndSeedSlots() async {
    final now = DateTime.now();
    final config = _configService.config;
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfWorkingDay = DateTime(now.year, now.month, now.day, config.slotEndHour, config.slotEndMinute);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    try {
      // Check if slots already exist for today
      final existing = await _db
          .collection('pickup_slots')
          .where('slotTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('slotTime', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .limit(1)
          .get();

      if (existing.docs.isEmpty) {
        print("SEEDING: No slots found for today. Generating...");
        await _generateTodaySlots();
      }
    } catch (e) {
      print("Error checking/seeding slots: $e");
    }
  }

  Future<void> _generateTodaySlots() async {
    final config = _configService.config;
    final now = DateTime.now();
    final batch = _db.batch();
    
    DateTime current = DateTime(now.year, now.month, now.day, config.slotStartHour, config.slotStartMinute);
    final end = DateTime(now.year, now.month, now.day, config.slotEndHour, config.slotEndMinute);

    // Use isBefore OR isAtSameMomentAs to include the final 17:50 slot
    while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
      final slotTime = Timestamp.fromDate(current);
      final slotId = "slot_${slotTime.seconds}";
      final slotRef = _db.collection('pickup_slots').doc(slotId);
      
      batch.set(slotRef, {
        'slotId': slotId,
        'slotTime': slotTime,
        'maxOrders': config.maxOrdersPerSlot,
        'currentOrders': 0,
        'reservedOrders': 0,
        'isActive': true,
      }, SetOptions(merge: true));
      
      current = current.add(Duration(minutes: config.slotDurationMinutes));
    }

    await batch.commit();
    print("SEEDING: Slots for today generated successfully.");
  }

  Future<void> reserveSlot(String slotId) async {
    final slotRef = _db.collection('pickup_slots').doc(slotId);
    return _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(slotRef);
      if (!snapshot.exists) throw Exception("Slot not found");
      
      final data = snapshot.data()!;
      if ((data['currentOrders'] + data['reservedOrders']) >= data['maxOrders']) {
        throw Exception("Slot is full");
      }

      transaction.update(slotRef, {
        'reservedOrders': FieldValue.increment(1)
      });
    });
  }

  Future<void> releaseSlot(String slotId) async {
    await _db.collection('pickup_slots').doc(slotId).update({
      'reservedOrders': FieldValue.increment(-1)
    });
  }
}
