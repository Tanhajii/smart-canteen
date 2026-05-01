import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../models/cart_item.dart';
import '../models/slot_model.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/time_slot_selector.dart';
import '../services/cart_service.dart';
import '../services/slot_service.dart';
import '../services/order_service.dart';
import '../services/payment_service.dart';
import '../services/config_service.dart';
import '../services/wallet_service.dart';
import 'payment_success_page.dart';

class CartScreen extends StatefulWidget {
  final List<CartItem> cartItems;

  const CartScreen({Key? key, required this.cartItems}) : super(key: key);

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late List<CartItem> _cart;
  SlotModel? _selectedSlot;
  bool _isProcessing = false;

  final _cartService = CartService();
  final _slotService = SlotService();
  final _orderService = OrderService();
  final _paymentService = PaymentService();
  final _configService = ConfigService();
  final _walletService = WalletService();

  @override
  void initState() {
    super.initState();
    _cart = widget.cartItems;
    _cartService.addListener(_onCartChanged);
    _configService.loadSystemConfig();
    
    _paymentService.onSuccess = _handlePaymentSuccess;
    _paymentService.onFailure = _handlePaymentFailure;
  }

  @override
  void dispose() {
    _cartService.removeListener(_onCartChanged);
    _paymentService.dispose();
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  double get _totalAmount => _cartService.totalAmount;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handlePaymentSuccess(dynamic response) {
    if (!mounted) return;
    final orderedItems = List<CartItem>.from(_cartService.items);
    final finalAmount = _totalAmount;
    final pickupTime = _selectedSlot!.formattedTime;
    
    _cartService.clear();
    setState(() => _isProcessing = false);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentSuccessPage(
          orderId: response.orderId ?? 'SUCCESS',
          totalAmount: finalAmount,
          pickupTime: pickupTime,
          items: orderedItems,
        ),
      ),
    );
  }

  void _handlePaymentFailure(dynamic response) async {
    if (!mounted) return;
    _showError("Payment failed: ${response.message}");
    setState(() => _isProcessing = false);
    
    // Release slot reservation on failure
    if (_selectedSlot != null) {
      await _slotService.releaseSlot(_selectedSlot!.slotId);
    }
  }

  Future<void> _proceedToPay() async {
    if (_cart.isEmpty) {
      _showError('Your cart is empty!');
      return;
    }
    
    if (_selectedSlot == null) {
      _showError('Please select a pickup time slot.');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      /*
      // 1. Check for active orders
      if (await _orderService.hasActiveOrder()) {
        _showError("Complete your existing order first!");
        setState(() => _isProcessing = false);
        return;
      }
      */

      // 2. Reserve slot
      await _slotService.reserveSlot(_selectedSlot!.slotId);

      // 3. Create Order via Cloud Function (Atomic validation)
      final orderId = await _orderService.createOrder(
        cartItems: _cartService.items,
        totalAmount: _totalAmount,
        pickupSlotTime: _selectedSlot!.slotTime,
        slotId: _selectedSlot!.slotId,
      );

      // 4. Start Razorpay Payment
      final user = FirebaseAuth.instance.currentUser!;
      _paymentService.startPayment(
        orderId: orderId, // This should technically be the RZP order ID
        amount: _totalAmount,
        email: user.email ?? '',
      );

    } catch (e) {
      print("Checkout Error: $e");
      _showError(e.toString().replaceAll("Exception: ", ""));
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _payWithWallet() async {
    if (_cart.isEmpty) return;
    if (_selectedSlot == null) {
      _showError('Please select a pickup time slot.');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // 1. Reserve slot and create order in one go
      final orderId = await _orderService.createOrder(
        cartItems: _cartService.items,
        totalAmount: _totalAmount,
        pickupSlotTime: _selectedSlot!.slotTime,
        slotId: _selectedSlot!.slotId,
        paymentMethod: 'wallet',
      );

      // 2. Success
      _handlePaymentSuccess(PaymentSuccessResponse(null, orderId, null, null));
    } catch (e) {
      print("Wallet Payment Error: $e");
      _showError(e.toString().replaceAll("Exception: ", ""));
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Your Cart', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: _cartService.items.isEmpty
            ? _buildEmptyCart()
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      children: [
                        const SizedBox(height: 16),
                        const Text('Items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        ...List.generate(_cartService.items.length, (index) {
                          return CartItemTile(
                            cartItem: _cartService.items[index],
                            onIncrement: () => _cartService.incrementQuantity(index),
                            onDecrement: () => _cartService.decrementQuantity(index),
                          );
                        }),
                        const Divider(height: 32),
                        const Text('Pickup Time Slot', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        StreamBuilder<List<SlotModel>>(
                          stream: _slotService.getAvailableSlots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            final slots = snapshot.data ?? [];
                            return TimeSlotSelector(
                              slots: slots,
                              selectedSlotId: _selectedSlot?.slotId,
                              onSlotSelected: (slot) {
                                setState(() => _selectedSlot = slot);
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                  _buildBottomBar(),
                ],
              ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), offset: const Offset(0, -4), blurRadius: 10)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Amount', style: TextStyle(fontSize: 16, color: Colors.grey)),
              Text('₹${_totalAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          StreamBuilder<double>(
            stream: _walletService.streamBalance(),
            builder: (context, snapshot) {
              final balance = snapshot.data ?? 0.0;
              final canAfford = balance >= _totalAmount;

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Wallet Balance:', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                        Text('₹${balance.toStringAsFixed(2)}', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isProcessing ? null : _proceedToPay,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.orange),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Razorpay', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      if (canAfford) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _payWithWallet,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: const Text('Pay with Wallet', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              );
            }
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text('Your cart is empty', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
