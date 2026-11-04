# Feature 5 · Barcode scanner

Status: **implemented**. Barcode → medicine links are stored **on this device
only** and are **personal and unverified**. The bundled Egyptian drug dataset has
no barcodes, so most scans are "not recognised" on purpose — Wafra never guesses
a product from a barcode, from similar digits or from a prefix.

## Why links are personal

A barcode is just digits. There is no authoritative mapping in the dataset, and
guessing one would risk showing the wrong medicine (a safety problem). So a scan
either opens a medicine **you** linked earlier, or offers to search by name or to
link the barcode yourself. A link is only a shortcut to a medicine page: it never
changes alternatives, ranking, stock or prescription status. Prescription status
stays `unknown` unless the curated overrides say otherwise.

> Later phase: pharmacy-verified barcode mappings from a backend would replace
> these personal links. See `docs/STATE.md`.

## User flow

```
Home search row → scan button ─┐
Search tab       → scan button ─┴→ Scanner (/scan)
  → PermissionExplainer (Allow camera / Not now)
  → camera preview + scan window + torch + close + manual entry
  → scan or type a barcode
     → linked medicine  → medicine page (/medicine/:id?linked=1) + "Linked by you" chip
     → unknown barcode  → "Barcode not recognised." sheet
                            → Search by name  → Search tab
                            → Link this barcode to a medicine → Link page
                              → search the catalog → pick a medicine
                              → confirmation (full product + "Make sure this matches the box")
                              → Save → medicine page (+ chip)

Profile → "My barcode links" → /barcode-links → list + remove
```

## Scanner `/scan`

- Full-screen camera preview with a darkened scrim, a clear scan window (with a
  token-coloured frame) and the hint *"Point the camera at the barcode on the
  box."* Controls stay readable on bright or dark images (fixed scrim, high
  contrast text).
- Formats limited to `EAN-13`, `EAN-8`, `UPC-A` and `Code 128`.
- Top actions: **Close** and **torch on/off**. Bottom: a **manual entry** field.
- **Permission**: `PermissionExplainer` first (*"The camera is only used to read
  barcodes. Nothing is saved or uploaded."*) with **Allow camera** / **Not now**.
  Allow triggers the OS camera prompt. If denied, a card explains it and offers
  **Open settings** (permanently-denied handling); manual entry always stays
  available. If the camera is unavailable, the same card appears.
- **Manual entry** accepts 8–14 digits, converts Arabic-Indic / Extended
  Arabic-Indic digits first, and behaves **exactly like a scan** (same handler).
- **Debounce**: the same code read again within `kBarcodeRescanCooldown` (2 s)
  is ignored; a light haptic fires on a successful read. The camera is stopped
  when leaving the screen and when the app goes to the background, and restarted
  on resume.

## Lookup and link flow

- Known barcode → opens the medicine page normally, with a small **"Linked by
  you"** chip (source `user`).
- Unknown barcode → the *"Barcode not recognised."* sheet with **Search by name**
  and **Link this barcode to a medicine**.
- Link page (`/barcode-link?code=…`): search the catalog, pick a medicine, then
  confirm against a card showing the full product (name, strength, form, pack
  size, active ingredient) and *"Make sure this matches the box. Your link is
  saved on this device only."* One barcode maps to one product; linking again
  **replaces** the previous link after confirmation.
- Links page (`/barcode-links`, reached from **Profile → My barcode links**):
  lists your links (medicine name + barcode) and lets you remove each one.

## Data

`barcode_links(barcode, product_id, source, created_at)` behind
`BarcodeRepository` (local implementation using SharedPreferences key
`barcode_links_v1`). `BarcodeLinkSource {user, pharmacy}` — the `pharmacy` value
is reserved for the future verified backend; every link created today is `user`.

## States

Scanning, permission explainer, denied, camera error/unavailable, unknown
barcode, linking, saved, no links yet. Everything is local, so it works fully
offline.

## Rules respected

- Never auto-substitute medicine and never guess a product from a barcode.
- Unknown prescription status is never shown as OTC (a link does not set it).
- Ranking weights / tier order untouched; links change no stock behaviour.
- Tokens only (camera overlay uses `scannerScrim` / `scannerOnScrim`), ARB for
  Arabic + English, targets ≥ 44 dp, text ≥ 12 sp, 200% text scale,
  `EdgeInsetsDirectional`, Semantics ("Barcode found" / "Barcode not
  recognised"), reduced motion respected.

## What must be checked on a real phone

The camera cannot run on an emulator or in widget tests. On a real device
verify: the OS camera prompt appears after **Allow camera**; a real EAN-13 /
EAN-8 / UPC-A / Code 128 scan is read; torch toggles; the camera stops when
leaving the screen and on background/recall; haptics fire; the preview is
readable in bright light; and the "Open settings" path after a permanent denial.
