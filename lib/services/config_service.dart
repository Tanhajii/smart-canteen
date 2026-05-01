import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/system_config.dart';

class ConfigService {
  static final ConfigService _instance = ConfigService._internal();
  factory ConfigService() => _instance;
  ConfigService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  SystemConfig? _cachedConfig;

  SystemConfig get config => _cachedConfig ?? SystemConfig.defaultConfig();

  Future<void> loadSystemConfig() async {
    try {
      final doc = await _db.collection('settings').doc('system_config').get();
      if (doc.exists) {
        _cachedConfig = SystemConfig.fromFirestore(doc);
        // Reset update to 6 PM (18:00) as requested
        if (_cachedConfig!.slotEndHour != 18 || _cachedConfig!.slotEndMinute != 0) {
          await _db.collection('settings').doc('system_config').update({
            'slotEndHour': 18,
            'slotEndMinute': 0
          });
          _cachedConfig = SystemConfig.fromFirestore(await doc.reference.get());
        }
      } else {
        // Initialize with defaults if not exists
        final defaultConfig = SystemConfig.defaultConfig();
        await _db.collection('settings').doc('system_config').set(defaultConfig.toFirestore());
        _cachedConfig = defaultConfig;
      }
    } catch (e) {
      print("Error loading config: $e");
      _cachedConfig = SystemConfig.defaultConfig();
    }
  }

  // Reactive stream for real-time updates to config
  Stream<SystemConfig> streamConfig() {
    return _db.collection('settings').doc('system_config').snapshots().map((doc) {
      if (doc.exists) {
        _cachedConfig = SystemConfig.fromFirestore(doc);
        return _cachedConfig!;
      }
      return SystemConfig.defaultConfig();
    });
  }
}
