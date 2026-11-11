# Wafra Admin web portal

Flutter Web shell for the Wafra operations portal. The shell, navigation,
Arabic/English strings and brand palette are in place. Pages are still
placeholders; there is no portal data access or write UI in this stage.

## Status

- **Not production-ready.** Authentication is implemented, but every portal
  page is still a placeholder.
- The only network calls are to Supabase Auth: password sign-in, TOTP
  enrolment/challenge and sign-out. The setup screen makes **no network calls**.
- The browser uses only the Supabase **publishable** key supplied at build time
  with `--dart-define`. A `service_role` key must never be placed in this
  project or committed.
- Portal routes render only after Supabase reports `aal2`. The database is the
  real gate: `portal_require_permission` raises `mfa_required` on `aal1`.

## Run

Get the local API URL and publishable/anon key from `supabase status`. Use the
publishable key only, never the service-role key.

```powershell
cd web
flutter pub get
flutter run -d chrome `
  --dart-define=SUPABASE_URL=http://127.0.0.1:54321 `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<local-publishable-key>
```

If either define is missing or the URL is invalid, the app shows a setup screen
and does not create a Supabase client.

The local owner is created with `supabase/scripts/seed_local_owner.ps1` after
`supabase db reset`. Its password comes from the gitignored root `.env`
(`WAFRA_LOCAL_OWNER_PASSWORD`); see `.env.example`.

## Authentication and session timing

- Sign in with email and password.
- If the account has no verified TOTP factor, the portal shows a QR code and
  secret to enrol an authenticator app.
- If a verified factor exists, the portal asks for the 6-digit TOTP code.
- Only `aal2` reaches the shell.
- Idle warning at **25 minutes**, automatic sign-out at **30 minutes**.
- Absolute session lifetime is **8 hours** from sign-in, checked on every
  navigation and by the session ticker.
- The idle timer is held in memory only. A page reload starts a new idle timer;
  the absolute lifetime uses the server-side sign-in time when available.
- These timers are portal behaviour. They do not change the global Supabase
  auth settings, which the mobile app also uses.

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
