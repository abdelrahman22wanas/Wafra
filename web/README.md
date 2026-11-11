# Wafra Admin web portal

Flutter Web shell for the Wafra operations portal. This stage contains the
layout only: navigation, Arabic/English strings and the brand palette. Every
page is a placeholder.

## Status

- **Not production-ready.** There is no authentication, no data access and no
  Supabase client in this build.
- The shell makes **no network calls**.
- Later stages will talk only to Supabase using the **anon/publishable** key
  supplied at build time with `--dart-define`. A `service_role` key must never
  be placed in this project or committed.

## Run

```powershell
cd web
flutter pub get
flutter run -d chrome
```

## Checks

```powershell
cd web
flutter analyze
flutter test
```

## Notes

- Arabic is the default locale; English is available from the language menu.
- Colours are portal-local constants copied from the mobile theme. The portal
  does not import application code.
- The portal plan lives at `docs/WEB_PORTAL_PLAN.md`.
- Local Supabase: auth config changes in `supabase/config.toml` need
  `supabase stop && supabase start`; `supabase db reset` alone does not reload
  GoTrue.
