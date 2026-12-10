enum UserRole { student, staff, unknown }

/// The signed-in person's profile, stored in `users/{uid}` in Firestore.
class AppUser {
  final String uid;
  final String fullName;
  final String email;
  final UserRole role;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
  });

  bool get isStaff => role == UserRole.staff;
  bool get isStudent => role == UserRole.student;

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? fullName : parts.first;
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      fullName: (data['fullName'] as String?)?.trim().isNotEmpty == true
          ? (data['fullName'] as String).trim()
          : 'CampusCare user',
      email: data['email'] as String? ?? '',
      role: parseRole(data['role']),
    );
  }

  static UserRole parseRole(Object? value) {
    switch (value) {
      case 'student':
        return UserRole.student;
      case 'staff':
        return UserRole.staff;
      default:
        return UserRole.unknown;
    }
  }
}
