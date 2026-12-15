# EKD Connect Mobile — tracking

See parent `../TRACKING.md`.

**Product:** https://connect.ekddigital.com  
**Repo:** https://github.com/ekdekdekd/connect-mobile · `gsu ekdekdekd`

## Architecture
- Media via same API as web: self-hosted LiveKit OSS JWT (`LIVEKIT_*` on API host only). No LiveKit Cloud dependency in the client.

## Done
- Join passcode parity: prejoin passcode field + `ApiException.userMessage` for `EKDC-MEET-019`
- Join parses canonical `/j/{meetingId}?pwd=` PMI links; personal-room + claim-host API helpers
- **Sideload auto-update prompt:** GitHub Releases APK check on launch + Settings (Play in-app updates not used yet; see `docs/signing.md`)
- **LiveKit room parity:** `livekit_client` + `lib/room/{live_session,room_screen,protocol}` — mute/camera/hand/chat/remote video when API `media.mode=live`; Android/iOS mic+camera permissions

## Meeting capability matrix

| Join | Mute | Cam | Remote A/V | Chat |
| --- | --- | --- | --- | --- |
| done | done | done | done (needs LIVEKIT_*) | done |

Release: **0.1.3+5** — EKD launcher icons (mipmap + anydpi adaptive), **v1+v2 signed** APKs (fixes “no signature files”), flexible Update now / Update later via GitHub Releases. Tag `v0.1.3` triggers android-release workflow.

## Next
- Screen share + reactions parity with web (`flutter pub get` required; Flutter SDK must be on PATH)
- Full Personal Room settings screen (API ready in connect-web)
- When publishing to Play: add Play in-app updates for store builds
