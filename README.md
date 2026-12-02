# Wafra (وفرة)

Mobile app (Flutter) that helps people in Egypt find medicine that is out of
stock: which nearby pharmacy has it now, with a "last confirmed" time, and
equivalent medicines with the same active ingredient. Pilot city: Kafr Az-Zayyat.

Phase 1: real medicine data (Egyptian drug database, CC0), with **mock
pharmacies and stock reports** (clearly labelled in the app).

## Platforms

- **Android** is the supported pilot target (release APKs are built for it).
- **Web** exists as a UI preview and always uses the in-memory **mock** catalog;
  it does not use the bundled 25k-row SQLite database.
- **iOS** is not configured yet (there is no `ios/` directory).

## Data

Medicines come from the bundled Egyptian drug database (CC0), built offline into
`assets/db/drugs_v1.db` by `tool/build_drug_db.dart` and searched offline with
SQLite FTS5 (falling back to indexed `LIKE`). Counts, parse coverage and known
gaps are in [docs/DATA_QUALITY.md](docs/DATA_QUALITY.md). The dataset has no OTC
flag, so prescription status stays `unknown` unless a curated
`assets/mock/rx_overrides.json` entry says otherwise.

## Run

```
flutter pub get
flutter gen-l10n
flutter test
flutter run
```

Release builds refuse to start while the app still uses the local mock auth/data
stack unless you explicitly opt in (the fixed dev OTP is accepted regardless of
`USE_MOCKS`, so that flag does not bypass the guard):

```
flutter build apk --release --dart-define=ALLOW_MOCKS_IN_RELEASE=true   # closed pilot only
```

## Rules the code enforces

- No automatic substitution. Alternatives are suggestions with a medical notice.
- Exact alternatives need the identical set of active ingredients, an
  overlapping form and an overlapping (normalised) strength.
- Prescription status is `unknown` unless known; unknown is never shown as OTC.
- Ranking: only available stock ranks above out-of-stock; stock older than 24 h
  is "Unconfirmed" and ranks below fresh stock; no payment term.

## Design system

Tokens live in `lib/core/theme` (`app_colors.dart`, `app_typography.dart`,
`app_spacing.dart`, `motion.dart`). Feature code must read colours from
`Theme.of(context).colorScheme` or `context.semanticColors`, never hard-code
them. Status is always icon + word, never colour alone.

See `docs/archive/FIXUP_PROMPT.md` (historical; all steps are done except the
applicationId, launcher icon and Cairo fonts) and `CHANGES.md` for what changed
in this revision.
