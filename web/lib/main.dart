import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/portal_config.dart';
import 'features/auth/portal_auth_client.dart';
import 'features/auth/supabase_portal_auth_client.dart';
import 'features/directory/supabase_portal_directory_client.dart';
import 'features/approvals/supabase_portal_approvals_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const config = PortalConfig.fromEnvironment();
  PortalAuthClient? authClient;
  SupabasePortalDirectoryClient? directoryClient;
  SupabasePortalApprovalsClient? approvalsClient;

  if (config.isConfigured) {
    try {
      await Supabase.initialize(
        url: config.trimmedUrl,
        publishableKey: config.trimmedKey,
      );
      authClient = SupabasePortalAuthClient(Supabase.instance.client);
      directoryClient = SupabasePortalDirectoryClient(Supabase.instance.client);
      approvalsClient = SupabasePortalApprovalsClient(Supabase.instance.client);
    } catch (_) {
      // The app shows the setup screen with an initialisation error. Never log
      // the key or any part of the session.
      authClient = null;
    }
  }

  runApp(
    WafraAdminApp(
      config: config,
      authClient: authClient,
      directoryClient: directoryClient,
      approvalsClient: approvalsClient,
    ),
  );
}
