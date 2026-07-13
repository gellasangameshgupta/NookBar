# NookBar implementation roadmap

This roadmap records approved completed slices and future candidates. Each future feature still requires a separate interaction and privacy review before implementation.

## Current foundation

- Top-edge overlay, hover/click lifecycle, multi-display selection, and Liquid Glass presentation.
- Battery activity with unavailable-state handling.
- Durable Shelf ingest, persistence, and management actions.
- Local Calendar Today card using EventKit events already configured in macOS.
- Local Camera Mirror with explicit consent, no recording, and session cleanup on dismissal.
- Privacy and feature controls for Calendar Today and Camera Mirror.

## Next proposed milestone

### Music Activity (B-06)

Start with a read-only now-playing provider, explicit unavailable states, and an independent NookBar music surface. Playback controls, external application automation, and visualizers remain deferred.

## Following candidates

- Full-screen compatibility (B-05), using public APIs and an explicit hide policy.
- Calendar depth, beginning with selected local calendars and optional reminders before any third-party account integration.

## Later phases

### Calendar depth

1. Add optional reminders as a separately authorized EventKit capability.
2. Introduce calendar selection and display filters for locally configured macOS calendars.
3. Design a provider-agnostic account layer before connecting third-party calendars.
4. Add opt-in Google Calendar integration, followed by other providers only when their authentication, privacy disclosure, data retention, and revoke-account flows are approved.

Third-party integrations must use user-owned authorization, least-privilege scopes, secure token storage, explicit disconnect/revocation controls, and no background data collection beyond the user-selected refresh behavior. They are not part of the current EventKit-only Calendar Today feature.
