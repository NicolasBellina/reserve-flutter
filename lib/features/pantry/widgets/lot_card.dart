import 'package:flutter/material.dart';

import '../models/food_lot.dart';
import 'expiry_tag.dart';
import 'place_presentation.dart';

/// Présentation d'un lot ; la page reste responsable de la navigation.
class LotCard extends StatelessWidget {
  const LotCard({
    super.key,
    required this.lot,
    required this.now,
    required this.onTap,
  });

  final FoodLot lot;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    color: Colors.white,
    elevation: 0,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: placeColor(lot.place).withValues(alpha: .10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(placeIcon(lot.place), color: placeColor(lot.place)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lot.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text('${lot.quantity} ${lot.unit} • ${lot.place.label}'),
                  const SizedBox(height: 6),
                  ExpiryTag(lot: lot, now: now),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    ),
  );
}
