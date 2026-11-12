import 'package:wafra_admin/features/auth/portal_auth_client.dart';

/// Deterministic auth client for widget tests.
class FakePortalAuthClient implements PortalAuthClient {
  FakePortalAuthClient({
    this.hasSession = false,
    this.level,
    this.hasVerifiedTotp = false,
    this.email = 'owner@wafra.local',
    this.failSignIn = false,
    this.failEnrollment = false,
    this.expectedCode = '123456',
    this.signedInAt,
    this.portalAccess = PortalAccessResult.granted,
  });

  bool hasSession;
  PortalAssuranceLevel? level;
  bool hasVerifiedTotp;
  String? email;
  bool failSignIn;
  bool failEnrollment;
  String expectedCode;
  DateTime? signedInAt;
  PortalAccessResult portalAccess;

  int restoreCalls = 0;
  int signInCalls = 0;
  int readSessionCalls = 0;
  int accessCheckCalls = 0;
  int enrollCalls = 0;
  int verifyEnrollmentCalls = 0;
  int challengeCalls = 0;
  int signOutCalls = 0;

  static const PortalTotpEnrollment enrollment = PortalTotpEnrollment(
    factorId: 'factor-1',
    uri: 'otpauth://totp/Wafra%20Admin:owner%40wafra.local'
        '?secret=JBSWY3DPEHPK3PXP&issuer=Wafra%20Admin',
    secret: 'JBSWY3DPEHPK3PXP',
  );

  @override
  Future<bool> restoreSession() async {
    restoreCalls++;
    return hasSession;
  }

  @override
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    if (failSignIn) {
      throw const PortalAuthException(PortalAuthError.invalidCredentials);
    }
    hasSession = true;
    level = PortalAssuranceLevel.aal1;
    this.email = email;
  }

  @override
  Future<PortalSession> readSession() async {
    readSessionCalls++;
    if (!hasSession) {
      return const PortalSession.signedOut();
    }
    return PortalSession(
      signedIn: true,
      level: level,
      hasVerifiedTotp: hasVerifiedTotp,
      email: email,
      totpFactorId: hasVerifiedTotp ? 'factor-1' : null,
      signedInAt: signedInAt,
    );
  }

  @override
  Future<PortalAccessResult> checkPortalAccess() async {
    accessCheckCalls++;
    return portalAccess;
  }

  @override
  Future<PortalTotpEnrollment> enrollTotp() async {
    enrollCalls++;
    if (failEnrollment) {
      throw const PortalAuthException(PortalAuthError.generic);
    }
    return enrollment;
  }

  @override
  Future<void> verifyTotpEnrollment({
    required String factorId,
    required String code,
  }) async {
    verifyEnrollmentCalls++;
    if (code != expectedCode) {
      throw const PortalAuthException(PortalAuthError.invalidCode);
    }
    hasVerifiedTotp = true;
    level = PortalAssuranceLevel.aal2;
  }

  @override
  Future<void> challengeTotp({required String code}) async {
    challengeCalls++;
    if (code != expectedCode) {
      throw const PortalAuthException(PortalAuthError.invalidCode);
    }
    level = PortalAssuranceLevel.aal2;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    hasSession = false;
    level = null;
  }
}
