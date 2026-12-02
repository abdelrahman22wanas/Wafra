# Android release signing

Debug builds use the standard debug key. Release APKs and app bundles must use
the Wafra upload key; release tasks now fail before packaging if a key is not
configured or the keystore file is missing.

## Configure locally

Keep the keystore outside the repository and store its passwords in a password
manager. Create `android/key.properties` locally (it is ignored by Git):

```properties
storeFile=/absolute/path/to/wafra-upload.jks
storePassword=...
keyAlias=wafra-upload
keyPassword=...
```

For CI, provide the corresponding secrets as `WAFRA_RELEASE_STORE_FILE`,
`WAFRA_RELEASE_STORE_PASSWORD`, `WAFRA_RELEASE_KEY_ALIAS`, and
`WAFRA_RELEASE_KEY_PASSWORD`. The store-file variable should point to a
keystore file provisioned by the CI secret store.

Release builds also require a real privacy policy URL. Pass the owner-approved
canonical URL with `--dart-define=PRIVACY_POLICY_URL=https://your-domain/policy`;
the default example URL and reserved placeholder domains are rejected before
packaging. The app repeats this check at startup as a second guard.

Build with `flutter build appbundle --release --dart-define=PRIVACY_POLICY_URL=https://your-domain/policy`
and verify the resulting artifact with Android SDK Build Tools
`apksigner verify --print-certs` (APK) or `jarsigner -verify` (AAB). Compare the
certificate fingerprint with the value recorded in the organization’s password
manager and release record.

## Operational rules

- Never commit `key.properties`, a keystore, passwords, or a private key.
- Back up the upload key in the approved encrypted vault and restrict access to
  release maintainers.
- If Play App Signing is enabled, retain the upload key separately from the
  Play-managed app-signing key.
- Record the certificate fingerprint and rotation/recovery owner before the
  first external distribution.
- A local debug keystore is not a release fallback. Missing signing config is
  a hard build failure for release tasks.

The signing key and canonical privacy-policy URL have not been provisioned.
Until the owner creates and securely stores the key and chooses/hosts the URL,
a distributable release build is blocked.
