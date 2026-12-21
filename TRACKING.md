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
- **Mobile meeting parity:** Android screen sharing with a MediaProjection foreground service; chat replies and emoji insertion; transient participant reactions; Personal Room settings (title, passcode, lobby, authentication, video defaults, chat access). iOS screen sharing is intentionally unavailable until a ReplayKit broadcast extension and App Group signing are configured.
- **Network diagnostics:** copy a privacy-conscious JSON report with connection state, participant count, active-track traffic and quality stats, and sent/received totals. Selected ICE route is explicitly unavailable through the public LiveKit Flutter track-stats API.

## Meeting capability matrix

| Join | Mute | Cam | Remote A/V | Chat | Share | Reactions | Personal Room |
| --- | --- | --- | --- | --- | --- | --- | --- |
| done | done | done | done (needs LIVEKIT_*) | done (reply + emoji) | Android | done | done |

Release candidate: **0.1.9+12** — includes meeting parity updates, the official 3-person EKD Connect branding, and network diagnostics. Android APK publishing remains a prerelease; iOS distribution is not configured.

## Next
- Add iOS ReplayKit Broadcast Upload Extension and App Group signing before exposing screen sharing on iOS
- When publishing to Play: add Play in-app updates for store builds
