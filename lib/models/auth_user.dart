class AuthUser {
  final int? id;
  final String email;
  final String? username;
  final String? firstName;
  final String? lastName;
  final String role;
  final int? universityId;
  final String? universityName;

  const AuthUser({
    this.id,
    required this.email,
    this.username,
    this.firstName,
    this.lastName,
    required this.role,
    this.universityId,
    this.universityName,
  });

  bool get isClubRepresentative =>
      role.toUpperCase() == 'CLUB_REP' || role.toUpperCase() == 'CLUB';

  bool get isStudent => role.toUpperCase() == 'STUDENT';
  bool get isAdmin => role.toUpperCase() == 'ADMIN';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final dynamic rawUniversity = json['university'];
    int? parsedUniversityId;
    String? parsedUniversityName;

    if (rawUniversity is int) {
      parsedUniversityId = rawUniversity;
    } else if (rawUniversity is Map<String, dynamic>) {
      parsedUniversityId = rawUniversity['id'] as int?;
      parsedUniversityName = rawUniversity['name']?.toString();
    }

    return AuthUser(
      id: json['id'] as int?,
      email: (json['email'] ?? '').toString(),
      username: json['username']?.toString(),
      firstName: json['first_name']?.toString(),
      lastName: json['last_name']?.toString(),
      role: (json['role'] ?? 'STUDENT').toString().toUpperCase(),
      universityId: json['university_id'] as int? ?? parsedUniversityId,
      universityName:
          json['university_name']?.toString() ?? parsedUniversityName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'email': email,
      if (username != null) 'username': username,
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      'role': role,
      if (universityId != null) 'university_id': universityId,
      if (universityName != null) 'university_name': universityName,
    };
  }

  String get displayName {
    final fullName = [firstName, lastName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    if (fullName.isNotEmpty) {
      return fullName;
    }
    if (username != null && username!.trim().isNotEmpty) {
      return username!.trim();
    }
    return email;
  }

  AuthUser copyWith({
    int? id,
    String? email,
    String? username,
    String? firstName,
    String? lastName,
    String? role,
    int? universityId,
    String? universityName,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      username: username ?? this.username,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      universityId: universityId ?? this.universityId,
      universityName: universityName ?? this.universityName,
    );
  }
}
