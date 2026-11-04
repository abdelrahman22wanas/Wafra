import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/config/env.dart';
import 'features/auth/application/auth_providers.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Env.assertReleaseSafe();

  // Read the first-launch flag and any saved session once, before the first
  // frame, so router guards in app_router.dart can stay synchronous.
  final repository = LocalAuthRepository();
  final onboardingSeen = await repository.loadOnboardingSeen();
  final session = await repository.loadSession();

  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        appBootstrapProvider.overrideWithValue(
          AppBootstrapData(onboardingSeen: onboardingSeen, session: session),
        ),
      ],
      child: const WafraApp(),
    ),
  );
}
