> **Historical.** All steps are done, including the applicationId, launcher icon
> and Cairo fonts (2026-11-06). The id is now
> `io.github.abdelrahman22wanas.wafra`.

# Wafra: continue-from-here prompt

Paste this into your coding tool (Claude Code, Cursor, etc.) with the project open.

---

ROLE
Senior Flutter engineer and product designer. Continue work on "Wafra" (وفرة), an app that
helps people in Egypt find out-of-stock medicine (pilot: Kafr Az-Zayyat). Arabic default,
RTL first, English parity. Phase 1 uses mock data.

FIRST
Read CHANGES.md, README.md and every file under lib/ and test/. Then run
`flutter pub get && flutter gen-l10n && flutter analyze && flutter test` and fix whatever
the previous revision (made without a compiler) broke. Do not continue until analyze and
tests are green. Print a short summary.

ALREADY DONE (do not redo)
Colour tokens + light/dark theme, typography scale, spacing/radius, motion tokens,
StockStatusBadge (icon + word), amber MedicalNoticeBanner, directional insets, tile
semantics, RxStatus (unknown default), identical-ingredient-set alternatives matching with
strength normalisation, release guard, dependency cleanup.

RULES THAT ALWAYS APPLY
- Never substitute medicine automatically. Medical notice on every alternative.
- Never show an unknown prescription status as OTC.
- Ranking unchanged (tiers, weights in one file, no payment term). Ask before changing it.
- No hard-coded colours, sizes or strings in feature code. Everything from tokens and ARB files.
- Status is never colour alone. Text contrast >= 4.5:1. Touch targets >= 44 dp. Min text 12 sp.
- Keep single flavour, --dart-define env, list-only map ("Open in Google Maps"), no Firebase.
- After each numbered step: run analyze + tests, print what changed and what to check. Pause after steps 3, 5 and 7.

STEPS
1. Housekeeping
   - Change the Android applicationId / namespace from com.example.wafra (ASK me for the id first;
     it cannot change after publishing). Update the Kotlin package folder and manifest.
     Done: `io.github.abdelrahman22wanas.wafra`.
   - Replace the default launcher icon with the Wafra mark (white pin on Pine rounded square).
   - Declare Cairo (400/600/800) once I add the .ttf files to assets/fonts, then set
     AppTypography.fontFamily = 'Cairo'.
   - Add to .gitignore: .dart_tool/, build/, .idea/, local.properties, *.iml. Never commit browser profiles.
2. Logo and splash
   - Add flutter_svg, show assets/logo/wafra_mark.svg in the app bar / home header.
   - Splash: Pine background, mark draws pin, capsule, check badge (~900 ms), then fades. Respect AppMotion.resolve.
3. Missing components (core/widgets), each with Semantics label (ar/en), focus, pressed, disabled, loading:
   FreshnessLabel ("Confirmed 12 min ago", >24 h = Unconfirmed), AlternativeCard, FilterChips,
   OfflineBanner, SkeletonLoader (shimmer 1200 ms, off under reduced motion), EmptyState, ErrorState,
   PhoneField (+20, 010/011/012/015, 11 digits), OTPField (6 boxes, paste), LanguageSwitcher,
   PermissionExplainer, ReportSheet, TrustBadge, RatingStars, PrimaryButton with loading state.
   Add each to the dev gallery with every state, light/dark, LTR/RTL, text scale 2.0.
4. Motion
   Add flutter_animate and animations only now. Shared-axis page transitions (mirror in RTL),
   staggered list entrance (30 ms, max 8), badge cross-fade, button press scale 0.97 + light haptic,
   optimistic stock update with 4 s Undo (revert with 200 ms shake on failure), offline banner slide.
   Everything gated by AppMotion.reduceMotion.
5. Screens (see the three target layouts in the design preview)
   - Auth flow: onboarding (3 slides + language), phone login, OTP (mock code from Env), role selection
     (one role per account). Wire to authSessionProvider and the router guards.
   - Patient: search results with FilterChips + FreshnessLabel; medicine page in-stock and
     out-of-stock states ("Not available nearby. 2 equivalents are in stock."), AlternativeCards,
     "Alert me when back"; pharmacy details; report sheet; alerts; saved; barcode scanner with manual entry.
   - Pharmacy: stock quick update, hours, verification-pending state.
   Every data screen: loading (skeleton), empty, error (retry), offline (cached + banner), stale (Unconfirmed).
6. Real drug data (source: https://github.com/karem505/egyptian-drug-database, CC0)
   - tool/build_drug_db.dart builds assets/db/drugs_v1.db from the CSV (columns: commercial_name_en,
     commercial_name_ar, scientific_name, manufacturer, drug_class, route, price_egp).
   - Parse strength, dosage form and pack size from commercial_name_en. Ingredients = scientific_name split on "+".
   - Arabic name is a phonetic search alias, not an official name. Prices can be null and are reference only.
   - The dataset has no barcode, no OTC flag: RxStatus stays unknown unless assets/mock/rx_overrides.json says otherwise.
   - Equivalence uses the existing MedicineMatching rules (identical ingredient set + form + normalised strength).
     Low-confidence parses never appear as alternatives. Support assets/mock/equivalence_overrides.json (pharmacist review).
   - Search: Arabic normalisation (tashkeel, alef forms, ya/alef maqsura, ta marbuta, Arabic-Indic digits),
     prefix then contains then ingredient; < 100 ms on a mid-range phone.
   - Replace the 10 mock medicines with ~300 real products; 12 mock pharmacies around kMockCityCenter (30.83 N, 30.81 E);
     ~120 stock records with fresh / hours / > 24 h ages. Label all of it mock.
   - Write docs/DATA_QUALITY.md (row counts, null prices, unparsed strengths/forms). Record counts differ between the repo
     description and README, so count, do not assume.
   - About screen: dataset credit, date, "for information only, confirm with your pharmacist and the EDA".
7. Tests
   Golden tests for StockStatusBadge, PharmacyTile, AlternativeCard, TwoTapStockToggle in light/dark, LTR/RTL,
   text scale 1.0 and 2.0. Unit tests for name parsing, strength normalisation, equivalence, Arabic search, null price.
   Widget test: out-of-stock medicine shows alternatives with the medical notice.
8. Docs
   Update README, CHANGES.md and docs/AUDIT.md. List what remains for Phases 2 to 4.

Ask me before assuming anything about safety rules, privacy or ranking.
