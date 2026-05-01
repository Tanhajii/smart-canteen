import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation.dart';
import 'services/config_service.dart';
import 'services/slot_service.dart';
import 'services/order_service.dart';

Future<void> loadSampleDataIfEmpty() async {
  try {
    final menuRef = FirebaseFirestore.instance.collection('menu');
    final snapshot = await menuRef.limit(1).get();

    if (snapshot.docs.isEmpty) {
      debugPrint("SEEDING: Menu is empty. Generating sample items...");
      List<Map<String, dynamic>> sampleItems = [
        {"name": "Idli", "price": 30, "category": "breakfast", "available": true, "imageUrl": "", "preparationTime": 5},
        {"name": "Dosa", "price": 50, "category": "breakfast", "available": true, "imageUrl": "", "preparationTime": 8},
        {"name": "Poha", "price": 25, "category": "breakfast", "available": true, "imageUrl": "", "preparationTime": 6},
        {"name": "Veg Thali", "price": 90, "category": "lunch", "available": true, "imageUrl": "", "preparationTime": 12},
        {"name": "Dal Rice", "price": 60, "category": "lunch", "available": true, "imageUrl": "", "preparationTime": 10},
        {"name": "Samosa", "price": 15, "category": "snacks", "available": true, "imageUrl": "", "preparationTime": 5},
        {"name": "Vada Pav", "price": 20, "category": "snacks", "available": true, "imageUrl": "", "preparationTime": 5},
        {"name": "Tea", "price": 10, "category": "drinks", "available": true, "imageUrl": "", "preparationTime": 3},
        {"name": "Coffee", "price": 15, "category": "drinks", "available": true, "imageUrl": "", "preparationTime": 4}
      ];

      for (var item in sampleItems) {
        await menuRef.add(item);
      }
      debugPrint("SEEDING: Sample menu items generated successfully.");
    }
  } catch (e) {
    debugPrint("Failed to load/seed sample data: $e");
    // Continue app execution even if seeding fails
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    
    // Perform initialization steps in parallel or sequence with individual error handling
    await loadSampleDataIfEmpty();
    
    try {
      final configService = ConfigService();
      await configService.loadSystemConfig();
    } catch (e) {
      debugPrint("Failed to load system config: $e");
    }
    
    try {
      final slotService = SlotService();
      await slotService.checkAndSeedSlots();
    } catch (e) {
      debugPrint("Failed to seed slots: $e");
    }
    
    runApp(const SmartCanteenApp());
  } catch (e) {
    debugPrint("Firebase init critical failure: $e");
    runApp(FirebaseErrorApp(error: e.toString()));
  }
}

class FirebaseErrorApp extends StatelessWidget {
  final String error;
  const FirebaseErrorApp({Key? key, required this.error}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 80),
                const SizedBox(height: 16),
                const Text('Firebase Initialization Failed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 32),
                const Text('Please check if google-services.json is inside android/app/', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SmartCanteenApp extends StatelessWidget {
  const SmartCanteenApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Canteen',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.orange,
        scaffoldBackgroundColor: Colors.white,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: Colors.white,
          iconTheme: IconThemeData(color: Colors.black87),
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: Colors.orange)));
        }
        if (snapshot.hasData) {
          return const MainNavigation();
        }
        return const LoginScreen();
      },
    );
  }
}
