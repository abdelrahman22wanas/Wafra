/// Result of inspecting the current Supabase auth session.
enum PortalAssuranceLevel {
  aal1,
  aal2,
}

class PortalSession {
  const PortalSession({
    required this.signedIn,
    required this.level,
    required this.hasVerifiedTotp,
    required this.email,
    required this.totpFactorId,
    this.signedInAt,
  });

  const PortalSession.signedOut()
      : signedIn = false,
        level = null,
        hasVerifiedTotp = false,
        email = null,
        totpFactorId = null,
        signedInAt = null;

  final bool signedIn;
  final PortalAssuranceLevel? level;
  final bool hasVerifiedTotp;
  final String? email;
  final String? totpFactorId;

  /// Server-side password sign-in time, used to keep the 8-hour absolute
  /// lifetime across a page reload. The timer itself is never persisted.
  final DateTime? signedInAt;
}

/// TOTP enrolment material returned by Supabase Auth.
///
/// The secret and URI are shown to the user once and never logged.
class PortalTotpEnrollment {
  const PortalTotpEnrollment({
    required this.factorId,
    required this.uri,
    required this.secret,
  });

  final String factorId;
  final String uri;
  final String secret;
}

enum PortalAuthError {
  invalidCredentials,
  invalidCode,
  generic,
}

/// Result of asking the database whether the session may enter the portal.
///
/// [denied] covers a missing portal user, an inactive user or any other
/// non-network refusal. The UI must not reveal which one it was.
enum PortalAccessResult {
  granted,
  mfaRequired,
  denied,
  retryable,
}

class PortalAuthException implements Exception {
  const PortalAuthException(this.error);

  final PortalAuthError error;

  @override
  String toString() => 'PortalAuthException(${error.name})';
}

/// The authentication operations the portal needs.
///
/// A fake implementation is used by widget tests; the production
/// implementation wraps `supabase_flutter`.
abstract class PortalAuthClient {
  /// Restores a persisted session, if any. Must not throw when there is none.
  Future<bool> restoreSession();

  Future<void> signInWithPassword({
    required String email,
    required String password,
  });

  /// Reads the current session, AAL and TOTP factors.
  Future<PortalSession> readSession();

  /// Calls `portal_me` and classifies the result without exposing the reason.
  Future<PortalAccessResult> checkPortalAccess();

  /// Creates a new TOTP factor and returns its QR URI and secret.
  Future<PortalTotpEnrollment> enrollTotp();

  /// Verifies the code for a newly enrolled TOTP factor.
  Future<void> verifyTotpEnrollment({
    required String factorId,
    required String code,
  });

  /// Challenges an existing verified TOTP factor with a code.
  Future<void> challengeTotp({required String code});

  Future<void> signOut();
}
