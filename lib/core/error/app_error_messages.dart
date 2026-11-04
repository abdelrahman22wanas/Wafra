import '../../l10n/generated/app_localizations.dart';
import 'app_exception.dart';

/// Maps an [AppErrorType] (or arbitrary error) to a localized user message.
extension AppErrorTypeL10n on AppErrorType {
  String message(AppLocalizations l10n) {
    switch (this) {
      case AppErrorType.network:
        return l10n.errorNetwork;
      case AppErrorType.timeout:
        return l10n.errorTimeout;
      case AppErrorType.unauthorized:
        return l10n.errorUnauthorized;
      case AppErrorType.notFound:
        return l10n.errorNotFound;
      case AppErrorType.server:
        return l10n.errorServer;
      case AppErrorType.validation:
        return l10n.errorValidation;
      case AppErrorType.unknown:
        return l10n.errorUnknown;
    }
  }
}

/// Best-effort localized message for any thrown object.
String describeError(Object error, AppLocalizations l10n) {
  if (error is AppException) {
    return error.type.message(l10n);
  }
  return l10n.errorUnknown;
}
