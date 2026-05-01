import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/order_service.dart';
import '../services/refund_service.dart';
import '../services/payment_service.dart';
import '../models/order_model.dart';
import '../widgets/countdown_widgets.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({Key? key}) : super(key: key);

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final OrderService _orderService = OrderService();
  final RefundService _refundService = RefundService();
  late PaymentService _paymentService;

  @override
  void initState() {
    super.initState();
    _paymentService = PaymentService();
    // Zero-Cost Client-side Cleanup
    _orderService.cleanupExpiredOrders();
  }

  @override
  void dispose() {
    _paymentService.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade400 : Colors.green.shade400,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('My Orders', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: StreamBuilder<List<OrderModel>>(
          stream: _orderService.streamUserOrders(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.orange));
            }

            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }

            final orders = snapshot.data ?? [];

            if (orders.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.receipt_long, size: 80, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    const Text('No orders yet', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                await _orderService.cleanupExpiredOrders();
                if (mounted) setState(() {});
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  return _buildOrderCard(order);
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    Color statusColor = Colors.orange;
    switch (order.status.toLowerCase()) {
      case 'paid':
      case 'preparing': statusColor = Colors.blue; break;
      case 'ready':
      case 'completed': statusColor = Colors.green; break;
      case 'cancelled':
      case 'rejected':
      case 'expired': statusColor = Colors.red; break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade100)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #${order.orderId.substring(0, 6).toUpperCase()}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    order.status.toUpperCase(),
                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...order.items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${item.name} ×${item.quantity}', style: const TextStyle(color: Colors.black87)),
                  Text('₹${(item.price * item.quantity).toStringAsFixed(0)}'),
                ],
              ),
            )).toList(),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Amount', style: TextStyle(color: Colors.grey)),
                Text('₹${order.totalAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.orange)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Pickup Slot', style: TextStyle(color: Colors.grey)),
                PickupCountdownTimer(pickupTime: order.pickupSlotTime),
              ],
            ),
            if (order.canCancel) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CancelCountdownTimer(
                    expiryTime: order.cancelAllowedTill,
                    onExpired: () => setState(() {}),
                  ),
                  TextButton(
                    onPressed: () => _handleCancel(order),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('CANCEL ORDER', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
            if (order.status == 'placed' && 
                order.paymentStatus == 'pending' && 
                order.pickupSlotTime.isAfter(DateTime.now())) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _handleRetryPayment(order),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
                  child: const Text('RETRY PAYMENT'),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Future<void> _handleCancel(OrderModel order) async {
    String? refundMethod;
    bool confirm = false;

    if (order.paymentStatus == 'paid') {
      refundMethod = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancel Order?'),
          content: const Text('How would you like to receive your refund?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, 'bank'), child: const Text('REFUND TO BANK (5-7 Days)')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, 'wallet'), 
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              child: const Text('REFUND TO WALLET (Instant)'),
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('CLOSE', style: TextStyle(color: Colors.grey))),
          ],
        ),
      );
      confirm = refundMethod != null;
    } else {
      confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancel Order?'),
          content: const Text('Are you sure you want to cancel this order?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('NO')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('YES, CANCEL', style: TextStyle(color: Colors.red))),
          ],
        ),
      ) ?? false;
    }

    if (!confirm) return;

    try {
      if (order.paymentStatus == 'paid') {
        if (refundMethod == 'wallet') {
          _showSnackBar("Refunding to wallet...", isError: false);
          await _orderService.refundToWallet(order);
          _showSnackBar("Refunded to wallet successfully!", isError: false);
        } else {
          _showSnackBar("Processing bank refund...", isError: false);
          final refundSuccess = await _refundService.processRefund(order.paymentId!, order.totalAmount);
          if (!refundSuccess) {
            _showSnackBar("Bank refund failed. Please contact admin.");
            return;
          }
          await _orderService.cancelOrder(order);
          _showSnackBar("Order cancelled and bank refund requested", isError: false);
        }
      } else {
        await _orderService.cancelOrder(order);
        _showSnackBar("Order cancelled successfully", isError: false);
      }
    } catch (e) {
      _showSnackBar(e.toString().replaceAll("Exception: ", ""));
    }
  }

  void _handleRetryPayment(OrderModel order) {
    _showSnackBar("Opening gateway...", isError: false);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _paymentService.startPayment(
      orderId: order.orderId,
      amount: order.totalAmount,
      email: user.email ?? '',
    );
  }
}
