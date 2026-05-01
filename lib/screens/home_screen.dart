import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_item.dart';
import '../models/cart_item.dart';
import '../widgets/food_item_card.dart';
import '../services/firestore_service.dart';
import 'cart_screen.dart';
import '../services/cart_service.dart';
import '../services/config_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirestoreService _firestore = FirestoreService();
  final _cartService = CartService();
  final _configService = ConfigService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _cartService.addListener(_onCartChanged);
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cartService.removeListener(_onCartChanged);
    super.dispose();
  }

  void _addToCart(FoodItem item) {
    _cartService.addItem(item);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.name} added to cart'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToCart() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CartScreen(cartItems: _cartService.items),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Determine current day for the menu
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final currentDay = days[DateTime.now().weekday - 1];
    int totalCartItems = _cartService.totalItems;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: StreamBuilder<DocumentSnapshot>(
          stream: _firestore.streamUserProfile(),
          builder: (context, snapshot) {
            String userName = 'Student';
            if (snapshot.hasData && snapshot.data!.exists) {
              final data = snapshot.data!.data() as Map<String, dynamic>;
              userName = data['name'] ?? 'Student';
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, $userName \u{1F44B}',
                  style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
                ),
                Text(
                  '$currentDay Menu',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
              ],
            );
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.orange,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.orange,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Breakfast'),
            Tab(text: 'Lunch'),
            Tab(text: 'Snacks'),
            Tab(text: 'Drinks'),
          ],
        ),
      ),
      body: SafeArea(
        child: _isCanteenClosed() 
        ? _buildClosedMessage()
        : Stack(
          children: [
            TabBarView(
              controller: _tabController,
              children: [
                _buildMenuList('Breakfast'),
                _buildMenuList('Lunch'),
                _buildMenuList('Snacks'),
                _buildMenuList('Drinks'),
              ],
            ),
            // Floating Cart always visible at middle-right
            Positioned(
              right: 0,
              top: MediaQuery.of(context).size.height * 0.35,
              child: GestureDetector(
                onTap: _navigateToCart,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(-2, 0),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shopping_cart, color: Colors.white, size: 28),
                      const SizedBox(height: 4),
                      Text(
                        '$totalCartItems',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Text(
                        'Items',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuList(String category) {
    return StreamBuilder<List<FoodItem>>(
      stream: _firestore.streamMenu(category),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.orange));
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Failed to load menu. Check your connection.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red.shade400, fontSize: 16),
              ),
            ),
          );
        }

        final items = snapshot.data ?? [];

        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.restaurant_menu, size: 80, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                const Text('No menu available', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('We will be serving $category soon!', style: TextStyle(fontSize: 16, color: Colors.grey.shade500)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(top: 16, bottom: 80),
          itemCount: items.length,
          itemBuilder: (context, index) {
            return FoodItemCard(
              item: items[index],
              onAdd: () => _addToCart(items[index]),
            );
          },
        );
      },
    );
  }

  bool _isCanteenClosed() {
    final now = DateTime.now();
    final config = _configService.config;
    return now.hour >= config.slotEndHour || now.hour < config.slotStartHour;
  }

  Widget _buildClosedMessage() {
    final config = _configService.config;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.store_outlined, size: 100, color: Colors.orange),
            ),
            const SizedBox(height: 32),
            const Text(
              'Canteen is Closed',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Text(
              'We are open daily from ${config.slotStartHour}:00 AM to ${config.slotEndHour}:00 PM.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please visit us tomorrow!',
              style: TextStyle(fontSize: 16, color: Colors.orange, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
