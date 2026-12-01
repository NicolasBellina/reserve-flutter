import 'package:flutter/material.dart';

import '../models/food_lot.dart';

IconData placeIcon(StoragePlace place) => switch (place) {
  StoragePlace.fridge => Icons.kitchen_outlined,
  StoragePlace.freezer => Icons.ac_unit,
  StoragePlace.cupboard => Icons.shelves,
};
Color placeColor(StoragePlace place) => switch (place) {
  StoragePlace.fridge => const Color(0xFF315F78),
  StoragePlace.freezer => const Color(0xFF4C5190),
  StoragePlace.cupboard => const Color(0xFF71552E),
};
