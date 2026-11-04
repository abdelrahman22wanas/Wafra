# Feature 1 · Sign in and onboarding

Status: **implemented** (screens + router guards). Auth is local/mocked: any Egyptian
mobile passes OTP (`Env.devOtpCode`, default `123456`), one role per account, and
pharmacists must pass a verification gate in the same session.

## User flow

```
Splash (brand reveal) → Onboarding (source of truth) → Login (phone) → OTP →
Role selection → Patient: Home · Pharmacist: Verification pending → Updates (dev: simulate)
```

## Screens

### Splash `/splash`
- Pine background (`AppColors.splashBackground` → theme token), white `wafra_mark` in a
  rounded card.
- Mark draws pin → capsule → check (~900 ms), then fades; honours `AppMotion.reduceMotion`
  (skips animation).
- After ~1150 ms navigate by bootstrap state:
  - `!onboardingSeen` → `/onboarding`
  - `session == null` → `/login`
  - `requiresVerification` → `/pharmacy/pending`
  - pharmacist → `/updates` · patient → `/`.

### Onboarding `/onboarding`
- 3 slides: (1) "Find medicines near you", (2) "Know it is in stock", (3) "A safe
  alternative" (safety copy only — never substitutes).
- Language switcher (`SegmentedButton` ar/en) on the first slide. Skip + next/get-started.
- Calls `onboardingSeenProvider.complete()` → router redirects to login.

### Login `/login`
- Mobile number: `PhoneField` (+20, prefixes 010/011/012/015, 11 digits, accepts
  Arabic-Indic digits).
- Dev hint: "Development build: use code 123456."
- Privacy line links to `Env.privacyPolicyUrl` via url_launcher.
- On valid submit → `/otp` (phone held by `pendingPhoneProvider`).

### OTP `/otp`
- 6 boxes (paste supported), auto-submit. Wrong code / resend with 60 s cooldown.
- `authSessionProvider.signIn(phone, role)` is created **at role selection**, not here.

### Role selection `/role`
- Two cards: Patient (look for medicine) / Pharmacist (update stock). One role per account.
- Sign-in happens here; patient → `/`, pharmacist → `/pharmacy/pending`.

### Verification pending `/pharmacy/pending`
- Static steps (licence review within one working day). Dev-only "Simulate approval"
  button calls `setPharmacyVerified(true)` → routes to `/updates`.

## States
- Splash: brand reveal (reduced-motion path).
- Login/OTP: field validation errors; OTP wrong/resend countdown.
- All auth routes guard: signed-in users are redirected out; unverified pharmacists are
  pinned to `/pharmacy/pending`.

## Data / domain
- `AuthSession { phone, role, pharmacyVerified }` (`features/auth/domain`).
- `LocalAuthRepository` persists `auth_session_v1`, `auth_token_v1`, `onboarding_seen_v1`
  to SharedPreferences; `AuthRepository` keeps the app testable.
- `appBootstrapProvider` seeds router + `main()` before `runApp`.