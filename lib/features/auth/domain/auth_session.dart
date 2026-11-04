import 'package:flutter/foundation.dart';

import '../../../shared/models/enums.dart';

/// The signed-in identity, or the absence of one (guest).
///
/// One role per account. Pharmacy accounts additionally carry a verification
/// flag: they stay on the "verification pending" screen until an operator (or,
/// in development, the simulate button) verifies them.
@immutable
class AuthSession {
  const AuthSession({
    required this.phone,
    required this.role,
    this.pharmacyVerified = false,
  });

  /// Local Egyptian mobile in `01xxxxxxxxx` form.
  final String phone;
  final UserRole role;

  /// True once a pharmacy account has been verified. Ignored for patients.
  final bool pharmacyVerified;

  bool get isPharmacist => role == UserRole.pharmacist;

  /// True when the account still needs operator verification before it can use
  /// pharmacy-only features.
  bool get requiresVerification => isPharmacist && !pharmacyVerified;

  AuthSession copyWith({
    String? phone,
    UserRole? role,
    bool? pharmacyVerified,
  }) {
    return AuthSession(
      phone: phone ?? this.phone,
      role: role ?? this.role,
      pharmacyVerified: pharmacyVerified ?? this.pharmacyVerified,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AuthSession &&
      other.phone == phone &&
      other.role == role &&
      other.pharmacyVerified == pharmacyVerified;

  @override
  int get hashCode => Object.hash(phone, role, pharmacyVerified);
}
