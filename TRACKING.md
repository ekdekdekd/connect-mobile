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

## Next
- Full Personal Room settings screen (API ready in connect-web)
- When publishing to Play: add Play in-app updates for store builds
