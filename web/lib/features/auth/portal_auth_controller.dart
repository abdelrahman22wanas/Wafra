import 'dart:async';

import 'package:flutter/foundation.dart';

import 'portal_auth_client.dart';
import 'portal_clock.dart';

enum PortalAuthStage {
  starting,
  signedOut,
  enrollmentRequired,
  challengeRequired,
  noAccess,
  accessCheckFailed,
  ready,
}

enum PortalSignOutReason {
  idleTimeout,
  absoluteTimeout,
  sessionUnverifiable,
  user,
}

/// Owns the portal auth state machine and the in-memory session timers.
///
/// Only [PortalAuthStage.ready] may render portal pages, and it is reached only
/// after Supabase reports `aal2`. The database remains the real gate:
/// `portal_require_permission` rejects `aal1` even if this widget state were
/// bypassed.
class PortalAuthController extends ChangeNotifier {
  PortalAuthController({
    required this.client,
    required this.clock,
    this.idleWarningAfter = const Duration(minutes: 25),
    this.idleTimeoutAfter = const Duration(minutes: 30),
    this.absoluteLifetime = const Duration(hours: 8),
    this.tickInterval = const Duration(seconds: 15),
  });

  final PortalAuthClient client;
  final PortalClock clock;
  final Duration idleWarningAfter;
  final Duration idleTimeoutAfter;
  final Duration absoluteLifetime;
  final Duration tickInterval;

  PortalAuthStage _stage = PortalAuthStage.starting;
  PortalAuthError? _error;
  PortalTotpEnrollment? _enrollment;
  PortalSignOutReason? _signOutReason;
  String? _email;
  bool _busy = false;
  bool _idleWarning = false;
  bool _initialized = false;
  bool _disposed = false;
  DateTime? _signedInAt;
  DateTime? _lastActivity;
  Timer? _ticker;

  PortalAuthStage get stage => _stage;

  PortalAuthError? get error => _error;

  PortalTotpEnrollment? get enrollment => _enrollment;

  PortalSignOutReason? get signOutReason => _signOutReason;

  String? get email => _email;

  bool get isBusy => _busy;

  bool get idleWarning => _idleWarning;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    try {
      final restored = await client.restoreSession();
      if (!restored) {
        _setStage(PortalAuthStage.signedOut);
        return;
      }
      await _evaluateSession();
    } catch (_) {
      _resetSession();
      _setStage(PortalAuthStage.signedOut);
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    _error = null;
    _signOutReason = null;
    _busy = true;
    _notify();

    try {
      await client.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      _signedInAt = clock.now();
      _email = email.trim();
      await _evaluateSession();
    } on PortalAuthException catch (error) {
      _error = error.error;
      _resetSession();
      _setStage(PortalAuthStage.signedOut);
    } catch (_) {
      _error = PortalAuthError.generic;
      _resetSession();
      _setStage(PortalAuthStage.signedOut);
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> retryEnrollment() async {
    if (_stage != PortalAuthStage.enrollmentRequired) {
      return;
    }
    await _beginEnrollment();
  }

  Future<void> verifyEnrollment(String code) async {
    final enrollment = _enrollment;
    if (enrollment == null) {
      return;
    }

    _error = null;
    _busy = true;
    _notify();

    try {
      await client.verifyTotpEnrollment(
        factorId: enrollment.factorId,
        code: code.trim(),
      );
      _enrollment = null;
      await _evaluateSession();
    } on PortalAuthException catch (error) {
      _error = error.error;
    } catch (_) {
      _error = PortalAuthError.generic;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> verifyChallenge(String code) async {
    _error = null;
    _busy = true;
    _notify();

    try {
      await client.challengeTotp(code: code.trim());
      await _evaluateSession();
    } on PortalAuthException catch (error) {
      _error = error.error;
    } catch (_) {
      _error = PortalAuthError.generic;
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// Retries a failed `portal_me` check after a network or server error.
  Future<void> retryAccessCheck() async {
    if (_stage != PortalAuthStage.accessCheckFailed) {
      return;
    }

    _error = null;
    _busy = true;
    _notify();

    try {
      await _evaluateSession();
    } catch (_) {
      _stopTicker();
      _setStage(PortalAuthStage.accessCheckFailed);
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> signOut({PortalSignOutReason? reason}) async {
    _resetSession();
    _signOutReason = reason;
    _setStage(PortalAuthStage.signedOut);
    try {
      await client.signOut();
    } catch (_) {
      // The local state is already signed out; a failed revoke must not keep
      // the portal open.
    }
  }

  /// Checks the absolute lifetime and idle timeout.
  ///
  /// Returns false when navigation must not proceed. Called by the shell on
  /// every navigation and by the periodic ticker.
  bool checkSession() {
    if (_stage != PortalAuthStage.ready) {
      return false;
    }

    final now = clock.now();
    final signedInAt = _signedInAt;
    if (signedInAt != null && !now.isBefore(signedInAt.add(absoluteLifetime))) {
      unawaited(signOut(reason: PortalSignOutReason.absoluteTimeout));
      return false;
    }

    final lastActivity = _lastActivity;
    final idle = lastActivity == null ? Duration.zero : now.difference(lastActivity);
    if (idle >= idleTimeoutAfter) {
      unawaited(signOut(reason: PortalSignOutReason.idleTimeout));
      return false;
    }

    final warning = idle >= idleWarningAfter;
    if (warning != _idleWarning) {
      _idleWarning = warning;
      _notify();
    }

    return true;
  }

  /// Records user activity and clears the idle warning.
  void recordActivity() {
    if (_stage != PortalAuthStage.ready) {
      return;
    }
    if (!checkSession()) {
      return;
    }

    _lastActivity = clock.now();
    if (_idleWarning) {
      _idleWarning = false;
      _notify();
    }
  }

  Future<void> _evaluateSession() async {
    final session = await client.readSession();
    _email = session.email;

    if (!session.signedIn) {
      _resetSession();
      _setStage(PortalAuthStage.signedOut);
      return;
    }

    // A restored session must carry the server-side password sign-in time.
    // Without it the absolute lifetime cannot be enforced, so fail closed
    // instead of silently starting a new 8-hour window.
    if (_signedInAt == null) {
      final serverSignedInAt = session.signedInAt;
      if (serverSignedInAt == null) {
        await signOut(reason: PortalSignOutReason.sessionUnverifiable);
        return;
      }
      _signedInAt = serverSignedInAt;
    }

    if (session.level == PortalAssuranceLevel.aal2) {
      await _checkPortalAccess();
      return;
    }

    _stopTicker();
    if (session.hasVerifiedTotp) {
      _setStage(PortalAuthStage.challengeRequired);
    } else {
      _setStage(PortalAuthStage.enrollmentRequired);
      await _beginEnrollment();
    }
  }

  Future<void> _checkPortalAccess() async {
    PortalAccessResult access;
    try {
      access = await client.checkPortalAccess();
    } catch (_) {
      _stopTicker();
      _setStage(PortalAuthStage.accessCheckFailed);
      return;
    }

    switch (access) {
      case PortalAccessResult.granted:
        _lastActivity = clock.now();
        _idleWarning = false;
        _setStage(PortalAuthStage.ready);
        _startTicker();
        return;
      case PortalAccessResult.mfaRequired:
        _stopTicker();
        _setStage(PortalAuthStage.challengeRequired);
        return;
      case PortalAccessResult.denied:
        _stopTicker();
        _setStage(PortalAuthStage.noAccess);
        return;
      case PortalAccessResult.retryable:
        _stopTicker();
        _setStage(PortalAuthStage.accessCheckFailed);
        return;
    }
  }

  Future<void> _beginEnrollment() async {
    _error = null;
    _busy = true;
    _notify();

    try {
      _enrollment = await client.enrollTotp();
    } on PortalAuthException catch (error) {
      _error = error.error;
    } catch (_) {
      _error = PortalAuthError.generic;
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(tickInterval, (_) => checkSession());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _resetSession() {
    _stopTicker();
    _signedInAt = null;
    _lastActivity = null;
    _idleWarning = false;
    _enrollment = null;
  }

  void _setStage(PortalAuthStage stage) {
    if (_stage == stage) {
      return;
    }
    _stage = stage;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTicker();
    super.dispose();
  }
}
