/// One registered account, as kept on the phone and on the server.
class UserRecord {
  final String name;
  final String? phone; // null for an account made with Google
  final String? email;
  final String role; // the profile type picked at sign-up
  final DateTime createdAt;
  final String? legalName; // name as on the ID, optional
  final String? gender; // 'Male', 'Female', 'Other' or 'Prefer not to say'

  const UserRecord({
    required this.name,
    this.phone,
    this.email,
    required this.role,
    required this.createdAt,
    this.legalName,
    this.gender,
  });

  UserRecord copyWith(
          {String? name,
          String? phone,
          String? email,
          String? legalName,
          String? gender}) =>
      UserRecord(
        name: name ?? this.name,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        role: role,
        createdAt: createdAt,
        legalName: legalName ?? this.legalName,
        gender: gender ?? this.gender,
      );

  /// The server document ID: the phone number, or the email for Google accounts.
  String get id => phone ?? email!.toLowerCase();

  bool matches({String? phone, String? email}) =>
      (phone != null && this.phone == phone) ||
      (email != null &&
          this.email != null &&
          this.email!.toLowerCase() == email.toLowerCase());

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'email': email,
        'role': role,
        'createdAt': createdAt.toIso8601String(),
        'legalName': legalName,
        'gender': gender,
      };

  factory UserRecord.fromJson(Map<String, dynamic> m) => UserRecord(
        name: m['name'] as String,
        phone: m['phone'] as String?,
        email: m['email'] as String?,
        role: (m['role'] as String?) ?? 'Commuter',
        createdAt: DateTime.tryParse(m['createdAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        legalName: m['legalName'] as String?,
        gender: m['gender'] as String?,
      );
}
