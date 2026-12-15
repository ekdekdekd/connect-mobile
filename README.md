# EKD Connect — Mobile

Flutter iOS / Android client (PRD §12.4).

## Run

Start the Go API from `ekd-connect-web` on `:8080`, then:

```bash
flutter pub get
flutter run
```

Default API base: `http://127.0.0.1:8080/v1`. On the **Android emulator**, change `EkdConnectClient.baseUrl` to `http://10.0.2.2:8080/v1`.

Join → lobby → room talks to the API. `livekit_client` is **not** embedded yet — MSC-035 / MTG-343 wait on LiveKit credentials and device proofs (`ekd-connect-web/docs/proofs/msc-035-flutter.md`).

No local recording in R1 (MTG-361).

## Identity

`fomfun00/ekd-connect-mobile` · always `gsu fomfun00`.
