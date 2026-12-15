/// Authenticated INDIYAFLIX user profile model (phone-first registration).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phoneNumber,
    this.email = '',
    this.countryName = 'Nigeria',
    this.countryFlag = '🇳🇬',
    this.avatarUrl,
    this.bio = 'Indian-Hausa cinema enthusiast',
    this.memberSince,
  });

  final String id;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String countryName;
  final String countryFlag;
  final String? avatarUrl;
  final String bio;
  final DateTime? memberSince;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'IF';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length.clamp(0, 2)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? phoneNumber,
    String? countryName,
    String? countryFlag,
    String? avatarUrl,
    String? bio,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      countryName: countryName ?? this.countryName,
      countryFlag: countryFlag ?? this.countryFlag,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      memberSince: memberSince,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name'] ?? json['fullName'] ?? '',
      phoneNumber: json['phone_number'] ?? json['phoneNumber'] ?? '',
      email: json['email'] ?? '',
      countryName: json['country_name'] ?? json['countryName'] ?? 'Nigeria',
      countryFlag: json['country_flag'] ?? json['countryFlag'] ?? '🇳🇬',
      avatarUrl: json['avatar_url'] ?? json['avatarUrl'],
      bio: json['bio'] ?? 'Indian-Hausa cinema enthusiast',
      memberSince: json['member_since'] != null
          ? DateTime.tryParse(json['member_since'].toString())
          : (json['memberSince'] != null
              ? DateTime.tryParse(json['memberSince'].toString())
              : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'email': email,
      'country_name': countryName,
      'country_flag': countryFlag,
      'avatar_url': avatarUrl,
      'bio': bio,
      'member_since': memberSince?.toIso8601String(),
    };
  }
}
