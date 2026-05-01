import 'package:flutter/material.dart';
import '../models/slot_model.dart';

class TimeSlotSelector extends StatelessWidget {
  final List<SlotModel> slots;
  final String? selectedSlotId;
  final ValueChanged<SlotModel> onSlotSelected;

  const TimeSlotSelector({
    Key? key,
    required this.slots,
    required this.selectedSlotId,
    required this.onSlotSelected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'No available slots for now. Please try again later.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: slots.map((slot) {
        final isSelected = slot.slotId == selectedSlotId;
        final isFull = slot.isFull;

        return InkWell(
          onTap: isFull ? null : () => onSlotSelected(slot),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? Colors.orange : (isFull ? Colors.grey.shade100 : Colors.white),
              border: Border.all(
                color: isSelected ? Colors.orange : (isFull ? Colors.grey.shade200 : Colors.grey.shade300),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  slot.formattedTime,
                  style: TextStyle(
                    color: isSelected ? Colors.white : (isFull ? Colors.grey : Colors.black87),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (isFull)
                  const Text(
                    'FULL',
                    style: TextStyle(fontSize: 8, color: Colors.red, fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
