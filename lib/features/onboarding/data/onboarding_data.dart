import 'package:flutter/material.dart';

import '../../../data/models/models.dart';
import '../../auth/data/countries.dart';

const kCarMakes = ['Toyota', 'Honda', 'Lexus', 'Mercedes-Benz', 'Hyundai', 'Kia', 'Nissan', 'Ford', 'Peugeot', 'Other'];
const kFuelTypes = ['Petrol', 'Diesel', 'Hybrid', 'Electric', 'Gas'];
const kDriverNeeds = [
  'Breakdowns & towing',
  'Servicing & repairs',
  'Tyres',
  'Battery & electrics',
  'Brakes',
  'Learning about cars',
  'Recycling old parts',
];
const kDrivingFrequency = ['Every day', 'A few times a week', 'Weekends only', 'Rarely'];

const kTeamSizes = ['Just me', '2–5 people', '6 or more'];
const kTraining = ['Learned on the job', 'Apprenticeship', 'Trade school or college', 'Brand-certified'];

/// Everything typed or chosen during sign-up, kept in one place so the steps
/// don't lose it when you go back.
class OnboardingData {
  OnboardingData({required this.country});

  UserRole? role;

  // About you
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  Country country;

  // Driver
  String? carMake;
  final carModel = TextEditingController();
  final carYear = TextEditingController();
  String? fuel;
  final needs = <String>{};
  String? drivingFrequency;

  // Mechanic
  final business = TextEditingController();
  final years = TextEditingController();
  final bio = TextEditingController();
  final services = <String>{};
  final price = TextEditingController();
  Place? place;
  double radiusKm = 15;
  String? teamSize;
  String? training;
  bool? ownsScanner;

  void dispose() {
    for (final c in [name, email, phone, password, carModel, carYear, business, years, bio, price]) {
      c.dispose();
    }
  }

  /// The answers worth keeping about each kind of user (not name, email or
  /// phone: those live on the profile).
  Map<String, dynamic> answers() {
    if (role == UserRole.driver) {
      return {
        'car_make': carMake,
        'car_model': carModel.text.trim(),
        'car_year': int.tryParse(carYear.text.trim()),
        'fuel': fuel,
        'needs': needs.toList(),
        'driving_frequency': drivingFrequency,
      }..removeWhere((_, v) => v == null || v == '' || (v is List && v.isEmpty));
    }
    return {
      'team_size': teamSize,
      'training': training,
      'owns_scanner': ownsScanner,
    }..removeWhere((_, v) => v == null);
  }
}
