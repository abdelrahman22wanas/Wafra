/// Build-time configuration for the admin portal.
///
/// The browser receives only the Supabase URL and publishable key. The
/// service-role key must never be passed to this project or committed.
class PortalConfig {
  const PortalConfig({
    required this.supabaseUrl,
    required this.publishableKey,
  });

  const PortalConfig.fromEnvironment()
      : supabaseUrl = const String.fromEnvironment('SUPABASE_URL'),
        publishableKey =
            const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  final String supabaseUrl;
  final String publishableKey;

  String get trimmedUrl => supabaseUrl.trim();

  String get trimmedKey => publishableKey.trim();

  bool get hasUrl => trimmedUrl.isNotEmpty;

  bool get hasKey => trimmedKey.isNotEmpty;

  bool get hasValidUrl {
    final uri = Uri.tryParse(trimmedUrl);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// Both defines are present and the URL is a usable HTTP(S) origin.
  bool get isConfigured => hasUrl && hasKey && hasValidUrl;

  List<PortalConfigIssue> get issues => <PortalConfigIssue>[
        if (!hasUrl) PortalConfigIssue.missingUrl,
        if (hasUrl && !hasValidUrl) PortalConfigIssue.invalidUrl,
        if (!hasKey) PortalConfigIssue.missingKey,
      ];
}

enum PortalConfigIssue {
  missingUrl,
  invalidUrl,
  missingKey,
}
