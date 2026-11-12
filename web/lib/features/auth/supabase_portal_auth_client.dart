import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'portal_auth_client.dart';

/// Production auth client backed by `supabase_flutter`.
///
/// It only uses the publishable key configured at build time. No portal write
/// RPCs are called from this class.
class SupabasePortalAuthClient implements PortalAuthClient {
  SupabasePortalAuthClient(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> restoreSession() async {
    try {
      if (_client.auth.currentSession != null) {
        await _client.auth.getSession();
        return true;
      }

      // `Supabase.initialize` recovers the persisted session asynchronously.
      // Wait for its initial event (the stream replays it) before deciding.
      try {
        await _client.auth.onAuthStateChange
            .firstWhere(
              (state) => state.event == AuthChangeEvent.initialSession,
            )
            .timeout(const Duration(seconds: 5));
      } on TimeoutException {
        // Fall through to the synchronous check below.
      }

      await _client.auth.getSession();
      return _client.auth.currentSession != null;
    } on AuthException {
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (error) {
      throw PortalAuthException(_mapAuthError(error));
    } catch (_) {
      throw const PortalAuthException(PortalAuthError.generic);
    }
  }

  @override
  Future<PortalSession> readSession() async {
    final session = await _client.auth.getSession();
    if (session == null) {
      return const PortalSession.signedOut();
    }

    final assurance = _client.auth.mfa.getAuthenticatorAssuranceLevel();
    final factors = await _client.auth.mfa.listFactors();
    final totp = factors.totp.isEmpty ? null : factors.totp.first;

    final lastSignIn = session.user.lastSignInAt;
    return PortalSession(
      signedIn: true,
      level: switch (assurance.currentLevel) {
        AuthenticatorAssuranceLevels.aal2 => PortalAssuranceLevel.aal2,
        AuthenticatorAssuranceLevels.aal1 => PortalAssuranceLevel.aal1,
        null => null,
      },
      hasVerifiedTotp: totp != null,
      email: session.user.email,
      totpFactorId: totp?.id,
      signedInAt: lastSignIn == null ? null : DateTime.tryParse(lastSignIn),
    );
  }

  @override
  Future<PortalAccessResult> checkPortalAccess() async {
    try {
      await _client.rpc('portal_me');
      return PortalAccessResult.granted;
    } on PostgrestException catch (error) {
      if (error.code == '42501' && error.message == 'mfa_required') {
        return PortalAccessResult.mfaRequired;
      }
      if (error.code == '42501' || error.code == 'P0002') {
        return PortalAccessResult.denied;
      }
      return PortalAccessResult.retryable;
    } catch (_) {
      return PortalAccessResult.retryable;
    }
  }

  @override
  Future<PortalTotpEnrollment> enrollTotp() async {
    try {
      final factors = await _client.auth.mfa.listFactors();
      for (final factor in factors.all) {
        if (factor.factorType == FactorType.totp &&
            factor.status == FactorStatus.unverified) {
          // An abandoned enrolment cannot be verified later; remove it so the
          // user gets a fresh secret.
          await _client.auth.mfa.unenroll(factor.id);
        }
      }

      final response = await _client.auth.mfa.enroll(
        factorType: FactorType.totp,
        issuer: 'Wafra Admin',
        friendlyName: 'Wafra Admin web',
      );
      final totp = response.totp;
      if (totp == null) {
        throw const PortalAuthException(PortalAuthError.generic);
      }

      return PortalTotpEnrollment(
        factorId: response.id,
        uri: totp.uri,
        secret: totp.secret,
      );
    } on PortalAuthException {
      rethrow;
    } on AuthException catch (error) {
      throw PortalAuthException(_mapAuthError(error));
    } catch (_) {
      throw const PortalAuthException(PortalAuthError.generic);
    }
  }

  @override
  Future<void> verifyTotpEnrollment({
    required String factorId,
    required String code,
  }) async {
    try {
      await _client.auth.mfa.challengeAndVerify(
        factorId: factorId,
        code: code,
      );
    } on AuthException catch (error) {
      throw PortalAuthException(_mapAuthError(error));
    } catch (_) {
      throw const PortalAuthException(PortalAuthError.generic);
    }
  }

  @override
  Future<void> challengeTotp({required String code}) async {
    try {
      final factors = await _client.auth.mfa.listFactors();
      if (factors.totp.isEmpty) {
        throw const PortalAuthException(PortalAuthError.generic);
      }
      await _client.auth.mfa.challengeAndVerify(
        factorId: factors.totp.first.id,
        code: code,
      );
    } on PortalAuthException {
      rethrow;
    } on AuthException catch (error) {
      throw PortalAuthException(_mapAuthError(error));
    } catch (_) {
      throw const PortalAuthException(PortalAuthError.generic);
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  PortalAuthError _mapAuthError(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials') ||
        message.contains('invalid email or password')) {
      return PortalAuthError.invalidCredentials;
    }
    if (message.contains('totp') ||
        message.contains('invalid code') ||
        message.contains('mfa')) {
      return PortalAuthError.invalidCode;
    }
    return PortalAuthError.generic;
  }
}
