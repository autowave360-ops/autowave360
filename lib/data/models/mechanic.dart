import 'json_parsing.dart';

const kServiceTypes = <String>[
  'General repair',
  'Engine repair',
  'Battery & electrics',
  'Brakes',
  'Tyres & vulcanising',
  'Towing',
  'AC & cooling',
  'Diagnostics',
  'Oil change',
];

class MechanicSummary {
  final String id;
  final String businessName;
  final String? bio;
  final List<String> services;
  final int minPriceKobo;
  final String baseAddress;
  final double lat;
  final double lng;
  final int yearsExperience;
  final double ratingAvg;
  final int ratingCount;
  final int jobsCompleted;
  final double distanceKm;
  final bool withinBudget;

  const MechanicSummary({
    required this.id,
    required this.businessName,
    this.bio,
    required this.services,
    required this.minPriceKobo,
    required this.baseAddress,
    required this.lat,
    required this.lng,
    required this.yearsExperience,
    required this.ratingAvg,
    required this.ratingCount,
    required this.jobsCompleted,
    required this.distanceKm,
    required this.withinBudget,
  });

  factory MechanicSummary.fromMap(Map<String, dynamic> m) => MechanicSummary(
        id: m['id'] as String,
        businessName: m['business_name'] as String,
        bio: m['bio'] as String?,
        services: ((m['services'] as List?) ?? const []).map((e) => e.toString()).toList(),
        minPriceKobo: jsonInt(m['min_price_kobo']),
        baseAddress: (m['base_address'] as String?) ?? '',
        lat: jsonDouble(m['base_lat']),
        lng: jsonDouble(m['base_lng']),
        yearsExperience: jsonInt(m['years_experience']),
        ratingAvg: (m['rating_avg'] as num?)?.toDouble() ?? 0,
        ratingCount: jsonInt(m['rating_count']),
        jobsCompleted: jsonInt(m['jobs_completed']),
        distanceKm: (m['distance_km'] as num?)?.toDouble() ?? 0,
        withinBudget: (m['within_budget'] as bool?) ?? true,
      );
}

class Review {
  final String id;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final String reviewer;
  final String? serviceType;

  const Review({required this.id, required this.rating, this.comment, required this.createdAt, required this.reviewer, this.serviceType});

  factory Review.fromMap(Map<String, dynamic> m) => Review(
        id: m['id'] as String,
        rating: jsonInt(m['rating']),
        comment: m['comment'] as String?,
        createdAt: jsonDate(m['created_at']),
        reviewer: (m['reviewer'] as String?) ?? 'Driver',
        serviceType: m['service_type'] as String?,
      );
}

/// The mechanic's own workshop profile (onboarding / settings).
class WorkshopProfile {
  final String businessName;
  final String? bio;
  final List<String> services;
  final int minPriceKobo;
  final String baseAddress;
  final double baseLat;
  final double baseLng;
  final int serviceRadiusKm;
  final int yearsExperience;
  final bool isOnline;
  final double ratingAvg;
  final int ratingCount;
  final int jobsCompleted;

  const WorkshopProfile({
    required this.businessName,
    this.bio,
    required this.services,
    required this.minPriceKobo,
    required this.baseAddress,
    required this.baseLat,
    required this.baseLng,
    this.serviceRadiusKm = 15,
    this.yearsExperience = 0,
    this.isOnline = true,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.jobsCompleted = 0,
  });

  factory WorkshopProfile.fromMap(Map<String, dynamic> m) => WorkshopProfile(
        businessName: m['business_name'] as String,
        bio: m['bio'] as String?,
        services: ((m['services'] as List?) ?? const []).map((e) => e.toString()).toList(),
        minPriceKobo: jsonInt(m['min_price_kobo']),
        baseAddress: m['base_address'] as String,
        baseLat: jsonDouble(m['base_lat']),
        baseLng: jsonDouble(m['base_lng']),
        serviceRadiusKm: jsonInt(m['service_radius_km']),
        yearsExperience: jsonInt(m['years_experience']),
        isOnline: (m['is_online'] as bool?) ?? true,
        ratingAvg: (m['rating_avg'] as num?)?.toDouble() ?? 0,
        ratingCount: jsonInt(m['rating_count']),
        jobsCompleted: jsonInt(m['jobs_completed']),
      );

  WorkshopProfile copyWith({bool? isOnline}) => WorkshopProfile(
        businessName: businessName,
        bio: bio,
        services: services,
        minPriceKobo: minPriceKobo,
        baseAddress: baseAddress,
        baseLat: baseLat,
        baseLng: baseLng,
        serviceRadiusKm: serviceRadiusKm,
        yearsExperience: yearsExperience,
        isOnline: isOnline ?? this.isOnline,
        ratingAvg: ratingAvg,
        ratingCount: ratingCount,
        jobsCompleted: jobsCompleted,
      );
}
