# Initial Wafra application — features 1–7, real catalog, design system, tests

**Source commit:** `f030102` — *"Phone test, with the app in Arabic: search “panadol”, “augmentin 1g”, “vitamin d 50000”, then open a long-name product and check alerts."*
**Parent:** none (root commit)
**Diff:** 315 files changed, **60,633 insertions**, **0 deletions**
**Type:** initial import of the complete Flutter pilot application

> **History note.** This repository's history is squashed into two commits. `f030102` is
> already an ancestor of `main`, so a branch created from it has nothing to merge. The
> branch for this PR therefore adds this document only; the diff described below is the
> original commit's diff.

---

## 1. What this commit is

This is the initial commit of **Wafra (وفرة)**, a Flutter app that helps people in Egypt
find medicine that is out of stock nearby. It ships:

- the complete patient flow (auth → search → medicine/pharmacy availability → alerts),
- the pharmacy portal (stock updates, patient reports inbox, opening hours),
- barcode scanning and device-local barcode links,
- the full Egyptian drug catalog (25,066 kept rows) built offline into a bundled SQLite DB,
- the design system (tokens, 34 shared widgets, light/dark, RTL/LTR, reduced motion),
- Arabic + English localization (379 keys per language),
- Android and web targets,
- 373 passing tests, including 82 golden images.

Arabic is the default language and the UI is RTL-first with English parity. Phase 1 keeps
pharmacies and stock reports mock (clearly labelled) while medicine data is real (CC0).

### Added / changed / removed at a glance

| Kind | Count | Notes |
| --- | ---: | --- |
| **Added** | **315 files** | Entire application, data pipeline, tests, docs, assets |
| **Changed** | 0 files | Root commit — nothing existed before |
| **Removed** | 0 files | Root commit — nothing existed before |

### Diff by area

| Area | Files | Added | Removed |
| --- | ---: | ---: | ---: |
| `tool/` — DB builder, raw CSV, build stats, SQLite DLL | 5 | +26,120 | 0 |
| `lib/features/` — feature modules | 43 | +9,287 | 0 |
| `lib/core/` — config, theme, utils, widgets | 55 | +6,008 | 0 |
| `test/` — unit, widget, accessibility, smoke | 39 | +5,498 | 0 |
| `lib/l10n/generated/` — generated localizations | 3 | +4,927 | 0 |
| `lib/shared/` — data, domain, models | 22 | +3,472 | 0 |
| root config (`pubspec`, lock, analysis, README, `main.dart`, …) | 10 | +1,491 | 0 |
| `docs/` — data quality, state, progress, UX specs, fixup prompt | 10 | +1,311 | 0 |
| `l10n/` — English + Arabic ARB sources | 2 | +1,109 | 0 |
| `test/golden/` — harness, tests, 82 PNGs | 86 | +536 | 0 |
| `lib/app/` — app widget, providers, router | 3 | +369 | 0 |
| `android/` — Gradle, manifests, resources | 19 | +264 | 0 |
| `assets/` — catalog DB, manifest, mock curation, logo | 10 | +130 | 0 |
| `web/` — index, manifest, icons | 7 | +81 | 0 |
| `lib/main.dart` | 1 | +30 | 0 |
| **Total** | **315** | **+60,633** | **0** |

---

## 2. Detailed additions

### 2.1 App shell, bootstrap and routing

- `lib/main.dart` — entry point, localization delegates, Riverpod `ProviderScope`.
- `lib/app/app.dart` — `MaterialApp.router`, theme/dark theme, locale + direction wiring.
- `lib/app/app_providers.dart` — app-level providers (bootstrap, locale, environment).
- `lib/app/router/app_router.dart` (312 lines) — `go_router` with auth/role guards and a
  `StatefulShellRoute` for the bottom-navigation branches.

Routes registered:

| Route | Screen |
| --- | --- |
| `/splash` | Brand reveal |
| `/onboarding` | 3-slide onboarding + language switcher |
| `/login`, `/otp`, `/role` | Phone login, OTP, role selection |
| `/pharmacy/pending` | Pharmacist verification-pending state |
| `/pharmacy/reports`, `/pharmacy/hours` | Pharmacist tools |
| `/` | Home (shell branch 0) |
| `/search` | Search (shell branch 1) |
| `/pharmacies` | Pharmacies (shell branch 2) |
| `/updates` | Pharmacy stock updates (shell branch 3) |
| `/profile` | Profile (shell branch 4) |
| `/alerts` | Alerts (shell branch 5) |
| `/medicine/:medicineId` | Medicine details |
| `/pharmacy/:pharmacyId` | Pharmacy details |
| `/scan`, `/barcode-link`, `/barcode-links` | Barcode scanner and link management |
| `/about`, `/saved` | About/data sources, saved items |
| `/dev/gallery` | Dev-only design-system gallery (guarded) |

### 2.2 Authentication (Feature 1) — 9 files, +1,205

`lib/features/auth/`:

- `presentation/splash_page.dart`, `onboarding_page.dart`, `login_page.dart`,
  `otp_page.dart`, `role_selection_page.dart`, `verification_pending_page.dart`.
- `application/auth_providers.dart` — Riverpod session/bootstrap providers.
- `data/auth_repository.dart` — local mock auth repository.
- `domain/auth_session.dart` — session/role model.
- Shared `PhoneField` (+20, 010/011/012/015, 11 digits) and `OTPField` (6 boxes, paste).
- Role-based router guards; one role per account; mock OTP from `Env`; privacy link and
  mock delete-account action.

### 2.3 Search and medicine availability (Feature 2) — 1 home + 1 search + 1 details + widgets

- `lib/features/home/presentation/home_page.dart` — brand header/logo, read-only search
  entry, recent searches, common-medicine chips resolved from
  `assets/mock/top_medicines.json`, pinned safety note.
- `lib/features/search/presentation/search_page.dart` (532 lines) — live suggestions with
  highlighted match, 250 ms debounce, In-stock/Open-now filters, Arabic-Indic digit
  handling, recent-search migration, barcode entry point.
- `lib/features/medicines/presentation/medicine_details_page.dart` (826 lines) — facts +
  reference price, in-stock pill vs out-of-stock card, fresh/stale pharmacy lists,
  List/Map toggle, exact equivalents under the medical notice, separate
  "same ingredient, different strength or form" list, restock-alert entry point,
  data/sources link, report-wrong-stock action.
- `lib/features/about/presentation/about_page.dart` — dataset credit, source link,
  update date, medical disclaimer.

Key search/data behaviour:

- English + Arabic normalisation: case/punctuation-insensitive, `gm` → `g`, digits join
  units, tashkeel/alef/ya/ta-marbuta folding, Arabic-Indic digits.
- Match order: exact brand → brand prefix → brand/name/display contains → ingredient →
  Arabic alias → token-only; capped at 30 results.
- Bidi-safe rendering of Latin drug names inside the RTL layout (`DrugName`, `isolateLtr`).

### 2.4 Pharmacy details and patient reports (Feature 3) — 2 files, +579

- `lib/features/pharmacies/presentation/pharmacies_page.dart` — nearby pharmacy list.
- `lib/features/pharmacies/presentation/pharmacy_details_page.dart` (512 lines) — header
  (name, address, distance, hours, Call/Directions), "In stock here" list, per-pharmacy
  medicine lookup, "Report wrong stock" action.
- Patient reports are **disputes**, never stock statuses: reason
  (`notThere` / `wrongItem` / `closed`), "Needs check" marking, reliability downgrade,
  48 h expiry, one report per device per day, cleared by a confirmed pharmacist update.
- `lib/core/widgets/report_sheet.dart` (403 lines) — reason picker, privacy hint,
  in-sheet thank-you; old "In stock / Out of stock" patient options removed by design.

### 2.5 Alerts and saved items (Feature 4) — 6 + 4 files, +1,392

`lib/features/alerts/`:

- `domain/restock_alert.dart` — alert model (radius, timestamps, seen state).
- `domain/alert_matching.dart` — strict matching rules.
- `data/alerts_repository.dart` — persistence (`restock_alerts_v2`,
  `restock_alert_events_v1`, cap 50).
- `application/alerts_providers.dart` — monitor + feed providers.
- `presentation/alerts_page.dart` — following list (edit/delete + Undo) and recent feed.
- `presentation/follow_sheet.dart` — 1/3/5 km radius chips, bell animation respecting
  reduced motion.

Firing rules: confirmed + fresh (≤ 24 h) in-stock/low within radius, never disputed;
one alert per (medicine, pharmacy) per 24 h and never again once seen. Notifications use
`flutter_local_notifications`, channel `wafra_stock_alerts_v1`, text localized at fire
time, no medical advice.

`lib/features/saved/` — saved medicines and pharmacies (hearts), `SavedPage` with two
segments, opened from Alerts and Profile; storage keys `saved_medicines_v1` and
`saved_pharmacies_v1`.

### 2.6 Barcode scanning (Feature 5) — 10 files, +1,574

- `presentation/barcode_scanner_page.dart` (500 lines) — camera via `mobile_scanner`,
  in-app permission explainer, 2 s cooldown, haptics + screen-reader announcement,
  camera lifecycle handling, always-available manual entry (Arabic-Indic digits
  normalised).
- `presentation/barcode_link_page.dart` — search catalog, confirm "matches the box",
  save device-local link.
- `presentation/barcode_links_page.dart` — list/open/remove links.
- `presentation/barcode_unknown_sheet.dart` — never guesses; offers search or linking.
- `domain/barcode.dart`, `domain/barcode_link.dart`, `data/barcode_repository.dart`,
  `application/barcode_providers.dart`, `application/scanner_device.dart` seam,
  `application/mobile_scanner_device.dart`.
- Storage: `barcode_links_v1`. Links are personal, device-only and never change
  alternatives, ranking, stock or Rx status.
- Android `CAMERA` permission plus optional camera/autofocus features.

### 2.7 Pharmacy portal (Feature 6) — 6 files, +1,892

- `application/pharmacy_tools.dart` — the single stock writer; a pharmacist is bound to
  exactly one pharmacy, so writes can only touch that pharmacy.
- `application/portal_providers.dart` — binding, search, reports, hours providers.
- `data/sync_repository.dart` — offline queue (`pharmacy_pending_updates_v1`), optimistic
  writes, oldest-first drain, last-write-wins by client timestamp.
- `presentation/updates_page.dart` (681 lines) — English/Arabic catalog search, recents,
  instant two-tap stock toggle, "Confirm still correct", Undo snackbar, offline banner.
- `presentation/pharmacy_reports_page.dart` — "Needs check" inbox, Confirm/Fix stock,
  pharmacy-only notes, reporter never identified.
- `presentation/pharmacy_hours_page.dart` (449 lines) — seven weekday rows, two periods
  per day, overnight support, night-duty flag, permanently-closed confirmation,
  overlap/equal-time validation, unsaved-changes prompt; hours overlaid on patient-facing
  pharmacy data.

### 2.8 Shared data layer, catalog and domain — 22 files, +3,472

- `data/db/catalog_database.dart` (357 lines) — copies the bundled DB on first run in an
  isolate, probes FTS5 at runtime, falls back to indexed `LIKE`.
- `data/sqlite_catalog_repository.dart` — real medicines from SQLite with mock pharmacies
  and stock.
- `data/catalog_repository.dart` / `catalog_providers.dart` / factory (IO + web).
- `data/mock_catalog.dart`, `data/mock_pharmacies.dart` — 12 mock pharmacies around the
  pilot city and mock stock records.
- `data/curation/rx_overrides.dart`, `equivalence_overrides.dart`, `top_medicines.dart` —
  reviewed Rx overrides, equivalence exclusions/preferred brand, curated home slice.
- `data/pharmacy_hours_store.dart` — persisted hours (`pharmacy_hours_v1`).
- `domain/medicine_matching.dart` — exact alternatives: identical active-ingredient set,
  overlapping form, overlapping normalised strength; combination strength-component count
  must equal ingredient count; unparsed products are never comparable.
- `domain/ranking.dart` — tier/weight configuration; only available stock ranks above
  out-of-stock; stale (> 24 h) ranks below fresh; no payment term.
- `domain/stock_types.dart`, `models/medicine.dart`, `models/opening_hours.dart`,
  `models/stock_dispute.dart`, `models/stock_update.dart`, `models/enums.dart`,
  `models/enums_l10n.dart`.

### 2.9 Drug-name parser and search normaliser

- `lib/core/utils/medicine_parser.dart` (682 lines) — parses strength, dosage form (name
  then route fallback) and pack size; handles decimals, units, European thousands
  separators for IU/UI/MCG, unit conversions, title-cased hyphenated brands, and keeps
  unparseable doses as display text (never a guessed number).
- `lib/core/utils/search_normalizer.dart` — Arabic + English normalisation and stable
  identity IDs for recent-search migration.
- `lib/core/utils/bidi.dart` — `isolateLtr()` (FSI/PDI); `lib/core/widgets/drug_name.dart`
  renders Latin names LTR inside RTL.
- Supporting utils: `arabic_numbers.dart`, `geo_utils.dart`, `relative_time.dart`,
  `time_utils.dart`, `url_utils.dart`, `validators.dart`.

### 2.10 Design system and shared widgets — 55 files in `lib/core/`

Theme tokens:

- `theme/app_colors.dart` (299 lines) — light/dark palette, semantic status colours,
  ≥ 4.5:1 text contrast.
- `theme/app_typography.dart` — spec scale, nothing below 12 sp, Arabic line height +10%.
- `theme/app_spacing.dart` — radii (card 14, button 10), padding 16, icon/illustration
  sizes.
- `theme/motion.dart` — durations/curves and reduced-motion resolution.
- `theme/app_theme.dart` — filled/outlined themes, button min-size fix, snackbar/input
  styling.
- `theme/page_transitions.dart` — shared-axis transitions, RTL-mirrored, fade-only under
  reduced motion.

34 shared widgets, including:

| Group | Widgets |
| --- | --- |
| Status/freshness | `StockStatusBadge`, `FreshnessLabel`, `OpeningStatus`, `TrustBadge`, `RatingStars` |
| Search/medicine | `AppSearchField`, `MedicineTile`, `AlternativeCard`, `SearchPharmacyCard`, `DrugName` |
| Pharmacy | `PharmacyTile`, `PharmacyCard`, `TwoTapStockToggle`, `SyncPendingBadge` |
| Feedback/states | `AppLoader`, `EmptyState`, `ErrorView`, `SkeletonLoader`, `SuccessCheck`, `OfflineBanner` |
| Motion | `PressScale`, `StaggeredEntrance` |
| Forms/actions | `PhoneField`, `OTPField`, `PermissionExplainer`, `ReportSheet`, `SaveHeartButton`, `AlertBellButton`, `LanguageSwitcher` |
| Layout | `SectionHeader`, `InfoRow`, `MedicalNoticeBanner`, `AppFilterChip`/`FilterChipsRow`, barrel `widgets.dart` |

A dev-only gallery (`lib/features/dev/ui_kit_gallery_page.dart`, 602 lines) previews every
component across light/dark, LTR/RTL and 1.0/1.5/2.0 text scale; it is guarded by
`Env.galleryEnabled` and never registered in release.

### 2.11 Configuration, errors and notifications

- `lib/core/config/env.dart` — flavour/`--dart-define` environment, `assertReleaseSafe()`
  refuses mock data/dev OTP in release unless `ALLOW_MOCKS_IN_RELEASE=true`.
- `lib/core/config/constants.dart`, `ranking_config.dart` — limits, radii, ranking weights,
  dispute reliability (0.25), 48 h dispute expiry.
- `lib/core/error/app_exception.dart`, `app_error_messages.dart` — typed errors + localized
  messages.
- `lib/core/notifications/notification_service.dart` (162 lines) — channel setup, immediate
  `show()` only, permission handling.

### 2.12 Localization — 2 ARB sources + 3 generated files, +6,036

- `l10n/app_en.arb` (596 lines) and `l10n/app_ar.arb` (513 lines): **379 keys each**.
- `l10n.yaml`, `lib/l10n/generated/app_localizations.dart`,
  `app_localizations_en.dart`, `app_localizations_ar.dart`.
- Arabic default, RTL-first, English parity; all user-facing strings in ARB files.

### 2.13 Data pipeline, bundled catalog and assets

- `tool/build_drug_db.dart` (534 lines) — builds `assets/db/drugs_v1.db` from the CC0
  Egyptian drug database CSV: parses names, emits `name_norm`, `name_ar_norm`,
  `display_name`, `display_norm`, `search_text`, indexed `search_index`, FTS5 table,
  manifest and quality stats.
- `tool/data/raw/egyptian-drugs.csv` — 25,070 source rows (+25,095 lines).
- `tool/data/raw/db_build_stats.json` — build statistics.
- `assets/db/drugs_v1.db` — **30,945,280 bytes**; 25,070 source → **25,066 kept**
  (4 duplicates).
- `assets/db/drugs_manifest.json` — schema v2, build date `2026-11-03T10:51:50Z`,
  counts: 2,308 without scientific name, 14,548 unparsed strength, 2,622 unparsed form
  after route fallback, 3,355 form via route.
- `assets/mock/rx_overrides.json`, `equivalence_overrides.json`, `top_medicines.json`.
- `assets/logo/wafra_mark.svg`; placeholder `.gitkeep` folders for fonts/icons/images/mock.

### 2.14 Android and web targets

Android:

- `applicationId`/`namespace` `com.example.wafra`, version `0.1.4+5`.
- Java 17, core-library desugaring for `flutter_local_notifications`.
- `POST_NOTIFICATIONS` and `CAMERA` permissions; optional camera/autofocus features.
- Standard launch background/styles, debug/profile manifests, Gradle wrapper/settings.

Web:

- `web/index.html`, `manifest.json`, favicon and PWA icons.

### 2.15 Tests, goldens and verification

- 39 unit/widget/accessibility/smoke test files (+5,498 lines):
  - auth providers, validators/phone;
  - search providers, recent-search migration, normalisation;
  - medicine parser, matching, ranking, Rx safety;
  - catalog repository/database, curation overrides, build-tool fixture;
  - alerts matching/monitor/repository/page;
  - barcode validation/repository/providers/scanner/flows;
  - pharmacy report sheet, portal tools/providers/sync queue;
  - saved repository, opening-hours model;
  - accessibility: 44 dp targets, labels, 4.5:1 contrast, 2.0× text scale;
  - reduced motion: animations settle with zero tickers.
- `test/golden/` — deterministic harness, real Arabic-capable font loader,
  `design_system_golden_test.dart`, `bidi_golden_test.dart`, and **82 PNG goldens**
  (component × light/dark × LTR/RTL, plus bidi cases).
- `test/fixtures/egyptian-drugs-200.csv` — 200-row build fixture.
- Reported verification in `CHANGES.md`: `flutter analyze` clean, **373/373 tests**,
  **82/82 goldens**, debug APK contains `libsqlite3.so` for all ABIs; release APKs
  (mocks allowed): armeabi-v7a 34,335,417 B, arm64-v8a 38,465,605 B,
  x86_64 40,923,201 B.

### 2.16 Documentation added

- `README.md` — product, data, run, rules, design system.
- `CHANGES.md` (396 lines) — full feature/stage history.
- `docs/DATA_QUALITY.md` — dataset source, counts, parse coverage, limitations.
- `docs/PROGRESS_REPORT.md` — status, feature coverage, verification, blocked items.
- `docs/STATE.md` — detailed project state.
- `docs/FIXUP_PROMPT.md` — historical continue-from-here prompt.
- `docs/ux/feature-1.md` … `feature-6.md` — per-feature UX specs.

---

## 3. Safety, privacy and product rules enforced

- No automatic substitution; alternatives always appear under a medical notice.
- Exact alternatives require an identical ingredient set + overlapping form + overlapping
  normalised strength; unparsed products never become or receive alternatives.
- Prescription status is `unknown` unless a curated override says otherwise; unknown is
  never shown as OTC.
- Patient reports are disputes, not stock; they never promote a ranking tier.
- Ranking has no payment term and is configured in one file.
- Status is always icon + word, never colour alone; ≥ 44 dp targets; ≥ 4.5:1 text
  contrast; ≥ 12 sp text.
- Barcode links are device-local and unverified; they never alter medical data.
- Release builds refuse mock data/dev OTP unless explicitly opted in.
- Pharmacy writes are restricted to the pharmacist's bound pharmacy.

---

## 4. Known limitations at this commit

- Android `applicationId`/`namespace` is the placeholder `com.example.wafra`.
- Launcher icon is still the Flutter default.
- Cairo font files are not bundled; fonts are commented out in `pubspec.yaml` and the
  theme falls back to platform Arabic fonts.
- Pharmacies and stock reports are mock data (labelled); notifications are local-only.
- `test/features/search/search_providers_test.dart.broken` is present and is not part of
  the test run.
- Golden images are platform-specific and must be regenerated on the target platform.

---

## Appendix — complete file manifest (315 added files)

Binary files are marked *(binary)*.

### `android/` (19 files)

- `android/.gitignore` (+14)
- `android/app/build.gradle.kts` (+56)
- `android/app/src/debug/AndroidManifest.xml` (+7)
- `android/app/src/main/AndroidManifest.xml` (+52)
- `android/app/src/main/kotlin/com/example/wafra/MainActivity.kt` (+5)
- `android/app/src/main/res/drawable-v21/launch_background.xml` (+12)
- `android/app/src/main/res/drawable/launch_background.xml` (+12)
- `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` *(binary)*
- `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` *(binary)*
- `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` *(binary)*
- `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` *(binary)*
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` *(binary)*
- `android/app/src/main/res/values-night/styles.xml` (+18)
- `android/app/src/main/res/values/styles.xml` (+18)
- `android/app/src/profile/AndroidManifest.xml` (+7)
- `android/build.gradle.kts` (+24)
- `android/gradle.properties` (+8)
- `android/gradle/wrapper/gradle-wrapper.properties` (+5)
- `android/settings.gradle.kts` (+26)

### `assets/` (10 files)

- `assets/db/drugs_manifest.json` (+27)
- `assets/db/drugs_v1.db` *(binary, 30,945,280 B)*
- `assets/fonts/.gitkeep` (+0)
- `assets/icons/.gitkeep` (+0)
- `assets/images/.gitkeep` (+0)
- `assets/logo/wafra_mark.svg` (+1)
- `assets/mock/.gitkeep` (+0)
- `assets/mock/equivalence_overrides.json` (+15)
- `assets/mock/rx_overrides.json` (+31)
- `assets/mock/top_medicines.json` (+56)

### `docs/` (10 files)

- `docs/DATA_QUALITY.md` (+133)
- `docs/FIXUP_PROMPT.md` (+85)
- `docs/PROGRESS_REPORT.md` (+198)
- `docs/STATE.md` (+377)
- `docs/ux/feature-1.md` (+62)
- `docs/ux/feature-2.md` (+79)
- `docs/ux/feature-3.md` (+63)
- `docs/ux/feature-4.md` (+108)
- `docs/ux/feature-5.md` (+102)
- `docs/ux/feature-6.md` (+104)

### `l10n/` (2 files)

- `l10n/app_ar.arb` (+513)
- `l10n/app_en.arb` (+596)

### `lib/app/` (3 files)

- `lib/app/app.dart` (+32)
- `lib/app/app_providers.dart` (+25)
- `lib/app/router/app_router.dart` (+312)

### `lib/core/` (55 files)

- `lib/core/config/constants.dart` (+60)
- `lib/core/config/env.dart` (+74)
- `lib/core/config/ranking_config.dart` (+37)
- `lib/core/error/app_error_messages.dart` (+32)
- `lib/core/error/app_exception.dart` (+33)
- `lib/core/notifications/notification_service.dart` (+162)
- `lib/core/theme/app_colors.dart` (+299)
- `lib/core/theme/app_spacing.dart` (+81)
- `lib/core/theme/app_theme.dart` (+212)
- `lib/core/theme/app_typography.dart` (+60)
- `lib/core/theme/motion.dart` (+50)
- `lib/core/theme/page_transitions.dart` (+76)
- `lib/core/utils/arabic_numbers.dart` (+43)
- `lib/core/utils/bidi.dart` (+22)
- `lib/core/utils/geo_utils.dart` (+26)
- `lib/core/utils/medicine_parser.dart` (+682)
- `lib/core/utils/relative_time.dart` (+34)
- `lib/core/utils/search_normalizer.dart` (+154)
- `lib/core/utils/time_utils.dart` (+17)
- `lib/core/utils/url_utils.dart` (+33)
- `lib/core/utils/validators.dart` (+39)
- `lib/core/widgets/alert_bell_button.dart` (+96)
- `lib/core/widgets/alternative_card.dart` (+120)
- `lib/core/widgets/app_filter_chip.dart` (+82)
- `lib/core/widgets/app_loader.dart` (+30)
- `lib/core/widgets/app_search_field.dart` (+57)
- `lib/core/widgets/drug_name.dart` (+73)
- `lib/core/widgets/empty_state.dart` (+55)
- `lib/core/widgets/error_view.dart` (+53)
- `lib/core/widgets/freshness_label.dart` (+58)
- `lib/core/widgets/info_row.dart` (+51)
- `lib/core/widgets/language_switcher.dart` (+41)
- `lib/core/widgets/medical_notice_banner.dart` (+53)
- `lib/core/widgets/medicine_tile.dart` (+143)
- `lib/core/widgets/offline_banner.dart` (+114)
- `lib/core/widgets/opening_status.dart` (+16)
- `lib/core/widgets/otp_field.dart` (+322)
- `lib/core/widgets/permission_explainer.dart` (+114)
- `lib/core/widgets/pharmacy_card.dart` (+162)
- `lib/core/widgets/pharmacy_tile.dart` (+185)
- `lib/core/widgets/phone_field.dart` (+112)
- `lib/core/widgets/press_scale.dart` (+68)
- `lib/core/widgets/rating_stars.dart` (+89)
- `lib/core/widgets/report_sheet.dart` (+403)
- `lib/core/widgets/save_heart_button.dart` (+39)
- `lib/core/widgets/search_pharmacy_card.dart` (+269)
- `lib/core/widgets/section_header.dart` (+41)
- `lib/core/widgets/skeleton_loader.dart` (+159)
- `lib/core/widgets/staggered_entrance.dart` (+87)
- `lib/core/widgets/stock_status_badge.dart` (+151)
- `lib/core/widgets/success_check.dart` (+127)
- `lib/core/widgets/sync_pending_badge.dart` (+58)
- `lib/core/widgets/trust_badge.dart` (+71)
- `lib/core/widgets/two_tap_stock_toggle.dart` (+250)
- `lib/core/widgets/widgets.dart` (+33)

### `lib/features/` (43 files)

**about (1)**

- `lib/features/about/presentation/about_page.dart` (+132)

**alerts (6)**

- `lib/features/alerts/application/alerts_providers.dart` (+250)
- `lib/features/alerts/data/alerts_repository.dart` (+134)
- `lib/features/alerts/domain/alert_matching.dart` (+58)
- `lib/features/alerts/domain/restock_alert.dart` (+148)
- `lib/features/alerts/presentation/alerts_page.dart` (+298)
- `lib/features/alerts/presentation/follow_sheet.dart` (+162)

**auth (9)**

- `lib/features/auth/application/auth_providers.dart` (+106)
- `lib/features/auth/data/auth_repository.dart` (+122)
- `lib/features/auth/domain/auth_session.dart` (+52)
- `lib/features/auth/presentation/login_page.dart` (+154)
- `lib/features/auth/presentation/onboarding_page.dart` (+214)
- `lib/features/auth/presentation/otp_page.dart` (+102)
- `lib/features/auth/presentation/role_selection_page.dart` (+184)
- `lib/features/auth/presentation/splash_page.dart` (+152)
- `lib/features/auth/presentation/verification_pending_page.dart` (+119)

**barcode (10)**

- `lib/features/barcode/application/barcode_providers.dart` (+128)
- `lib/features/barcode/application/mobile_scanner_device.dart` (+88)
- `lib/features/barcode/application/scanner_device.dart` (+33)
- `lib/features/barcode/data/barcode_repository.dart` (+66)
- `lib/features/barcode/domain/barcode.dart` (+57)
- `lib/features/barcode/domain/barcode_link.dart` (+72)
- `lib/features/barcode/presentation/barcode_link_page.dart` (+359)
- `lib/features/barcode/presentation/barcode_links_page.dart` (+178)
- `lib/features/barcode/presentation/barcode_scanner_page.dart` (+500)
- `lib/features/barcode/presentation/barcode_unknown_sheet.dart` (+93)

**dev (1)**

- `lib/features/dev/ui_kit_gallery_page.dart` (+602)

**home (1)**

- `lib/features/home/presentation/home_page.dart` (+270)

**medicines (1)**

- `lib/features/medicines/presentation/medicine_details_page.dart` (+826)

**pharmacies (2)**

- `lib/features/pharmacies/presentation/pharmacies_page.dart` (+67)
- `lib/features/pharmacies/presentation/pharmacy_details_page.dart` (+512)

**pharmacy_portal (6)**

- `lib/features/pharmacy_portal/application/pharmacy_tools.dart` (+163)
- `lib/features/pharmacy_portal/application/portal_providers.dart` (+259)
- `lib/features/pharmacy_portal/data/sync_repository.dart` (+102)
- `lib/features/pharmacy_portal/presentation/pharmacy_hours_page.dart` (+449)
- `lib/features/pharmacy_portal/presentation/pharmacy_reports_page.dart` (+238)
- `lib/features/pharmacy_portal/presentation/updates_page.dart` (+681)

**profile (1)**

- `lib/features/profile/presentation/profile_page.dart` (+283)

**saved (4)**

- `lib/features/saved/application/saved_providers.dart` (+92)
- `lib/features/saved/data/saved_repository.dart` (+49)
- `lib/features/saved/domain/saved_items.dart` (+31)
- `lib/features/saved/presentation/saved_page.dart` (+170)

**search (1)**

- `lib/features/search/presentation/search_page.dart` (+532)

### `lib/l10n/` (3 generated files)

- `lib/l10n/generated/app_localizations.dart` (+2,408)
- `lib/l10n/generated/app_localizations_ar.dart` (+1,252)
- `lib/l10n/generated/app_localizations_en.dart` (+1,267)

### `lib/shared/` (22 files)

- `lib/shared/data/catalog_providers.dart` (+596)
- `lib/shared/data/catalog_repository.dart` (+277)
- `lib/shared/data/catalog_repository_factory.dart` (+10)
- `lib/shared/data/catalog_repository_factory_io.dart` (+5)
- `lib/shared/data/catalog_repository_factory_web.dart` (+5)
- `lib/shared/data/curation/equivalence_overrides.dart` (+171)
- `lib/shared/data/curation/rx_overrides.dart` (+100)
- `lib/shared/data/curation/top_medicines.dart` (+54)
- `lib/shared/data/db/catalog_database.dart` (+357)
- `lib/shared/data/mock_catalog.dart` (+345)
- `lib/shared/data/mock_pharmacies.dart` (+163)
- `lib/shared/data/pharmacy_hours_store.dart` (+86)
- `lib/shared/data/sqlite_catalog_repository.dart` (+246)
- `lib/shared/domain/medicine_matching.dart` (+99)
- `lib/shared/domain/ranking.dart` (+174)
- `lib/shared/domain/stock_types.dart` (+32)
- `lib/shared/models/enums.dart` (+54)
- `lib/shared/models/enums_l10n.dart` (+41)
- `lib/shared/models/medicine.dart` (+198)
- `lib/shared/models/opening_hours.dart` (+298)
- `lib/shared/models/stock_dispute.dart` (+62)
- `lib/shared/models/stock_update.dart` (+99)

### `lib/` root (1 file)

- `lib/main.dart` (+30)

### root (10 files)

- `.gitignore` (+48)
- `.metadata` (+30)
- `CHANGES.md` (+396)
- `README.md` (+51)
- `analysis_options.yaml` (+27)
- `dart_test.yaml` (+3)
- `devtools_options.yaml` (+3)
- `l10n.yaml` (+6)
- `pubspec.lock` (+871)
- `pubspec.yaml` (+56)

### `test/` (39 files, excluding golden)

- `test/accessibility/button_row_text_scale_test.dart` (+146)
- `test/accessibility/design_system_a11y_test.dart` (+231)
- `test/accessibility/reduced_motion_test.dart` (+112)
- `test/core/utils/medicine_parser_test.dart` (+233)
- `test/core/utils/search_normalizer_test.dart` (+36)
- `test/core/utils/validators_test.dart` (+75)
- `test/core/widgets/drug_name_test.dart` (+241)
- `test/core/widgets/feature2_widgets_test.dart` (+124)
- `test/features/alerts/alert_matching_test.dart` (+215)
- `test/features/alerts/alert_monitor_test.dart` (+95)
- `test/features/alerts/alerts_page_test.dart` (+114)
- `test/features/alerts/alerts_repository_test.dart` (+85)
- `test/features/auth/application/auth_providers_test.dart` (+181)
- `test/features/barcode/barcode_flow_test.dart` (+223)
- `test/features/barcode/barcode_providers_test.dart` (+126)
- `test/features/barcode/barcode_repository_test.dart` (+108)
- `test/features/barcode/barcode_scanner_page_test.dart` (+246)
- `test/features/barcode/barcode_validation_test.dart` (+79)
- `test/features/pharmacies/report_sheet_test.dart` (+172)
- `test/features/pharmacy_portal/pharmacy_tools_test.dart` (+243)
- `test/features/pharmacy_portal/portal_providers_test.dart` (+172)
- `test/features/pharmacy_portal/sync_repository_test.dart` (+81)
- `test/features/saved/saved_repository_test.dart` (+34)
- `test/features/search/recent_searches_test.dart` (+50)
- `test/features/search/search_providers_test.dart` (+177)
- `test/features/search/search_providers_test.dart.broken` (+172)
- `test/fixtures/egyptian-drugs-200.csv` (+201)
- `test/shared/data/catalog_database_test.dart` (+155)
- `test/shared/data/catalog_repository_test.dart` (+154)
- `test/shared/data/curation/equivalence_overrides_test.dart` (+75)
- `test/shared/data/curation/rx_overrides_test.dart` (+63)
- `test/shared/data/sqlite_catalog_repository_test.dart` (+57)
- `test/shared/domain/medicine_matching_test.dart` (+330)
- `test/shared/domain/ranking_test.dart` (+310)
- `test/shared/models/medicine_rx_test.dart` (+39)
- `test/shared/models/opening_hours_test.dart` (+159)
- `test/smoke_test.dart` (+56)
- `test/support/unparsed_catalog.dart` (+61)
- `test/tool/build_drug_db_test.dart` (+67)

### `test/golden/` (86 files)

Test sources:

- `test/golden/bidi_golden_test.dart` (+59)
- `test/golden/design_system_golden_test.dart` (+357)
- `test/golden/golden_fonts.dart` (+44)
- `test/golden/golden_harness.dart` (+76)

82 golden PNGs under `test/golden/goldens/` (all binary):

- `alternative_card_{dark,light}_{ltr,rtl}.png` (4)
- `bidi_{digits,long,slash}_{dark,light}_rtl.png` (6)
- `filter_chips_{dark,light}_{ltr,rtl}.png` (4)
- `freshness_{dark,light}_{ltr,rtl}.png` (4)
- `info_rows_{dark,light}_{ltr,rtl}.png` (4)
- `language_switcher_{dark,light}_{ltr,rtl}.png` (4)
- `medical_notice_{dark,light}_{ltr,rtl}.png` (4)
- `medicine_tile_{dark,light}_{ltr,rtl}.png` (4)
- `offline_banner_{dark,light}_{ltr,rtl}.png` (4)
- `permission_explainer_{dark,light}_{ltr,rtl}.png` (4)
- `pharmacy_card_{dark,light}_{ltr,rtl}.png` (4)
- `search_field_{dark,light}_{ltr,rtl}.png` (4)
- `search_pharmacy_card_{dark,light}_{ltr,rtl}.png` (4)
- `skeletons_{dark,light}_{ltr,rtl}.png` (4)
- `states_{dark,light}_{ltr,rtl}.png` (4)
- `stock_badges_{dark,light}_{ltr,rtl}.png` (4)
- `success_check_{dark,light}_{ltr,rtl}.png` (4)
- `sync_pending_{dark,light}_{ltr,rtl}.png` (4)
- `trust_rating_{dark,light}_{ltr,rtl}.png` (4)
- `two_tap_toggle_{dark,light}_{ltr,rtl}.png` (4)

### `tool/` (5 files)

- `tool/build_drug_db.dart` (+534)
- `tool/data/raw/db_build_stats.json` (+111)
- `tool/data/raw/egyptian-drugs.csv` (+25,095)
- `tool/data/raw/sqlite/sqlite3.def` (+380)
- `tool/data/raw/sqlite/sqlite3.dll` *(binary)*

### `web/` (7 files)

- `web/favicon.png` *(binary)*
- `web/icons/Icon-192.png` *(binary)*
- `web/icons/Icon-512.png` *(binary)*
- `web/icons/Icon-maskable-192.png` *(binary)*
- `web/icons/Icon-maskable-512.png` *(binary)*
- `web/index.html` (+46)
- `web/manifest.json` (+35)

---

**Review focus**

1. Safety rules in `lib/shared/domain/medicine_matching.dart`, `lib/shared/domain/ranking.dart`
   and `lib/shared/data/curation/*`.
2. Parser edge cases in `lib/core/utils/medicine_parser.dart`.
3. FTS5/LIKE fallback and asset copy in `lib/shared/data/db/catalog_database.dart`.
4. Barcode link privacy and pharmacy write isolation.
5. Android manifest permissions, release guard and placeholder IDs.
