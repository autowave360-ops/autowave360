import 'json_parsing.dart';

class RecyclingRate {
  final String itemType;
  final String label;
  final String unit;
  final int rateKobo;
  final double co2Kg;
  final String? description;
  const RecyclingRate({required this.itemType, required this.label, required this.unit, required this.rateKobo, required this.co2Kg, this.description});

  String get unitLabel => switch (unit) { 'kg' => 'kg', 'litre' => 'litres', _ => 'items' };

  /// "1 item", "2 items", "1 litre", "3.5 kg".
  String unitFor(double qty) => switch (unit) {
        'kg' => 'kg',
        'litre' => qty == 1 ? 'litre' : 'litres',
        _ => qty == 1 ? 'item' : 'items',
      };

  /// Batteries and oil need careful handling when damaged or leaking.
  bool get isHazardous => itemType == 'lithium_battery' || itemType == 'lead_acid_battery' || itemType == 'used_oil';

  /// "per item", "per kg", "per litre".
  String get perUnitLabel => 'per ${unit == 'unit' ? 'item' : unit}';

  factory RecyclingRate.fromMap(Map<String, dynamic> m) => RecyclingRate(
        itemType: m['item_type'] as String,
        label: m['label'] as String,
        unit: m['unit'] as String,
        rateKobo: jsonInt(m['rate_kobo']),
        co2Kg: (m['co2_kg'] as num).toDouble(),
        description: m['description'] as String?,
      );
}

class RecyclingCentre {
  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;
  final List<String> accepts;
  final String? hours;
  const RecyclingCentre({required this.id, required this.name, required this.address, required this.lat, required this.lng, required this.accepts, this.hours});

  factory RecyclingCentre.fromMap(Map<String, dynamic> m) => RecyclingCentre(
        id: m['id'] as String,
        name: m['name'] as String,
        address: m['address'] as String,
        lat: jsonDouble(m['lat']),
        lng: jsonDouble(m['lng']),
        accepts: ((m['accepts'] as List?) ?? const []).map((e) => e.toString()).toList(),
        hours: m['hours'] as String?,
      );
}

class RecyclingRequest {
  final String id;
  final String itemType;
  final double quantity;
  final String method;
  final String? pickupAddress;
  final String? centreName;
  final DateTime? preferredDate;
  final int estimatedValueKobo;
  final double estimatedCo2Kg;
  final String status;
  final DateTime createdAt;
  const RecyclingRequest({
    required this.id,
    required this.itemType,
    required this.quantity,
    required this.method,
    this.pickupAddress,
    this.centreName,
    this.preferredDate,
    required this.estimatedValueKobo,
    required this.estimatedCo2Kg,
    required this.status,
    required this.createdAt,
  });

  bool get canCancel => status == 'submitted' || status == 'scheduled';

  factory RecyclingRequest.fromMap(Map<String, dynamic> m) => RecyclingRequest(
        id: m['id'] as String,
        itemType: m['item_type'] as String,
        quantity: (m['quantity'] as num).toDouble(),
        method: (m['method'] as String?) ?? 'pickup',
        pickupAddress: m['pickup_address'] as String?,
        // The API sends a flat `centre_name`; the old Supabase query nested it.
        centreName: (m['centre_name'] as String?) ?? (m['recycling_centres'] as Map?)?['name'] as String?,
        preferredDate: m['preferred_date'] == null ? null : DateTime.tryParse(m['preferred_date'] as String),
        estimatedValueKobo: jsonInt(m['estimated_value_kobo']),
        estimatedCo2Kg: (m['estimated_co2_kg'] as num?)?.toDouble() ?? 0,
        status: m['status'] as String,
        createdAt: jsonDate(m['created_at']),
      );
}

class RecyclingImpact {
  final double co2Kg;
  final int paidKobo;
  final int items;
  const RecyclingImpact({required this.co2Kg, required this.paidKobo, required this.items});
}
