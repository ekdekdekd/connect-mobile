# EKD Connect — Mobile

iOS / Android app for [EKD Connect](https://connect.ekddigital.com) — same meetings as web and desktop.

## Screenshots

![Home](docs/screenshots/mobile-home.png)

| Screen | Path |
| --- | --- |
| Home (phone viewport) | `docs/screenshots/mobile-home.png` |

## Run

Start the Connect server from `connect-web` on `:8080`, then:

```bash
flutter pub get
flutter run
```

Debug API base: `http://127.0.0.1:8080/v1` (Android emulator: `http://10.0.2.2:8080/v1`).  
Release API base: `https://connect.ekddigital.com/v1`

## Release APK / sideload

```bash
flutter build apk --release
```

Prerelease builds are published on [GitHub Releases](https://github.com/ekdekdekd/connect-mobile/releases). On Android: enable **Install unknown apps** for your browser/file manager, download the `.apk`, open it, and install. The package id is `com.ekddigital.connect.ekd_connect_mobile`.

## Identity

`ekdekdekd/connect-mobile` · always `gsu ekdekdekd` before commit/push.
