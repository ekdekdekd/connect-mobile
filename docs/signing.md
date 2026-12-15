# Mobile signing secrets

Repository: `ekdekdekd/connect-mobile`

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
