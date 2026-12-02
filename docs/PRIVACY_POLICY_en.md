# Wafra privacy policy (English draft)

Status: **draft, not published.** Last updated: 2026-11-07.

Wafra (وفرة) helps you find medicine that is in stock at nearby pharmacies in
Egypt. This draft describes exactly what the current pilot build stores on your
device and which Android permissions it asks for. It is based on the app code and
the merged release manifest, not on a future backend.

> Draft placeholders: the controller name, contact address and policy URL must
> be replaced before this is published. See “Draft notes” at the end.

## 1. The short version

- Wafra’s own features work offline. The pilot has **no Wafra account server, no
  Wafra analytics, no advertising and no Wafra tracking**.
- The bundled Google ML Kit barcode scanner is a third-party component. It sends
  diagnostic metrics to Google, but **not your camera images or scan results**
  (see §5).
- Your medicine catalog, searches, saved items, alerts, barcode links and
  sign-in session are stored **only on this device**.
- The only runtime permission the app needs for its main features is **camera**
  (for barcode scanning), and you can refuse it and type the barcode instead.
  **Notifications** are optional and used only for stock alerts.
- Wafra does not sell your data and does not share it with advertisers.

## 2. Who is responsible

The Wafra pilot is operated by **[CONTROLLER NAME]** (“Wafra”, “we”).
Contact: **[PRIVACY CONTACT EMAIL]**.

## 3. What the app stores on your device

Everything below is inside the app’s private storage. Android keeps it separate
from other apps. Shared preferences are not encrypted at rest by the operating
system; the sign-in session uses Android’s encrypted keystore-backed storage.

### 3.1 Shared preferences

| Key | What it contains | Why it is stored |
| --- | --- | --- |
| `onboarding_seen_v1` | `true` / `false` | Show the introduction only once |
| `recent_searches_v2` | Your last 10 search terms | Recent-search shortcuts |
| `anonymous_install_id` | A random 32-character id created on this install | Count one patient report per pharmacy/medicine per day without using your phone number |
| `barcode_links_v1` | Barcode digits, the medicine id you linked, link source, creation time | Personal barcode → medicine shortcuts |
| `saved_medicines_v1` | Medicine ids you saved | Your saved medicines |
| `saved_pharmacies_v1` | Pharmacy ids you saved | Your saved pharmacies |
| `restock_alerts_v2` | Followed medicine id and name, chosen radius (1, 3 or 5 km), creation time | Stock alerts |
| `restock_alert_events_v1` | Up to 50 alert cards: medicine name, pharmacy name, time, seen flag | The in-app alerts feed |
| `pharmacy_pending_updates_v1` | Pharmacy id, medicine id, stock status, source and time of updates made while offline | Pharmacist offline queue (pharmacist accounts only) |
| `pharmacy_hours_v1` | Opening hours per pharmacy | Pharmacist opening-hours edits (pharmacist accounts only) |
| `pharmacy_recent_items_v1` | Recently edited medicine ids | Pharmacist convenience list (pharmacist accounts only) |

The old `recent_searches_v1` key is read once for migration and then deleted.

### 3.2 Encrypted secure storage

| Key | What it contains | Why it is stored |
| --- | --- | --- |
| `auth_session_v1` | Your Egyptian mobile number (`01xxxxxxxxx`), your role (patient or pharmacist) and whether a pharmacist account is verified | Keep you signed in |
| `auth_token_v1` | A placeholder value `mock-token-<phone>` | Phase 1 only; there is no real server token yet |

In this pilot, sign-in is simulated on the device. The app accepts a fixed
development code and does **not** send an SMS and does **not** contact a Wafra
server. Your phone number is not sent to Wafra or to Google by the app.

### 3.3 Files and operating-system data

| Data | What it contains | Why it is stored |
| --- | --- | --- |
| `drugs_v1.db` | A local copy of the bundled medicine catalog (public drug data, about 25,000 rows) in the app support directory | Offline search |
| `drugs_v1.db.version` | The catalog data version number | Re-copy the catalog after an app update |
| Notification channel `wafra_stock_alerts_v1` | Stock-alert notifications you have received | Local notifications |
| Camera frames | Barcode images while the scanner is open | Decoded in memory by the on-device Google ML Kit model; Wafra does not store or upload the images. ML Kit sends separate diagnostic metrics to Google (see §5) |

Android may include app data in your device backup (for example Google Drive
backup) if you have backups enabled. That backup is controlled by your Android
settings and your Google account, not by Wafra. You can turn it off in Android
settings.

## 4. Permissions the app requests

The merged release manifest for version `0.1.4+5` requests these permissions:

| Android permission | When it is used | Is it required? |
| --- | --- | --- |
| `android.permission.CAMERA` | Reading a barcode while the scanner screen is open | No. You can deny it and type the barcode or search by name |
| `android.permission.POST_NOTIFICATIONS` | Showing stock alerts (Android 13 and later) | No. The in-app alert list still works |
| `android.permission.VIBRATE` | Vibrating for a stock notification | No. It is added by the local-notifications library |
| `android.permission.INTERNET` | Used by the bundled Google ML Kit scanner to send diagnostic metrics and check for component updates | No. Wafra’s own features do not use the network; the permission is added by the ML Kit dependency |
| `android.permission.ACCESS_NETWORK_STATE` | Lets ML Kit check whether a network is available before sending its metrics | No. Added by the same ML Kit dependency |

The manifest also declares
`io.github.abdelrahman22wanas.wafra.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`.
That is an app-internal signature permission created by AndroidX so the app’s
own broadcast receivers are not exported to other apps. It is not a user
permission and grants no access to personal data.

The app declares the camera as optional (`android.hardware.camera` is
`required="false"`), so devices without a camera can still install it.

`INTERNET` and `ACCESS_NETWORK_STATE` are normal Android permissions, so Android
does not show a runtime prompt for them. They are present because the bundled
Google ML Kit barcode scanner includes a diagnostics component
(`com.google.android.datatransport:transport-backend-cct`). Wafra’s own Dart
code has no HTTP client and makes no network calls of its own.

## 5. What leaves the device

Wafra itself does not upload your saved items, searches, alerts, barcode links,
phone number or session. There is no Wafra account server, no cloud sync, no
Wafra analytics SDK, no crash-reporting SDK and no advertising SDK.

### 5.1 Google ML Kit diagnostic metrics

The barcode scanner uses Google ML Kit’s **on-device** barcode model, which is
bundled in the app. Camera images and scan results stay on the device. However,
Google states that ML Kit sends metrics about the performance and use of its
APIs to Google. According to Google’s ML Kit Android data disclosure, this can
include:

- device information (manufacturer, model, OS version and build, available ML
  hardware accelerators);
- app package name and app version;
- per-installation identifiers that are not intended to uniquely identify you or
  your device;
- performance metrics (such as latency);
- API configuration (such as image format and resolution);
- input and output sizes, feature version, event types and error codes.

Google says it uses this data for diagnostics and usage analytics, to maintain
and improve ML Kit, and to detect misuse. ML Kit encrypts it in transit with
HTTPS and does not send it to third parties. Wafra does not receive these
metrics. See Google’s ML Kit terms
(<https://developers.google.com/ml-kit/terms>) and Android data disclosure
(<https://developers.google.com/ml-kit/android-data-disclosure>).

### 5.2 Actions that open another app

Some actions open another app that you choose:

- **Call** opens your phone dialer with the pharmacy’s number.
- **Directions** opens Google Maps with the pharmacy’s address.
- **Privacy policy** and **data sources** open the link in your browser.

Those other apps and services have their own privacy policies. Wafra does not
control what they collect.

## 6. Sharing and selling

Wafra does not sell, rent or share your personal data with advertisers, data
brokers or other third parties. There is no paid placement in the app. The only
third-party data flow in the pilot is the Google ML Kit diagnostic data described
in §5.1, which goes to Google and not to Wafra.

## 7. Keeping and deleting data

Data stays on your device until you remove it:

- **Saved items, alerts, recent searches and barcode links** can be changed or
  cleared from their screens in the app.
- **Delete account** clears your sign-in session and the onboarding flag.
  Other device-only data (saved lists, alerts, searches, barcode links) remains
  until you clear the app’s storage or uninstall it. Server-side account
  deletion does not exist yet because there is no server account.
- **Uninstalling Wafra** or using Android’s “Clear storage” removes all app
  data from the device. A device backup may still contain a copy until it
  expires under your backup provider’s rules.

## 8. Security

The app keeps data in Android’s app-private storage. The sign-in session and
placeholder token use `flutter_secure_storage`, which encrypts values with
AES-GCM and keeps the wrapping key in the Android keystore. ML Kit sends its
diagnostic metrics over HTTPS. No method of storage or transmission is perfectly
secure, but Wafra does not send your saved data, searches, phone number or
session over a network in the pilot.

## 9. Children

Wafra is a medicine-finding tool for the general public and is not directed at
children. It does not knowingly collect personal data from children.

## 10. Changes

If this policy changes, the “Last updated” date will change and the new draft
will be published at the policy URL before a build that behaves differently is
released.

## 11. Contact

Questions or requests: **[PRIVACY CONTACT EMAIL]**.

---

## Draft notes (remove before publishing)

1. Replace `[CONTROLLER NAME]`, `[PRIVACY CONTACT EMAIL]` and host this file at
   the URL used by `Env.privacyPolicyUrl`.
2. The in-app “Delete account” dialog says it clears **all local data**, but
   `AuthRepository.wipeLocalData()` currently clears only the session and the
   onboarding flag. Fix the wipe or the dialog before publishing; this policy
   describes the current behaviour.
3. **ML Kit permissions:** the release APK requests `INTERNET` and
   `ACCESS_NETWORK_STATE` because `mobile_scanner` pulls in Google ML Kit and
   its `transport-backend-cct` diagnostics component. This was verified with
   `aapt2 dump permissions` on the `pre-pilot-1` APK. If the pilot must ship
   with no network permission at all, the scanner dependency or its telemetry
   must be changed and the scanner re-tested; that is a privacy/behaviour
   decision, not a packaging-only change. Update this policy if it is done.
4. Re-check the merged release manifest after any dependency change. The
   permission list above is for version `0.1.4+5` with the current plugins.
5. Have the final text reviewed for Egyptian consumer-protection and
   data-protection requirements; this is a product draft, not legal advice.
