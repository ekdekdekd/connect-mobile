# Mobile signing & updates

Repository: `ekdekdekd/connect-mobile`

## Root cause (0.1.1 install failure)

The 0.1.1 sideload APK was **v2-signed only** (AGP 9 / Flutter release defaults often omit JAR **v1**). Many Android package installers report:

> APK contains no signature files

when `META-INF/*.RSA` (v1) is missing — even if the APK Signing Block (v2) is present.

**Fix:**
1. `android/app/build.gradle.kts` sets `packaging.jniLibs.useLegacyPackaging = true` so native libs are compressed (page-aligned uncompressed `.so` makes `apksigner` skip JAR v1).
2. CI strips prior META-INF sigs, zipaligns, then **re-signs with `apksigner` (`--v1-signing-enabled true --v2-signing-enabled true --min-sdk-version 21`)** using `env:` password providers (hex passwords when CI generates a keystore).
3. Publish is gated on `apksigner verify --min-sdk-version 21` reporting v1+v2 true plus `jarsigner -verify`.

## In-app updates (current)

**Play Store is not used yet.** Sideloaded Android builds:

1. On launch (~4s delay) and from **Settings → Check for updates**, the app lists GitHub Releases (including prereleases — `/releases/latest` would skip them).
2. If a newer `.apk` asset exists, it shows a dialog: **Update now** or **Update later** (never forced). “Later” dismisses that version for the session; Settings → Check again still offers it.
3. **Update now** opens the APK download URL; the user installs with **Install unknown apps** enabled for that source.

iOS: no sideload APK path; the checker no-ops off Android.

When Play publishing starts: use Play’s in-app update API for store builds; keep the GitHub check for internal/sideload channels. Sync `lib/app_update.dart` `kAppVersionName` with `pubspec.yaml` `version:`.

## Secrets (names only)

| Secret | Required | Purpose |
| --- | --- | --- |
| `ANDROID_KEYSTORE_BASE64` | **Yes** | Base64-encoded upload/release keystore (stable identity across releases) |
| `ANDROID_KEYSTORE_PASSWORD` | With keystore | Keystore password |
| `ANDROID_KEY_ALIAS` | With keystore | Key alias |
| `ANDROID_KEY_PASSWORD` | With keystore | Key password |
| `ANDROID_GOOGLE_PLAY_JSON` | Optional | Play Console upload service account |

Workflow: `.github/workflows/android-release.yml` on tags like `v0.1.6`. After `flutter build apk`, CI **apksigner resign** with v1+v2 (AGP alone can leave META-INF while `apksigner verify` still reports v1=false unless legacy JNI packaging is on).

If the secrets are missing, the release stops. Earlier releases (up to 0.1.8) were each signed with a key made up for that run, so people have to uninstall them once before installing a release signed with the permanent key. Keep a safe copy of that key: without it, no update can be installed over an existing app.

Local: put `android/key.properties` + `android/app/upload.keystore` (both gitignored patterns) or rely on debug signing with v1+v2 enabled in `build.gradle.kts`.

Never commit `.jks` / `.keystore` / passwords / `key.properties`.

## Signing on every push

A push to `main` builds a signed APK (kept 7 days, not published) once the four
`ANDROID_*` secrets are set. Only a `v*` tag publishes it to installed apps.

    scripts/set-android-secrets.sh                    # once, signed in to gh
    scripts/backup-signing-key.sh /Volumes/DRIVE/ekd-connect-keys

## Download

Latest Android APK: https://github.com/ekdekdekd/connect-mobile/releases  
Example asset: `EKD-Connect-0.1.6-android.apk`
