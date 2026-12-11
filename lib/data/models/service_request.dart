import 'package:latlong2/latlong.dart';

import 'json_parsing.dart';

enum RequestStatus { requested, accepted, rejected, expired, cancelled, enRoute, arrived, inProgress, completed }

RequestStatus requestStatusFromDb(String s) => switch (s) {
      'requested' => RequestStatus.requested,
      'accepted' => RequestStatus.accepted,
      'rejected' => RequestStatus.rejected,
      'expired' => RequestStatus.expired,
      'cancelled' => RequestStatus.cancelled,
      'en_route' => RequestStatus.enRoute,
      'arrived' => RequestStatus.arrived,
      'in_progress' => RequestStatus.inProgress,
      'completed' => RequestStatus.completed,
      _ => RequestStatus.requested,
    };

String requestStatusToDb(RequestStatus s) => switch (s) {
      RequestStatus.enRoute => 'en_route',
      RequestStatus.inProgress => 'in_progress',
      _ => s.name,
    };

enum PaymentStatus { unpaid, held, released, refunded, disputed }

PaymentStatus paymentStatusFromDb(String? s) =>
    PaymentStatus.values.firstWhere((e) => e.name == s, orElse: () => PaymentStatus.unpaid);

class ServiceRequest {
  final String id;
  final String customerId;
  final String mechanicId;
  final String serviceType;
  final String? description;
  final String pickupAddress;
  final double pickupLat;
  final double pickupLng;
  final int? budgetKobo;
  final int? quotedPriceKobo;
  final RequestStatus status;
  final PaymentStatus paymentStatus;
  final DateTime respondBy;
  final int? etaSeconds;
  final int? distanceMeters;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? cancelReason;

  const ServiceRequest({
    required this.id,
    required this.customerId,
    required this.mechanicId,
    required this.serviceType,
    this.description,
    required this.pickupAddress,
    required this.pickupLat,
    required this.pickupLng,
    this.budgetKobo,
    this.quotedPriceKobo,
    required this.status,
    required this.paymentStatus,
    required this.respondBy,
    this.etaSeconds,
    this.distanceMeters,
    required this.createdAt,
    this.completedAt,
    this.cancelReason,
  });

  LatLng get pickup => LatLng(pickupLat, pickupLng);

  bool get isActive =>
      status == RequestStatus.accepted ||
      status == RequestStatus.enRoute ||
      status == RequestStatus.arrived ||
      status == RequestStatus.inProgress ||
      (status == RequestStatus.requested && respondBy.isAfter(DateTime.now()));

  /// The mechanic has accepted and is heading over or is at the car: the
  /// window in which the driver sees them on the map.
  bool get isMechanicOnMap =>
      status == RequestStatus.accepted || status == RequestStatus.enRoute || status == RequestStatus.arrived;

  /// Either side can still cancel without the work having started.
  bool get canCancel => isMechanicOnMap;

  /// Seconds left for the mechanic to respond (never negative).
  int get secondsToRespond {
    final s = respondBy.difference(DateTime.now()).inSeconds;
    return s < 0 ? 0 : s;
  }

  factory ServiceRequest.fromMap(Map<String, dynamic> m) => ServiceRequest(
        id: m['id'] as String,
        customerId: m['customer_id'] as String,
        mechanicId: m['mechanic_id'] as String,
        serviceType: (m['service_type'] as String?) ?? 'General repair',
        description: m['description'] as String?,
        pickupAddress: (m['pickup_address'] as String?) ?? '',
        pickupLat: jsonDouble(m['pickup_lat']),
        pickupLng: jsonDouble(m['pickup_lng']),
        budgetKobo: jsonIntOrNull(m['budget_kobo']),
        quotedPriceKobo: jsonIntOrNull(m['quoted_price_kobo']),
        status: requestStatusFromDb(m['status'] as String),
        paymentStatus: paymentStatusFromDb(m['payment_status'] as String?),
        respondBy: jsonDate(m['respond_by']),
        etaSeconds: jsonIntOrNull(m['eta_seconds']),
        distanceMeters: jsonIntOrNull(m['distance_m']),
        createdAt: jsonDate(m['created_at']),
        completedAt: jsonDateOrNull(m['completed_at']),
        cancelReason: m['cancel_reason'] as String?,
      );

  ServiceRequest copyWith({
    RequestStatus? status,
    PaymentStatus? paymentStatus,
    int? quotedPriceKobo,
    int? etaSeconds,
    bool clearEta = false,
    int? distanceMeters,
    DateTime? completedAt,
    String? cancelReason,
  }) =>
      ServiceRequest(
        id: id,
        customerId: customerId,
        mechanicId: mechanicId,
        serviceType: serviceType,
        description: description,
        pickupAddress: pickupAddress,
        pickupLat: pickupLat,
        pickupLng: pickupLng,
        budgetKobo: budgetKobo,
        quotedPriceKobo: quotedPriceKobo ?? this.quotedPriceKobo,
        status: status ?? this.status,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        respondBy: respondBy,
        etaSeconds: clearEta ? null : (etaSeconds ?? this.etaSeconds),
        distanceMeters: clearEta ? null : (distanceMeters ?? this.distanceMeters),
        createdAt: createdAt,
        completedAt: completedAt ?? this.completedAt,
        cancelReason: cancelReason ?? this.cancelReason,
      );
}

class Counterpart {
  final String name;
  final String? phone;
  const Counterpart({required this.name, this.phone});
}

class MechanicPoint {
  final double lat;
  final double lng;
  final DateTime? updatedAt;
  const MechanicPoint({required this.lat, required this.lng, this.updatedAt});
  LatLng get latLng => LatLng(lat, lng);
}

class EtaResult {
  final int? seconds;
  final int? meters;
  final List<LatLng>? route;
  final MechanicPoint? mechanic;
  const EtaResult({this.seconds, this.meters, this.route, this.mechanic});
}
