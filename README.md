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

Default API base: `http://127.0.0.1:8080/v1`. On the **Android emulator**, use `http://10.0.2.2:8080/v1`.  
Production: `https://connect.ekddigital.com/v1`

## Identity

`ekdekdekd/connect-mobile` · always `gsu ekdekdekd` before commit/push.
