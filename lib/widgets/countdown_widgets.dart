import 'dart:async';
import 'package:flutter/material.dart';

class CancelCountdownTimer extends StatefulWidget {
  final DateTime expiryTime;
  final VoidCallback onExpired;

  const CancelCountdownTimer({
    Key? key,
    required this.expiryTime,
    required this.onExpired,
  }) : super(key: key);

  @override
  State<CancelCountdownTimer> createState() => _CancelCountdownTimerState();
}

class _CancelCountdownTimerState extends State<CancelCountdownTimer> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _calculateRemaining());
  }

  void _calculateRemaining() {
    setState(() {
      _remaining = widget.expiryTime.difference(DateTime.now());
      if (_remaining.isNegative) {
        _timer.cancel();
        widget.onExpired();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) return const SizedBox.shrink();

    final minutes = _remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 16, color: Colors.red.shade700),
          const SizedBox(width: 6),
          Text(
            'Cancel available for: $minutes:$seconds',
            style: TextStyle(
              color: Colors.red.shade700,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class PickupCountdownTimer extends StatefulWidget {
  final DateTime pickupTime;

  const PickupCountdownTimer({Key? key, required this.pickupTime}) : super(key: key);

  @override
  State<PickupCountdownTimer> createState() => _PickupCountdownTimerState();
}

class _PickupCountdownTimerState extends State<PickupCountdownTimer> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _calculateRemaining());
  }

  void _calculateRemaining() {
    setState(() {
      _remaining = widget.pickupTime.difference(DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) return const Text('Expired', style: TextStyle(color: Colors.grey));

    final hours = _remaining.inHours;
    final minutes = _remaining.inMinutes % 60;
    
    String timeStr = '';
    if (hours > 0) timeStr += '${hours}h ';
    timeStr += '${minutes}m';

    return Text(
      'Pickup in: $timeStr',
      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
    );
  }
}
