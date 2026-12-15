# EKD Connect Mobile — tracking

See parent `../TRACKING.md`.

**Product:** https://connect.ekddigital.com  
**Repo:** https://github.com/ekdekdekd/connect-mobile · `gsu ekdekdekd`

## Architecture
- Media via same API as web: self-hosted LiveKit OSS JWT (`LIVEKIT_*` on API host only). No LiveKit Cloud dependency in the client.

## Done
- Join parses canonical `/j/{meetingId}?pwd=` PMI links; personal-room + claim-host API helpers

## Next
- Full Personal Room settings screen (API ready in connect-web)
