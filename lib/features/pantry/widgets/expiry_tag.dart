import 'package:flutter/material.dart';

import '../models/food_lot.dart';

class ExpiryTag extends StatelessWidget {
  const ExpiryTag({super.key, required this.lot, required this.now});
  final FoodLot lot;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final available = lot.status == LotStatus.available;
    final urgent = available && lot.daysLeft(now) <= 3;
    return Text(
      available ? lot.expiryLabel(now) : lot.status.label,
      style: TextStyle(
        color: urgent
            ? const Color(0xFF805300)
            : Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
