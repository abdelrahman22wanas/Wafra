# Wafra (وفرة) — progress report

Date: 2026-11-06 · Flutter 3.47.6 / Dart 3.13.5 · Windows

## Situation in one line
The app compiles, analyzes clean, passes all 373 tests, covers **Features 1–7**
plus **Stage 1 (exact-only equivalents)** and **Stage 2 (Phase B: bidi names,
English search, catalog schema v2, dose-safe parsing)**, and is packaged for a
closed pre-pilot: permanent Android id, bundled Cairo font, launcher icon and
privacy-policy drafts.
## What the app is
Wafra helps people in Egypt find out-of-stock medicine (pilot: Kafr Az-Zayyat).
Arabic default, RTL-first, English parity. Phase 1 ships real medicine data
(Egyptian drug database, CC0) with **labelled mock pharmacies and stock**. No
Firebase, one flavour, `--dart-define` env, maps are list-only
("Open in Google Maps").

## Roadmap state
| # | Feature | Status |
|---|---------|--------|
| 1 | Sign in + onboarding (splash, onboarding, phone login, OTP, role, verification pending) | **Done** |
| 2 | Search + availability + medicine page (home, live suggestions, filters, in/out-of-stock states, equivalents, About/Data) | **Done** |
| 2b | Real drug catalog (bundled SQLite, FTS5 English/Arabic search, curation, docs) | **Done** |
| 3 | Pharmacy details + "Report wrong stock" | **Done** (revised: patient reports = disputes) |
| 4 | Alerts + saved | **Done** (local-only; see `docs/ux/feature-4.md`) |
| 5 | Barcode scanner | **Done** (personal device-only links; see `docs/ux/feature-5.md`) |
| 6 | Pharmacy tools (stock quick update, hours) | **Done** (see `docs/ux/feature-6.md`) |
| 7 | Shared components gallery + golden tests | **Done** (goldens are platform-specific) |

## Done so far

### Baseline
- Removed broken `test/widget_test.dart`; added `flutter_svg`.
- `flutter analyze` clean · `flutter test` green · `flutter build apk --debug` works.
- Deleted an old broken export, cleaned catalog providers.

### Feature 1 — auth
- Core: `arabic_numbers`, `validators` (Egyptian phones), `PhoneField`, `OtpField`.
- Auth: `AuthSession{phone, role, pharmacyVerified}`, `AuthRepository` /
  `LocalAuthRepository`, `appBootstrapProvider`, onboarding / pending-phone controllers.
- Screens: Splash (brand reveal), Onboarding (3 slides + language), Login, OTP,
  Role selection, Verification pending (dev simulate-approval).
- Router: role-based `StatefulShellRoute` tabs + redirect guards; `main()` bootstraps
  before `runApp`.
- Profile: theme/language pickers, privacy link, mock delete-account.
- Spec: `docs/ux/feature-1.md`.

### Feature 2 — search & availability
- Home: brand header + logo, search entry, recents, common-medicine chips, safety note.
- Search: live suggestions (highlighted match + "500 mg · Tablet · 20"), filters
  (In stock / Open now), barcode button opening the scanner (Feature 5),
  ingredient-only fallback.
- Medicine page: facts + reference price, in-stock pill vs out-of-stock card,
  "Ask your pharmacist" chip, "Set restock alert", nearest list + List/Map toggle,
  muted *Unconfirmed* section, equivalents under the medical notice, Data & sources link.
- About/Data screen `/about`.
- New widgets: `FreshnessLabel`, `AlternativeCard`, `AppFilterChip` + `FilterChipsRow`,
  `SearchPharmacyCard`.
- New providers: `equivalentOptionsProvider`, `restockAlertsProvider`;
  `Medicine` gained `packSize` + `referencePriceEgp`.
- Spec: `docs/ux/feature-2.md`.

### Feature 2b — real drug catalog
- `tool/build_drug_db.dart` → `assets/db/drugs_v1.db` + manifest + quality report
  from the Egyptian drug database (CC0): 25,070 source rows, 25,066 kept.
- Runtime data layer on `package:sqlite3` + `path_provider` (drift dropped); the
  asset is copied on first run and FTS5 is probed with an indexed-`LIKE` fallback.
- Arabic-normalised offline search; `commonMedicinesProvider` curates the home
  rail from `assets/mock/top_medicines.json`.
- Curation: `rx_overrides.json` (RxStatus stays `unknown` unless listed) and
  `equivalence_overrides.json` (exclusions + preferred brand).
- About screen shows the dataset credit, updated date and source link.
- `docs/DATA_QUALITY.md` records counts and parse coverage.

### Feature 3 — pharmacy details + "Report wrong stock"
- `PharmacyCard` opens `PharmacyDetailsPage` (`/pharmacy/:pharmacyId`): header
  (name, address, distance + hours, Call / Directions), an **In stock here** list
  and a per-pharmacy medicine lookup showing each match's reported stock.
- `ReportSheet` modal (`core/widgets`): reason options (`Not there` / `Wrong item`
  / `Closed`) + optional note + privacy hint + in-sheet thank-you. Records a
  `PharmacyDispute` (never a status), bumps `stockVersionProvider`.
- **Revision:** a patient report is now a `PharmacyDispute`, not a
  `PharmacyStockUpdate`. It never sets/refreshes a status or promotes a tier — it
  marks the record **Needs check** and lowers the reliability input to
  `RankingConfig.disputedReliability` (0.25), expiring after 48 h
  (`RankingConfig.disputeExpiry`). A confirmed pharmacist update clears it. One
  report per device per day (`anonymousInstallIdProvider`). Disputed records are
  excluded from the main in-stock count but still listed.
- New provider `pharmacyMedicinesProvider` (+ `kPharmacyMedicineSearchLimit`) and
  new l10n keys (EN + AR). New files: `stock_dispute.dart`, `stock_types.dart`. `SearchPharmacyCard` gains an optional report action.
- Spec: `docs/ux/feature-3.md`.

### Feature 4 — alerts + saved
- Local restock alerts (radius, follow/unfollow, 24 h repeat window, local
  notification service) and saved medicines/pharmacies. Alerts only fire for
  stock changes made on this device (labelled); a push backend is later.
- Spec: `docs/ux/feature-4.md`.

### Feature 5 — barcode scanner
- EAN-13/EAN-8/UPC-A/Code 128 scanning (MLKit), manual entry, personal
  device-only links, link/unlink pages, `linked=1` medicine chip.
- Spec: `docs/ux/feature-5.md`.

### Feature 6 — pharmacy tools
- Verified-pharmacist portal: own-stock quick update with undo, needs-check
  reports inbox, opening-hours editor with overnight periods and validation,
  offline queue + sync.
- Spec: `docs/ux/feature-6.md`.

### Feature 7 — design system
- Token audit, new components (`OfflineBanner`, skeletons, `TrustBadge`,
  `RatingStars`, `LanguageSwitcher`, `SuccessCheck`, `PressScale`,
  `StaggeredEntrance`), shared-axis transitions, dev gallery, 76 component
  goldens plus 6 bidi goldens (82 total) and accessibility/reduced-motion/2.0×
  text-scale tests.

### Stage 1 — exact-only equivalents
- Equivalents require an identical active-ingredient set, an overlapping form
  and an overlapping normalised strength; combination products must have a
  parsed strength-component count equal to the ingredient count. Related
  products ("Same ingredient, different strength or form. Ask your
  pharmacist.") are a separate list and are never counted in "N equivalents are
  in stock".

### Stage 2 (Phase B) — bidi, English search, data quality
- **Bidi-safe names**: `DrugName` / `DrugName.rich` force LTR for the name while
  the layout stays RTL; `isolateLtr()` wraps names embedded in sentences,
  notifications and semantics. Applied to every surface that shows a medicine
  name.
- **English normalisation**: case/punctuation ignored, `gm`→`g`, numbers joined to
  units, so `augmentin 1g` = `augmentin 1 gm` = `AUGMENTIN 1 GM 14 F.C. TABS.`;
  `F.C.` = `FC`; mixed `بانادول 500` works. Rank: exact brand → brand prefix →
  brand / name / display contains → ingredient → Arabic alias → token-only.
- **Schema v2 / rebuild**: 25,070 source rows → **25,066 kept**; `user_version` and
  manifest `schemaVersion` = 2; `kCatalogDataVersion` = 3 (bumped after the
  dose/casing rebuild). Rows without a scientific name show no ingredient line;
  unparsed strength/form products show the cleaned English raw name. Recent
  searches migrated from `recent_searches_v1` to `recent_searches_v2` with English
  display names.
- **Dose-safe parsing**: European thousands separators are read as thousands only
  for IU/UI/MCG counts — `50.000 I.U.` → `50000 iu`, `10.000 MCG` → `10000 mcg` —
  while real decimals stay decimal (`1.102G` → `1102 mg`, `3.125MG`). Unit
  conversions (`1.2G` → `1200 mg`, `1 GM` → `1000 mg`) and the display-name units
  (`MIU`, `KG`, hyphenated brands) are covered by tests. 43 thousands-count tokens
  audited with 0 wrong; unparseable doses stay as text, never a guessed number.

### Tests (373 passing)
- Auth providers, validators/phone, search (filters + ingredient-only), equivalents,
  catalog repository, ranking, medicine matching, Rx safety, widget tests for the new
  Feature 2 components, smoke tests (signed-in patient boots shell / first launch).
- Feature 2b: name parsing, Arabic normalisation, bundled-DB golden tests (FTS5,
  Arabic/English/ingredient search, display name), repository Rx overrides, and a
  200-row build-tool fixture test.
- Feature 3: report sheet records a dispute (reason) without changing the confirmed
  stock; daily limit; pharmacy detail page lists matches. Ranking: a dispute never
  promotes a tier, unknown stays unknown, 48 h expiry, reliability-only regression;
  repository daily limit and pharmacist-clears-dispute.
- Features 4–7: alerts repository/page, barcode flow/scanner, saved items, portal
  providers, 76 component goldens, accessibility (44 dp targets, contrast, 2.0×
  text scale), reduced motion and 2.0× button-row tests.
- Stage 2: bidi widget tests and 6 RTL goldens (long / digits / slash), recent-search
  v1→v2 migration, English search normalisation (`1g` / `1 gm` / `F.C.` / `FC` /
  mixed Arabic + digits), data-quality DB assertions, `cleanDisplayName`, and the
  build tool's schema-v2 fixture checks.
- Stage 2 follow-up: thousands-separator IU/MCG parsing, decimal G/MG preservation,
  `1.2G` → `1200 mg`, leading-number hyphen brands, `MIU`/`KG` and hyphen casing,
  and same-brand `MedicineTile` pairs (Augmentin 625 mg vs 1 g; Nebcin 20 mg/2 ml
  vs 80 mg/2 ml). 82 goldens pass without regeneration.

## Verification (latest)
- `flutter analyze` → No issues found
- `flutter test` → 373/373 passed
- `flutter test test/golden` → 82/82 passed (no `--update-goldens`)
- `flutter build apk --debug` → built; APK contains `lib/{arm64-v8a,armeabi-v7a,x86_64}/libsqlite3.so`
  and the `drugs_v1.db` + curation JSON assets, confirming `package:sqlite3` native assets bundle.
- Release APKs (`flutter build apk --release --split-per-abi
  --dart-define=ALLOW_MOCKS_IN_RELEASE=true`): armeabi-v7a **34,671,334 B**
  (33.1 MB), arm64-v8a **38,801,522 B** (37.0 MB), x86_64 **41,259,114 B**
  (39.3 MB). Bundled catalog: 30,945,280 B; `kCatalogDataVersion` 3.
- Release manifest (`aapt2 dump permissions` on the arm64-v8a APK):
  `CAMERA`, `POST_NOTIFICATIONS`, `VIBRATE`, `INTERNET`,
  `ACCESS_NETWORK_STATE`, plus the app-internal
  `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. `INTERNET` and
  `ACCESS_NETWORK_STATE` are merged from Google ML Kit’s
  `transport-backend-cct` diagnostics dependency; Wafra’s Dart code makes no
  network calls. Disclosed in both privacy drafts; removing the dependency is an
  open privacy decision.

## How to run / check
```
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run        # emulator: Medium_Phone AVD (emulator-5554)
```
Manual flow to try: sign in → OTP `123456` → role → search "بانادول" / "panadol" /
"augmentin 1g" (highlighted suggestion) → medicine page (fresh stock + muted
stale section) → toggle restock alert →
"Search by active ingredient" fallback → Pharmacies tab → open a pharmacy →
see "In stock here" → search a medicine → "Report wrong stock" → choose a reason
(record marked "Needs check").

## Rules enforced (unchanged)
- Never auto-substitute medicine; medical notice on every alternative.
- Unknown Prescription status never shown as OTC.
- Ranking/weights untouched and no payment term (ask before changing).
- No hard-coded colours/sizes/strings in feature code (tokens + ARB).
- Status never colour alone; contrast ≥ 4.5:1; targets ≥ 44 dp; min text 12 sp;
  works at 200% text scale; directional insets; reduced motion respected.
- Every data screen has loading / empty / error / offline / stale states.
- Clean architecture per feature (data / domain / presentation), mock repos, Riverpod.

## Pre-pilot packaging (2026-11-06)
- Android `applicationId` / `namespace` **`io.github.abdelrahman22wanas.wafra`**
  (from the owner's GitHub username; no owned domain). Kotlin source moved and
  the manifest activity updated. This id is permanent — reuse it as the iOS
  bundle id.
- **Cairo** 400/600/800 bundled in `assets/fonts/` (SIL OFL) and declared in
  `pubspec.yaml`; `AppTypography.fontFamily = 'Cairo'`. The golden harness pins
  its own registered system font, so **no golden pixels changed**: 82/82 still
  pass without `--update-goldens`.
- **Launcher icon**: white pin on the Pine rounded square, generated from
  `assets/logo/wafra_mark.svg` by `tool/generate_launcher_icons.py`; legacy,
  round and adaptive (`mipmap-anydpi-v26`).
- **Privacy drafts**: `docs/PRIVACY_POLICY_en.md` and `_ar.md` enumerate every
  stored key and Android permission from the code and the merged release
  manifest, including the ML Kit network permissions. `Env.privacyPolicyUrl` is
  the placeholder `https://example.com/wafra/privacy`.
- **Release build**: armeabi-v7a **34,671,334 B**, arm64-v8a **38,801,522 B**,
  x86_64 **41,259,114 B**; version `0.1.4+5`. The merged manifest adds
  `INTERNET` and `ACCESS_NETWORK_STATE` from Google ML Kit’s
  `transport-backend-cct` dependency (via `mobile_scanner`); Wafra code makes no
  network calls. Both privacy drafts disclose this and ML Kit’s diagnostic
  metrics.
- No ranking, safety or privacy behaviour changed.

## Blocked / ask-first items
- The “Delete account” dialog says it clears all local data, but
  `AuthRepository.wipeLocalData()` clears only the session and onboarding flag.
  Fix the wipe (or the copy) before publishing the privacy policy.
- The release APK requests `INTERNET` and `ACCESS_NETWORK_STATE` via Google ML
  Kit’s `transport-backend-cct` dependency. Wafra code makes no network calls;
  the privacy drafts disclose ML Kit metrics. Decide whether to keep the
  dependency or remove/disable it before publishing (requires re-testing the
  scanner).
- Replace the controller/contact placeholders in the privacy drafts and host
  them at `Env.privacyPolicyUrl` before publishing.
- `package:sqlite3` native assets bundle in a release APK — confirmed (release APK
  contains `libsqlite3.so` for all three ABIs).
- Safety/privacy/ranking changes — always ask first.
- Release APKs are signed with the debug key; create a release keystore before
  distributing outside the closed pilot.

## Next step
Features 1–7 and Stage 1/Stage 2 are done and the pre-pilot build is tagged
`pre-pilot-1`. Future work: a push backend so Feature 4 alerts fire across
devices, a verified barcode mapping service so Feature 5 links are not just
personal/device-only, and a backend that binds pharmacy accounts to real
pharmacies so Feature 6 edits/reports/hours sync.