import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import 'redeem_screen.dart';
import '../models/food_item.dart';
import '../services/cart_service.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({Key? key}) : super(key: key);

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  final FirestoreService _firestore = FirestoreService();
  final CartService _cartService = CartService(); // Added CartService instantiation
  bool _isProcessing = false;

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade400 : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _redeemReward(String rewardId, String title) async {
    final uid = _firestore.uid;
    if (uid == null) {
      _showSnack('User not logged in', isError: true);
      return;
    }
    
    int cost = 0;
    if (rewardId == 'reward1') cost = 100;
    if (rewardId == 'reward2') cost = 150;
    if (rewardId == 'reward3') cost = 500;

    setState(() => _isProcessing = true);
    try {
      await _firestore.db.runTransaction((transaction) async {
        final userRef = _firestore.db.collection('users').doc(uid);
        final userDoc = await transaction.get(userRef);
        
        int currentPoints = 0;
        if (userDoc.exists) {
          currentPoints = userDoc.data()?['rewardPoints'] ?? 0;
        }

        if (currentPoints < cost) {
          throw 'Insufficient reward points! You need $cost pts.';
        }

        // Deduct points (Auto-healing user doc if needed)
        if (userDoc.exists) {
          transaction.update(userRef, {
            'rewardPoints': FieldValue.increment(-cost)
          });
        } else {
          // This should be rare but helps robustness
          transaction.set(userRef, {
            'rewardPoints': 0,
            'walletBalance': 0,
            'role': 'student',
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          throw 'Profile was missing. It has been restored. Please try again.';
        }
      });
      
      final couponItem = FoodItem(
        id: rewardId,
        name: '$title Coupon',
        price: 0,
        category: 'Reward',
        available: true,
      );

      _cartService.addItem(couponItem, isReward: true);
      
      _showSnack('$title added to cart and $cost points deducted!');
    } catch (e) {
      print("REDEEM ERROR: $e");
      _showSnack('Redemption failed. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Rewards', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Points Card
            StreamBuilder(
              stream: _firestore.streamUserProfile(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Could not load points'));
                }

                int points = 0;
                if (snapshot.hasData && snapshot.data!.exists) {
                  final data = snapshot.data!.data() as Map<String, dynamic>;
                  points = data['rewardPoints'] ?? 0;
                }
                
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.orange, Colors.deepOrange],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Your Points',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$points',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Earn 10 points on every order',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }
            ),
            const SizedBox(height: 40),
            const Text(
              'Redeem Points',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildRewardCard('reward1', 'Free Tea', '100 pts', Icons.emoji_food_beverage),
            _buildRewardCard('reward2', 'Free Coke', '150 pts', Icons.local_drink),
            _buildRewardCard('reward3', 'Free Breakfast', '500 pts', Icons.breakfast_dining),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardCard(String rewardId, String title, String points, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.orange, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  points,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          _isProcessing 
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              child: SizedBox(
                width: 24, height: 24,
                child: CircularProgressIndicator(color: Colors.orange, strokeWidth: 2),
              ),
            )
          : ElevatedButton(
              onPressed: () => _redeemReward(rewardId, title),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                elevation: 0,
              ),
              child: const Text('Redeem', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
        ],
      ),
    );
  }
}
