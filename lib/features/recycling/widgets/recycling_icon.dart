import 'package:flutter/material.dart';

/// Icon for each recyclable item type (matches `recycling_rates.item_type`).
IconData recyclingIcon(String itemType) => switch (itemType) {
      'lead_acid_battery' => Icons.battery_charging_full_rounded,
      'lithium_battery' => Icons.electric_bolt_rounded,
      'tyres' => Icons.tire_repair_rounded,
      'used_oil' => Icons.oil_barrel_rounded,
      'scrap_metal' => Icons.hardware_rounded,
      'end_of_life_vehicle' => Icons.car_crash_rounded,
      _ => Icons.recycling_rounded,
    };
