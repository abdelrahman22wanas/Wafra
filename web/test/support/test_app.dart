import 'package:flutter/widgets.dart';
import 'package:wafra_admin/app.dart';
import 'package:wafra_admin/core/config/portal_config.dart';
import 'package:wafra_admin/features/auth/portal_auth_client.dart';

import '../fakes/fake_portal_clock.dart';

const PortalConfig testPortalConfig = PortalConfig(
  supabaseUrl: 'http://127.0.0.1:54321',
  publishableKey: 'sb_publishable_test',
);

Widget buildTestApp({
  required PortalAuthClient client,
  FakePortalClock? clock,
  PortalConfig config = testPortalConfig,
}) {
  return WafraAdminApp(
    config: config,
    authClient: client,
    clock: clock ?? FakePortalClock(),
  );
}
