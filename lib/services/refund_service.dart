import 'dart:convert';
import 'package:http/http.dart' as http;
import 'project_config.dart';

class RefundService {
  // Client-side Refund (Zero-Cost workaround for Cloud Functions)
  // WARNING: This uses the Secret Key directly from ProjectConfig
  Future<bool> processRefund(String paymentId, double amount) async {
    final String auth = 'Basic ' + base64Encode(utf8.encode('${ProjectConfig.razorpayKeyId}:${ProjectConfig.razorpaySecret}'));
    
    try {
      final response = await http.post(
        Uri.parse('https://api.razorpay.com/v1/payments/$paymentId/refund'),
        headers: {
          'Authorization': auth,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'amount': (amount * 100).toInt(), // in paise
          'speed': 'normal',
          'notes': {'reason': 'User cancelled within window'}
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("REFUND: Successfully processed for payment $paymentId");
        return true;
      } else {
        print("REFUND ERROR: ${response.statusCode} - ${response.body}");
        return false;
      }
    } catch (e) {
      print("REFUND EXCEPTION: $e");
      return false;
    }
  }
}
