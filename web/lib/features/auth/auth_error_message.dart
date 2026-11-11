import '../../l10n/generated/app_localizations.dart';
import 'portal_auth_client.dart';

String portalAuthErrorMessage(
  AppLocalizations l10n,
  PortalAuthError? error,
) {
  return switch (error) {
    PortalAuthError.invalidCredentials => l10n.portalAuthInvalidCredentials,
    PortalAuthError.invalidCode => l10n.portalAuthInvalidCode,
    PortalAuthError.generic => l10n.portalAuthGenericError,
    null => '',
  };
}
