# Changes in this revision (v0.1.4+5)

## Pre-pilot packaging (2026-11-06)
- **Android id**: `applicationId` and `namespace` are now
  `io.github.abdelrahman22wanas.wafra` (was `com.example.wafra`). The Kotlin
  source moved to `android/app/src/main/kotlin/io/github/abdelrahman22wanas/wafra/`
  and the manifest activity uses the full class name. Keep this id forever and
  use it as the iOS bundle id later.
- **Cairo font**: added Regular 400 / SemiBold 600 / ExtraBold 800 under
  `assets/fonts/` with the SIL OFL licence, declared in `pubspec.yaml`, and set
  `AppTypography.fontFamily = 'Cairo'`. No golden pixels changed: the golden
  harness deliberately overrides the family with the registered system
  `GoldenFont`, so all **82/82** goldens still pass without regeneration.
- **Launcher icon**: white pin on the Pine rounded square, generated from
  `assets/logo/wafra_mark.svg` by `tool/generate_launcher_icons.py` — legacy,
  round and adaptive (Pine background + foreground safe-zone PNGs).
- **Privacy drafts**: `docs/PRIVACY_POLICY_en.md` and
  `docs/PRIVACY_POLICY_ar.md` list every stored key and Android permission from
  the code and the merged release manifest. `Env.privacyPolicyUrl` points at the
  placeholder `https://example.com/wafra/privacy`.
- **Release build**: armeabi-v7a **34,671,334 B**, arm64-v8a **38,801,522 B**,
  x86_64 **41,259,114 B**; version `0.1.4+5`. `aapt2 dump permissions` shows
  `CAMERA`, `POST_NOTIFICATIONS`, `VIBRATE`, `INTERNET` and
  `ACCESS_NETWORK_STATE`. The last two are merged from Google ML Kit’s
  `transport-backend-cct` dependency (pulled in by `mobile_scanner`), not from
  Wafra code. Both privacy drafts now disclose ML Kit’s diagnostic metrics and
  the network permissions. Removing that dependency is an open privacy decision
  and was not changed in this packaging pass.
- No ranking, safety or privacy behaviour changed. The drafts flag that the
  in-app “Delete account” dialog claims to clear all local data while the code
  clears only the session and onboarding flag.

## Docs reconciliation (2026-11-04)
- **`CHANGES.md`**: the file already carries the full Stage 2 history (it is not
  the old "v0.1.1+2, edited without a Flutter SDK" text), so nothing was
  recreated.
- **`docs/ux/feature-2.md`**: the equivalents bullet now documents the real
  rule (`MedicineMatching.exactAlternatives`: identical active-ingredient set +
  overlapping form + overlapping normalised strength; combination products need
  strength components equal to the ingredient count; unparsed products never
  appear and never get alternatives; the separate "Same ingredient, different
  strength or form. Ask your pharmacist." list is never counted). The barcode
  button is described as opening the scanner (`/scan`, Feature 5), the home rail
  as resolving `assets/mock/top_medicines.json`, and `MedicineTile` as showing
  the **strength · form · pack** summary line.
- **`docs/DATA_QUALITY.md`**: every share now uses **25,066 kept rows** as the
  denominator except the source-row line; "Rows with a price" corrected from
  25,070 to **25,066**; `kCatalogDataVersion` = **3** recorded in the source
  table and the rebuild notes; the limitation now points at
  `MedicineMatching.exactAlternatives`.
- **`docs/PROGRESS_REPORT.md`**: refreshed to **373 tests**, 82 goldens,
  `kCatalogDataVersion` 3, the dose-parsing fix (thousands IU/MCG, decimal G/MG,
  unparseable doses kept as text), and the release APK sizes.
- **`docs/ux/feature-6.md`**: file names reconciled with the code —
  `application/pharmacy_tools.dart` (`PharmacyTools`, the single writer) and
  `presentation/pharmacy_hours_page.dart`; no `PortalActions` or
  `hours_editor_page.dart`.
- **`FIXUP_PROMPT.md`**: moved to `docs/archive/FIXUP_PROMPT.md` with the note
  "Historical. All steps are done except applicationId, launcher icon and Cairo
  fonts."; `README.md` and the progress report now link to the archive path.
- **Final pass (same day)**: the row-count table was re-checked against
  `assets/db/drugs_manifest.json` and `tool/data/raw/db_build_stats.json` and is
  unchanged (2,308 / 14,548 / 2,622 / 3,355 against 25,066 kept);
  `docs/ux/feature-6.md` now says the portal search is English **and** Arabic;
  `docs/ux/feature-4.md` records that medicine names in alert rows and
  notifications use `isolateLtr()`; the manual flow adds `"panadol"` and
  `"augmentin 1g"`.
- No code, ranking, safety or privacy behaviour changed.

## Stage 2 (Phase B) follow-up — dose safety, casing, variants, goldens (373/373 green)
- **Dose safety (thousands + conversions)**: 43 `x.yyy` IU/UI/MCG tokens
  audited; **0 are stored as the small decimal** after the fix. European
  thousands now apply only to count units: `A-VITON 50.000 I.U. 20 CAPS.` →
  `50000 iu` (was `50 iu`), `BION GOLD 10.000 MCG 30 TABS.` → `10000 mcg`.
  Real decimals stay decimal: `CITRO-K 1.102G/5ML` → `1102 mg / 5 ml`,
  `3.125MG` → `3.125 mg`, `2.275 MG` and `96.805 %` unchanged. Unit
  conversions keep working (`1.2G` → `1200 mg`, `1 GM` → `1000 mg`,
  `500 MCG` → `500 mcg`).
- **Unparsed dose rows**: `ABIVIT-A 50.000 I.U. 20 CAPS. (CANCELLED)`,
  `BONEDIVITON 50.000 I.U. SYRUP 2.5 ML 4 DOSES` and
  `SEDONASE 750.000 I.U. VIAL (N/A YET)` keep the dose verbatim in
  `display_name`; `strength` stays `null` (never `50`).
- **Units stay uppercase**: `MIU` and `KG` added to the display-unit set, so
  `Accofil 30 MIU/0.5ML 5 Prefilled Syringes`, `Depo-Pen 1.2 MIU Vial` and
  `Gold Standard 100% Whey Protein 2.27 KG` read correctly; `Miu`/`Kg` no
  longer appear.
- **Hyphen casing**: hyphen segments are title-cased (`Abivit-A`, `Acnetin-A`,
  `Co-Amoxiclav`, `Pre-Filled`, `5-Fluorouracil-Ebewe`); a single letter stays
  uppercase after the hyphen (`Abivit-A`) and short segments after a leading
  number stay uppercase (`5-HT`). Leading-number brands are no longer split off
  as pack counts (`5-FLUOROURACIL-EBEWE` keeps its `5`).
- **Same-brand pairs in the tile**: Augmentin `625 mg · Tablet · 10` vs
  `1000 mg · Tablet · 14`; Nebcin `20 mg / 2 ml · Injection` vs
  `80 mg / 2 ml · Injection` (in addition to Panadol Advance 24/48).
- **Goldens**: 82 PNGs, all last modified **2026-11-03 08:35:40–08:35:45**.
  Against the 76-file baseline (created 2026-10-12 15:43–15:54) exactly **4
  changed** — `medicine_tile_{light,dark}_{ltr,rtl}.png` — and **6 are new**
  bidi files (`bidi_{digits,long,slash}_{light,dark}_rtl.png`); the other 72
  are pixel-identical. This round changed no golden pixels:
  `flutter test test/golden` is **82/82** without `--update-goldens`.
- **Catalog rebuild**: 25,070 source → 25,066 kept (4 duplicates),
  **30,945,280 B**; manifest `schemaVersion` 2, `buildDate`
  `2026-11-03T10:51:50Z`; `kCatalogDataVersion` **3**.
- **Release APKs** (`--split-per-abi --dart-define=ALLOW_MOCKS_IN_RELEASE=true`):
  armeabi-v7a **34,335,417 B** (32.7 MB), arm64-v8a **38,465,605 B**
  (36.7 MB), x86_64 **40,923,201 B** (39.0 MB); version `0.1.4+5`,
  `applicationId`/`namespace` `com.example.wafra`.
- **Tests**: +9 (thousands IU/MCG, decimal G/MG, `1.2G`, leading-number hyphen
  brand, MIU/KG casing, hyphen casing, Augmentin/Nebcin tile). **373/373
  green**, `flutter analyze` clean.

## Stage 2 (Phase B) follow-up — acceptance checks (364/364 green)
- **Decimal doses (check 1)**: 758 shipped rows take the cleaned-raw display
  path; **0 lose a decimal point** (`0.5 MG`, `2.5ML`, `12.5MG`, …). Parsed
  products show the brand and put the dose in the strength summary; the 225
  non-literal cases are numeric reformatting (`1.2G` → `1200 mg`,
  `500 MG` → `500 mg`) or combination products, never a dropped dot. (The
  `50.000 I.U.` → `50 iu` conversion reported here was wrong and is fixed in
  the section above.)
- **Variant rows (check 2)**: `MedicineTile` now renders the same
  `strength · form · pack` summary as search suggestions
  (`lib/core/widgets/medicine_tile.dart`), so e.g. Panadol Advance 24 and 48
  share the name `Panadol Advance` but read `500 mg · Tablet · 24` and
  `500 mg · Tablet · 48`. The display-name rule is unchanged.
- **One casing rule (check 3)**: every display name is **title case** via
  `MedicineParser.cleanDisplayName` — parsed products use the cleaned parsed
  brand, unparsed products the cleaned raw name. `F.C.`, `GM`, `MG`, `ML`,
  `MCG`, `IU`, `UI` and decimals keep their exact form, including when
  punctuation hugs the token (`20 ML(N/A)`, `(N/A)`). DB + manifest rebuilt:
  25,070 source → 25,066 kept, 4 duplicates, 30,945,280 bytes.
- **Goldens (check 6)**: before this follow-up 76 goldens were untouched since
  10/17 and the 6 bidi goldens were new (11/2). The tile summary only changes
  tests that render `MedicineTile`: **4 `medicine_tile_*` + 6 `bidi_*` = 10
  PNGs** were regenerated. The other 72 are rendered by tests that never build
  the tile, so their pixels are unchanged. The bidi surface was raised from
  180 to 200 px so the long slash name plus summary does not overflow.
- **Release APKs (check 4)** (`flutter build apk --release --split-per-abi
  --dart-define=ALLOW_MOCKS_IN_RELEASE=true`): built and later rebuilt after the
  dose/casing fix — see the current byte counts in the section above.
  `assets/db/drugs_v1.db` **30,945,280 B**. Version `0.1.4+5`,
  `applicationId`/`namespace` `com.example.wafra`.
- **Tests**: +3 (`MedicineTile` variant summary; DB title-case + pack-variant
  assertions; punctuation-adjacent unit casing), and the `displayName`
  expectations now assert title case. **364/364 green**, `flutter analyze`
  clean.

## Stage 2 (Phase B) — bidi names, English search, schema v2 (361/361 green)
- **Bidi-safe drug names**: new `DrugName` / `DrugName.rich`
  (`lib/core/widgets/drug_name.dart`) render commercial English names with
  `TextDirection.ltr` while the layout stays RTL, and `isolateLtr()`
  (`lib/core/utils/bidi.dart`, FSI/PDI) wraps names embedded in sentences. Applied
  across the medicine tile, alternative card, medicine header, related chips,
  search suggestions / recent / common chips, home common chips, alerts (titles +
  notification text), follow/report sheets, barcode link/links, pharmacy portal
  stock updates and reports inbox, pharmacy details, snackbars and semantics.
- **English search normalisation** (`lib/core/utils/search_normalizer.dart`): case
  and punctuation (`.`, `-`, `/`, `+`, `&`) ignored, `gm` folds to `g`, numbers
  join their units. `"augmentin 1g"`, `"augmentin 1 gm"` and
  `"AUGMENTIN 1 GM 14 F.C. TABS."` now match; `"F.C." == "FC"`; mixed
  `"بانادول 500"` works. Match order: exact brand → brand prefix → brand / name /
  display contains → ingredient → Arabic alias → token-only; capped at 30,
  250 ms debounce. `normalizeIdentity()` keeps old IDs stable.
- **Recent-search migration**: `recent_searches_v2` replaces v1; legacy Arabic
  entries resolve to English display names through the repository on first load
  (raw value kept if unresolvable), then v1 is removed.
- **Catalog rebuild / schema v2**: `tool/build_drug_db.dart` now emits
  `name_norm`, `name_ar_norm`, `display_name`, `display_norm` and spaced
  `search_text` (with `search_index` unspaced). FTS5 indexes `search_text`;
  indexed `LIKE` is merged when FTS returns fewer than the cap. Rebuilt asset:
  **25,070 source rows → 25,066 kept** (4 duplicates), `user_version` /
  manifest `schemaVersion` = 2, `kCatalogDataVersion` = 2.
- **Data quality**: rows with no scientific name show **no ingredient line**;
  products with an unparsed strength/form show the cleaned English raw name
  (`MedicineParser.cleanDisplayName`, title-cased, keeping `F.C.` / `GM` / `MG` /
  `ML` and decimals like `0.5ML`). Mock catalog + `top_medicines.json` use English
  display names with Arabic search aliases.
- **Tests**: +35 (bidi widget/golden, recent-search migration, search
  normalisation, data-quality DB assertions, `cleanDisplayName`), 6 new RTL
  goldens (long / digits / slash × light/dark). Total **361/361 green**,
  `flutter analyze` clean.

## This session (Feature 7 follow-up) — 2.0× text-scale button-row tests (326/326 green)
- Added `test/accessibility/button_row_text_scale_test.dart`: **6 widget tests**
  exercising the two-button action rows of `PermissionExplainer`, `FollowSheet`
  and the pharmacy reports card at **text scale 2.0**, in **Arabic (RTL)** and
  **English (LTR)** (400×900 surface, real Arabic-capable font via the golden font
  loader).
- The **PermissionExplainer** row (English) and the **pharmacy reports card** row
  (both directions) overflowed at 2.0× (by ~23–26 px); both changed from `Row` to
  `Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm)` so the buttons stack
  when they do not fit. The same fix is mirrored in the dev gallery's report
  specimen (`ui_kit_gallery_page`). The `FollowSheet` row already fit. `Expanded`
  was **not** (re)introduced.
- At 1× the `Wrap` is pixel-identical to the previous `Row`, so **no goldens
  changed** (76/76 still pass). Total **326/326 green**, `flutter analyze` clean.

## This session (Feature 7) — design-system audit + gallery + goldens/a11y (320/320 green)
- **Design-system audit (Done/Partial/Missing)** printed first with file paths;
  all Partial/Missing items implemented this session.
- **Tokens added**: `AppSizes` icon scale (`iconXs 14 · iconSm 16 · iconMd 20 ·
  iconLg 24 · iconXl 32`) and illustration scale (`illustrationSm 44 ·
  illustrationMd 48 · illustrationLg 56 · illustrationXl 64`); `AppMotion` gained
  `shimmer 1200ms`, `stagger 30ms`, `staggerMax 8`, `pressScale 0.97`;
  `AppSemanticColors` gained `skeletonBase` / `skeletonHighlight` (light + dark).
  Replaced ~52 ad-hoc numeric size literals in `lib/core/widgets` with tokens.
- **New components**: `OfflineBanner`, `SkeletonLoader` (+ `.line` / `.circle`,
  `SkeletonList`), `TrustBadge`, `RatingStars`, `LanguageSwitcher`,
  `SuccessCheck`, `PressScale` (press feedback, light haptic, reduce-motion aware)
  and `StaggeredEntrance` (list entrance). All exported from
  `lib/core/widgets/widgets.dart`.
- **Shared-axis page transitions** (`SharedAxisPageTransitionsBuilder` in
  `lib/core/theme/page_transitions.dart`), RTL-mirrored, fade-only under reduce
  motion; wired for every `TargetPlatform` in `AppTheme`.
- **Wiring**: `ReportSheet` uses `SuccessCheck` and a press-scaling option;
  `StockStatusBadge` cross-fades on status change; `TwoTapStockToggle` presses;
  `ProfilePage` uses `LanguageSwitcher`; `UpdatesPage` uses the shared
  `OfflineBanner`; `InfoRow` is now responsive (was a fixed 120 px column);
  contrast fixes on in-stock text (`statusIn` → `statusInText`).
- **Dev gallery** (`lib/features/dev/ui_kit_gallery_page.dart`) rewritten: matrix
  controls for theme (light/dark), direction (LTR/RTL) and text scale
  (1.0/1.5/2.0), previewing every component across its states. Gated by
  `Env.galleryEnabled = isDev && !kReleaseMode`; the `/dev/gallery` route is only
  registered (and otherwise redirects to `/`) in that case.
- **Button sizing fixed properly in the theme**: filled / elevated / outlined
  buttons now use a finite
  `minimumSize: Size(AppSizes.buttonMinWidth /* 88 */, AppSizes.buttonHeight /* 48 */)`
  instead of the old `Size.fromHeight(AppSizes.buttonHeight)` (an infinite minimum
  width that threw "BoxConstraints forces an infinite width" whenever such a
  button was a direct child of a `Row`). Full-width buttons are now **explicit**
  (`SizedBox(width: double.infinity)`); the temporary call-site workarounds
  (`Expanded` wrappers, `styleFrom(minimumSize: …)` overrides, the `AlertBellButton`
  min-size hack) were removed from `permission_explainer`, `follow_sheet`,
  `pharmacy_reports_page`, `barcode_scanner_page`, `alert_bell_button` and the
  gallery. `medicine_details_page` keeps an explicit full-width `SizedBox` (a
  primary CTA in a non-stretch column).
- **Golden harness now renders button labels with the loaded font**: `AppTheme.light`
  / `AppTheme.dark` take an optional `fontFamily` (baked into `labelLarge` and the
  button themes), so goldens no longer fall back to the test placeholder font for
  buttons. Goldens regenerated after the button sizing + font change.
- **Golden tests** (`test/golden/`): `golden_fonts.dart` loads a real
  Arabic-capable system font (env override `WAFRA_GOLDEN_FONT`, else Segoe UI /
  Tahoma / Arial); `golden_harness.dart` mounts components deterministically
  (`ProviderScope` + `MaterialApp`, animations disabled, `TextScaler.noScaling`);
  `design_system_golden_test.dart` covers **every component × light/dark ×
  LTR/RTL = 76 goldens** in `test/golden/goldens/`. Goldens are
  **platform-specific** — regenerate on the target platform.
- **Accessibility tests** (`test/accessibility/`): `design_system_a11y_test.dart`
  (44 dp tap targets, labelled tap targets, and 4.5:1 text contrast; 2.0× text
  scale renders without overflow) and `reduced_motion_test.dart`
  (`AppMotion.resolve` shortens durations; animated widgets settle with zero
  running tickers when motion is reduced). Fixing the 2.0× rating overflow turned
  `RatingStars` into a wrapping layout.
- Total **320/320 green** (224 prior + 96 new: 76 goldens + 16 a11y + 4 motion),
  `flutter analyze` clean, debug APK builds.

## This session (Feature 6) — compiled, analyzed, tested green (224/224)
- Pharmacy portal (verified pharmacists only): the **Updates** tab is now the
  pharmacy's own stock tool. A pharmacist is bound to exactly one pharmacy
  (Phase 1: derived deterministically from the account phone and labelled mock),
  and every write uses that bound id — a pharmacy can only ever change **its own**
  stock. See `docs/ux/feature-6.md`.
- **Fast stock update** (`PharmacyTools`): one tap sets in-stock / low / out via an
  `instantConfirm` two-tap toggle; the write is optimistic with an Undo snackbar
  ("Updated to … · Undo", 4 s). Confirming the current status is a no-op. "Confirm
  still correct" refreshes only the timestamp. A confirmed update clears any patient
  dispute for the pair.
- **Patient reports inbox** (`/pharmacy/reports`): "Needs check" reports raised
  against the pharmacy, newest first, with the reason and the patient's note. The
  pharmacy can **Confirm stock** or **Fix stock**; either records a fresh status and
  clears the dispute. Notes are shown pharmacy-side only; the reporter is never
  identified. No reports are seeded in the real (SQLite) app, so the inbox is empty
  until a patient reports at the bound pharmacy.
- **Opening-hours editor** (`/pharmacy/hours`): seven weekday rows, up to two periods
  per day, overnight periods (close ≤ open) supported, a night-duty flag and a
  "Permanently closed" confirmation. Validation blocks equal times, same-day overlap
  and an all-closed week without confirmation; unsaved changes prompt to discard.
  Saved hours are overlaid on every pharmacy the repository returns, so the patient
  side ("Open now" / "Open until HH:mm", the Open-now filter, "Opens at") follows the
  pharmacist's schedule. Devices use local time only.
- **Offline queue**: while offline an update is queued (SharedPreferences
  `pharmacy_pending_updates_v1`) and applied optimistically; a dev toggle simulates
  offline. On reconnect the queue drains oldest-first with last-write-wins by client
  timestamp (an older queued write superseded by a newer one is dropped and reported).
- New: `lib/shared/models/opening_hours.dart` (`OpeningHours`, `DayHours`,
  `TimePeriod`, `HoursError`), `lib/shared/data/pharmacy_hours_store.dart`
  (`pharmacy_hours_v1`, overlaid inside both catalog repositories),
  `lib/features/pharmacy_portal/{application,data,presentation}`,
  `lib/core/widgets/sync_pending_badge.dart`, `openStatusLabel` helper,
  `hoursVersionProvider`.
- Model/API: `Pharmacy` gained `hours` / `isAlwaysOpen` / `currentCloseMinutesAt` /
  `withHours` (equality includes hours); `PharmacyStockUpdate` gained
  `toJson` / `fromJson`; `CatalogRepository` gained `disputesFor` / `hoursFor` /
  `setPharmacyHours`. Patient hours widgets now read the live schedule.
- Tests: hours model (validation, overnight open-now, json), pharmacy tools
  (apply/no-op/queue/undo/confirm/force-clear-dispute/sync drop+apply, own-pharmacy
  isolation), local sync queue, and portal providers (binding, search, reports incl.
  expiry, dispute, hours default + overlay). Total 224/224 green.

## Feature 5 — compiled, analyzed, tested green (184/184)
- Barcode scanner (`/scan`, opened from Home and the Search bar): camera reads
  EAN-13 / EAN-8 / UPC-A / Code 128 via `mobile_scanner` (^7.4.2). Camera is only
  started after an in-app `PermissionExplainer` (Allow → start; denied → Open
  settings via `app_settings` ^9.0.0). Repeated reads within a 2 s cooldown are
  ignored, success gives light haptics + a screen-reader announcement, and the
  camera stops on resolve / background and resumes on return. Manual entry
  (Arabic-Indic digits normalised) always works and behaves exactly like a scan.
  See `docs/ux/feature-5.md`.
- Resolution never guesses: a barcode opens the medicine it is linked to on this
  device (`/medicine/:id?linked=1`, with a "Linked by you" chip), otherwise the
  "Barcode not recognised" sheet offers Search by name or link it to a medicine.
- Linking (`/barcode-link?code=`): search the catalog, pick the medicine, confirm
  it matches the box ("Make sure this matches the box. Your link is saved on this
  device only."), save. One barcode → one medicine; re-linking replaces after a
  confirmation line. A link is a personal, device-only, unverified shortcut — it
  never changes alternatives, ranking, stock or Rx status.
- Links management (`/barcode-links`, Profile row): list (newest first, personal
  note), open, remove. Storage: SharedPreferences key `barcode_links_v1`.
- New: `lib/features/barcode/{domain,data,application,presentation}`, a
  `ScannerDevice` seam (+ `MobileScannerDevice`), `scannerScrim`/`scannerOnScrim`
  tokens, `PermissionExplainer` generalised for the camera. `CAMERA` permission +
  optional camera/autofocus features in the manifest.
- Tests: validation/dedupe, repository round-trip/corruption, providers (link,
  unlink, replace, unknown never guessed, list ordering), scanner page (explain →
  allow/deny, manual invalid/unknown/linked, scan → same path, dispose) and the
  link / links flows. Total 184/184 green. Release APK bundles the MLKit barcode
  native libs (`libbarhopper_v3.so` + on-device models, all ABIs) — offline OK.

## Feature 4 — compiled, analyzed, tested green (141/141)
- Alerts: follow sheet (`FollowSheet`) with radius chips 1 / 3 / 5 km, bell
  wiggle (reduced-motion aware), Alerts tab (`/alerts`, shell branch 5) with a
  following list (edit / delete + Undo) and a recent feed, `PermissionExplainer`
  (Allow / Not now; denial keeps the in-tab feed + a hint).
- Strict firing (`AlertMonitor`): confirmed + fresh (≤ 24 h) in-stock/low within
  radius, never disputed/needs-check; one alert per (medicine, pharmacy) per 24 h
  and never again once seen. Reuses the ranking leaf; weights/tier order untouched.
- Notifications: `flutter_local_notifications` (^22.3.1), `POST_NOTIFICATIONS`,
  core-library desugaring, immediate `show()` only, channel
  `wafra_stock_alerts_v1`, text localized at fire time. See `docs/ux/feature-4.md`.
- Saved: two-segment `SavedPage` (`/saved`, opened from the Alerts app bar and a
  Profile row) with hearts on medicine tiles/details and pharmacy cards/details.
- New widgets: `SaveHeartButton`, `AlertBellButton`, `PermissionExplainer`;
  `PharmacyCard` moved to `core/widgets` (+ optional heart), `MedicineTile` gained
  the heart. All in the dev gallery.
- Persistence: `restock_alerts_v2`, `restock_alert_events_v1` (cap 50),
  `saved_medicines_v1`, `saved_pharmacies_v1`.
- Tests: alert matching, alerts/saved repositories, the monitor (fires exactly the
  worthy set, never repeats) and the Alerts page (permission + empty/denied
  states). Total 141/141 green. Removed the old `restock_alerts_provider.dart`.

## This session (Feature 3 change request) — compiled, analyzed, tested green (114/114)
- Patient reports no longer count as stock. `StockUpdateSource` is now
  `{pharmacist, pos}`; a patient report is recorded as a `PharmacyDispute`
  (`StockDisputeReason {notThere, wrongItem, closed}`) instead of a status.
- A dispute never sets/refreshes a status and never promotes a tier: it only
  marks the record **"Needs check"** and lowers the reliability input to
  `RankingConfig.disputedReliability` (0.25). Ranking weights and tier order are
  unchanged. A dispute older than `RankingConfig.disputeExpiry` (48 h) is ignored.
- A confirmed pharmacist update clears any dispute for the (pharmacy, medicine) pair.
- One report per device per day (`anonymousInstallIdProvider`, key
  `anonymous_install_id`); `reportDispute` returns `accepted`/`alreadyReportedToday`.
- UI: disputed records are excluded from the main in-stock **count** but still
  **listed** — medicine page ("In stock at N … (M need a check)"), pharmacy page
  ("In stock here" with a separate Needs-check group, capped at 20), and search
  result counts. The report sheet now asks for a reason, shows a privacy hint and
  an in-sheet thank-you; the old patient "In stock/Out of stock" options are gone.
- New: `lib/shared/models/stock_dispute.dart`, `lib/shared/domain/stock_types.dart`.
- Tests: dispute ranking (never promotes a tier; unknown stays unknown; 48 h expiry;
  reliability-only regression), repository daily limit + clearing, and the rewritten
  report-sheet flow. Total 114/114 green.

## This session (Features 1–2) — compiled, analyzed, tested green (58/58)
- Baseline fixed: `flutter analyze` clean, `flutter test` green, debug APK builds.
- Feature 1 auth: Splash (brand reveal), Onboarding (3 slides + language switcher),
  Login (`PhoneField`), OTP (auto-submit + resend), Role selection, Verification pending.
  Added Riverpod `AuthSession`/`LocalAuthRepository`/`appBootstrapProvider`, role-based
  router guards and `StatefulShellRoute` branches, privacy link, mock delete account.
  See `docs/ux/feature-1.md`.
- Feature 2 search/availability: Home brand header + recents/common chips, live search
  suggestions with highlighted match, filter chips (In stock / Open now), ingredient-only
  fallback, medicine page in-stock/out-of-stock states with "Set restock alert", nearest
  list + List/Map toggle, muted Unconfirmed section, equivalents under the medical notice,
  About/Data screen. See `docs/ux/feature-2.md`.
- New shared widgets: `FreshnessLabel`, `AlternativeCard`, `AppFilterChip`/`FilterChipsRow`,
  `SearchPharmacyCard` (added to barrel + dev gallery).
- New providers: `equivalentOptionsProvider`, `restockAlertsProvider`, `SearchQuery.ingredientOnly`.
- Model: `Medicine` gains `packSize` + `referencePriceEgp` (nullable, backfilled on some mock items).
- Tests: search provider (ingredient/filter), equivalents, and widget tests for the new components.

## Feature 3 — pharmacy details + report wrong stock (compiled, analyzed, tested green: 106/106)
- New `PharmacyDetailsPage` at `/pharmacy/:pharmacyId`: header (name, address,
  distance + hours, Call / Directions), an **In stock here** list and a
  per-pharmacy medicine lookup that shows each medicine's reported stock and a
  **Report wrong stock** action.
- New `ReportSheet` modal (`core/widgets`): asks why stock is wrong and records a
  `PharmacyDispute` (patient reports never become a status). See
  `docs/ux/feature-3.md`.
- `PharmacyCard` is now tappable (opens the detail page); `SearchPharmacyCard` gains
  an optional **Report wrong stock** action wired from the medicine page.
- New provider `pharmacyMedicinesProvider` (+ `kPharmacyMedicineSearchLimit`).
- New l10n keys (EN + AR) for the detail page and the report sheet.
- Tests: `test/features/pharmacies/report_sheet_test.dart` (report recorded with the
  right status/source; cancel is a no-op; detail page lists matches).

## Feature 2b — real drug catalog (compiled, analyzed, tested green: 103/103)
- `tool/build_drug_db.dart` builds `assets/db/drugs_v1.db` from the Egyptian
  drug database CSV (CC0): 25,070 source rows, 25,066 kept, 4 duplicates.
  Parses strength, dosage form (name then route fallback) and pack size from the
  English name; ingredients from `scientific_name`; emits a manifest and a
  quality report. See `docs/DATA_QUALITY.md`.
- App data layer: dropped drift/build_runner for `package:sqlite3` + `path_provider`.
  `CatalogDatabase` copies the asset on first run (isolate), probes FTS5 at
  runtime and falls back to indexed `LIKE`. `SqliteCatalogRepository` serves
  medicines from the DB and keeps mock pharmacies/stock.
- Arabic-normalised search (`search_normalizer.dart`): tashkeel, alef forms,
  ya/alef-maqsura, ta marbuta, Arabic-Indic digits; brand exact → prefix →
  contains → ingredient, capped at 30. Home uses a curated `top_medicines.json`
  slice instead of loading all 25k rows.
- Safety: `RxStatus` defaults to `unknown` (never OTC) and is set only by the
  reviewed `assets/mock/rx_overrides.json`. `assets/mock/equivalence_overrides.json`
  excludes brands/ingredients and orders a preferred brand first.
- About screen now shows the dataset credit, source link and updated date.
- Tests: name parsing, Arabic normalisation, catalog DB goldens, a 200-row build
  fixture, Rx overrides and equivalence overrides.

## Safety and correctness
- `medicine_matching.dart`: exact alternatives now need the *identical set* of
  active ingredients (+ overlapping form + overlapping strength). Strengths are
  normalised ("500mg" == "500 mg", "1 g" == "1000 mg").
- `RxStatus { otc, prescriptionOnly, unknown }` replaces the `prescriptionOnly`
  bool. Default is `unknown`; the medicine page shows "Ask your pharmacist"
  unless the medicine is known OTC.
- `Env.assertReleaseSafe()`: a release build with mock data / dev OTP throws
  unless `--dart-define=ALLOW_MOCKS_IN_RELEASE=true` is passed.

## Design system
- `app_colors.dart`: exact palette from the spec (Pine, Signal, neutrals, status
  accent / background / text per status, warning, info, snackbar), light + dark.
  All text-on-background pairs are >= 4.5:1 (old badge text was 2.3:1 and 1.9:1).
- `app_theme.dart`: Signal-green filled buttons with #04261A text, outlined
  brand secondary buttons, Pine / mint navigation, ink / muted / border roles,
  snackbar and input styling from tokens.
- `app_typography.dart`: spec scale, nothing under 12 sp, Arabic line height +10%.
- `app_spacing.dart`: card radius 14, button radius 10, page padding 16.
- `motion.dart` (new): duration / curve tokens and reduced-motion helper.
- `StockStatusBadge`: icon + word on a tinted background.
- `MedicalNoticeBanner`: amber warning style.
- `TwoTapStockToggle`: status text colours, motion tokens, reduced motion.
- `PharmacyTile` / `MedicineTile`: merged semantics, button role.
- `EdgeInsets.fromLTRB` -> `EdgeInsetsDirectional.fromSTEB` (RTL-safe).

## Housekeeping
- `pubspec.yaml`: removed 17 packages nothing imports (add back when used),
  added the missing `flutter_localizations`, version 0.1.1+2.
- README rewritten.
- New tests: matching safety rules, strength normalisation, Rx default.
- Generated l10n files patched by hand for the new `medicineRxUnknown` key;
  `flutter gen-l10n` will overwrite them with identical output.

## Later completed (pre-pilot packaging, 2026-11-06)
Android package id is now `io.github.abdelrahman22wanas.wafra`, the launcher and
adaptive icons are generated from the Wafra mark, and Cairo 400/600/800 is
bundled and enabled in `pubspec.yaml`. Feature 7 added the missing components,
skeleton loaders, page transitions, press feedback and golden tests — see the
top of this file.
