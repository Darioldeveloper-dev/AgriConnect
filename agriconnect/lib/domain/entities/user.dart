/// User entity - represents a profile in the system
/// Matches the 'profiles' table in Supabase
class User {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? phone;
  final String? bio;
  final String? avatarUrl;
  final String? locationCounty;
  final String? locationSubcounty;
  final bool phonePublic;
  final DateTime createdAt;
  final DateTime updatedAt;

  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
    this.bio,
    this.avatarUrl,
    this.locationCounty,
    this.locationSubcounty,
    this.phonePublic = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create User from Supabase JSON
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      role: UserRole.fromString(json['role'] as String),
      phone: json['phone'] as String?,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      locationCounty: json['location_county'] as String?,
      locationSubcounty: json['location_subcounty'] as String?,
      phonePublic: json['phone_public'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Convert User to JSON for Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role.value,
      'phone': phone,
      'bio': bio,
      'avatar_url': avatarUrl,
      'location_county': locationCounty,
      'location_subcounty': locationSubcounty,
      'phone_public': phonePublic,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Copy with method for immutability
  User copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    String? phone,
    String? bio,
    String? avatarUrl,
    String? locationCounty,
    String? locationSubcounty,
    bool? phonePublic,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      locationCounty: locationCounty ?? this.locationCounty,
      locationSubcounty: locationSubcounty ?? this.locationSubcounty,
      phonePublic: phonePublic ?? this.phonePublic,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isFarmer => role == UserRole.farmer;
  bool get isBuyer => role == UserRole.buyer;
  bool get isAdmin => role == UserRole.admin;
  
  /// Check if user is the super admin (cannot lose admin privileges)
  bool get isSuperAdmin => email == 'kipschir970@gmail.com';
  
  /// Check if user can switch roles freely
  bool get canSwitchRoles => !isSuperAdmin;
}

/// User role enum - matches database enum
enum UserRole {
  farmer('farmer'),
  buyer('buyer'),
  admin('admin');

  final String value;
  const UserRole(this.value);

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere((role) => role.value == value);
  }

  String get displayName {
    switch (this) {
      case UserRole.farmer:
        return 'Farmer';
      case UserRole.buyer:
        return 'Buyer';
      case UserRole.admin:
        return 'Admin';
    }
  }
}
