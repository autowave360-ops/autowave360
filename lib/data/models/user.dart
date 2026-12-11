enum UserRole { driver, mechanic }

UserRole? roleFromDb(String? s) => switch (s) {
      'driver' => UserRole.driver,
      'mechanic' => UserRole.mechanic,
      _ => null,
    };

class Profile {
  final String id;
  final UserRole? role;
  final String? fullName;
  final String? phone;
  final String? countryCode;
  final String? email;

  const Profile({required this.id, this.role, this.fullName, this.phone, this.countryCode, this.email});

  String get firstName {
    final n = (fullName ?? '').trim();
    return n.isEmpty ? 'there' : n.split(' ').first;
  }

  factory Profile.fromMap(Map<String, dynamic> m, {String? email}) => Profile(
        id: m['id'] as String,
        role: roleFromDb(m['role'] as String?),
        fullName: m['full_name'] as String?,
        phone: m['phone'] as String?,
        countryCode: m['country_code'] as String?,
        email: email,
      );
}
