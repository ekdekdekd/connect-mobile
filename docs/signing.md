# Mobile signing & updates

Repository: `ekdekdekd/connect-mobile`

## In-app updates (current)

**Play Store is not used yet.** Sideloaded Android builds:

1. On launch (delayed) and from **Settings → Check for updates**, the app calls GitHub Releases (`/releases/latest`).
2. If a newer `.apk` asset exists, it prompts and opens the download URL in the browser/file handler.
3. The user installs with **Install unknown apps** enabled for that source.

When Play publishing starts: use Play’s in-app update API for store builds; keep the GitHub check for internal/sideload channels. Sync `lib/app_update.dart` `kAppVersionName` with `pubspec.yaml` `version:`.

## Secrets (names only)

| Secret | Required | Purpose |
| --- | --- | --- |
| `ANDROID_KEYSTORE_BASE64` | For Play/store-ready APKs | Base64-encoded release keystore |
| `ANDROID_KEYSTORE_PASSWORD` | With keystore | Keystore password |
| `ANDROID_KEY_ALIAS` | With keystore | Key alias |
| `ANDROID_KEY_PASSWORD` | With keystore | Key password |
| `ANDROID_GOOGLE_PLAY_JSON` | Optional | Play Console upload service account |

Workflow: `.github/workflows/android-release.yml` on tags like `v0.1.1-android`.

Without keystore secrets, CI still builds an APK (Flutter default signing) suitable for internal prerelease sideload — not for Play Store.

Never commit `.jks` / `.keystore` / passwords.
