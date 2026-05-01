import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'project_config.dart';

class PaymentService {
  late Razorpay _razorpay;
  String? _pendingOrderId;
  
  Function(PaymentSuccessResponse)? onSuccess;
  Function(PaymentFailureResponse)? onFailure;

  PaymentService() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
  }

  void dispose() {
    _razorpay.clear();
  }

  void startPayment({
    required String orderId,
    required double amount,
    required String email,
  }) {
    _pendingOrderId = orderId;
    var options = {
      'key': ProjectConfig.razorpayKeyId,
      'amount': (amount * 100).toInt(),
      'name': 'Smart Canteen',
      'description': 'Order ID: $orderId',
      'prefill': {
        'email': email,
      },
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      print("Razorpay Open Error: $e");
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    print("Payment Success: ${response.paymentId} for Order: $_pendingOrderId");
    
    if (_pendingOrderId == null) return;

    try {
      final db = FirebaseFirestore.instance;
      final orderDoc = await db.collection('orders').doc(_pendingOrderId).get();

      if (orderDoc.exists) {
        final orderData = orderDoc.data()!;
        
        await db.runTransaction((t) async {
          final slotRef = db.collection('pickup_slots').doc(orderData['slotId']);
          final slotSnapshot = await t.get(slotRef);

          t.update(orderDoc.reference, {
            'status': 'paid',
            'paymentStatus': 'paid',
            'paymentId': response.paymentId,
          });
          
          if (slotSnapshot.exists) {
            t.update(slotRef, {
              'reservedOrders': FieldValue.increment(-1),
              'currentOrders': FieldValue.increment(1),
            });
          }
        });
      }
      _pendingOrderId = null;
    } catch (e) {
      print("Error updating payment status: $e");
    }

    if (onSuccess != null) onSuccess!(response);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print("Payment Error: ${response.code} - ${response.message}");
    if (onFailure != null) onFailure!(response);
  }
}
