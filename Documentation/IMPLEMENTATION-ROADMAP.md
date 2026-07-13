# NookBar implementation roadmap

This roadmap records approved completed slices and future candidates. Each future feature still requires a separate interaction and privacy review before implementation.

## Current foundation

- Top-edge overlay, hover/click lifecycle, multi-display selection, and Liquid Glass presentation.
- Battery activity with unavailable-state handling.
- Durable Shelf ingest, persistence, and management actions.
- Local Calendar Today card using EventKit events already configured in macOS.
- Local Camera Mirror with explicit consent, no recording, and session cleanup on dismissal.
- Privacy and feature controls for Calendar Today and Camera Mirror.
- Opt-in Music Activity with Apple Music and Spotify local automation, capability-gated controls, local-player lyrics, an ambient visualizer, and track-change sneak peeks.

## Next proposed milestone

### Full-screen compatibility (B-05)

Use public APIs and an explicit hide policy for full-screen content. The feature must leave normal macOS full-screen behavior intact and remain optional.

## Following candidates

- Calendar depth, beginning with selected local calendars and optional reminders before any third-party account integration.

## Music follow-ups

- Evaluate a public, distribution-safe cross-player now-playing provider without adopting private media frameworks.
- Design browser/OAuth integration for YouTube Music only after its scopes, token storage, data handling, disconnect flow, and network policy are approved.
- Consider synchronized lyrics only with a user-selected, licensed source and clear retention policy; NookBar currently shows only lyrics made available by the local Apple Music player.
- Keep the visualizer decorative unless a future user-approved audio-access design establishes a clear permission and performance model.

## Later phases

### Calendar depth

1. Add optional reminders as a separately authorized EventKit capability.
2. Introduce calendar selection and display filters for locally configured macOS calendars.
3. Design a provider-agnostic account layer before connecting third-party calendars.
4. Add opt-in Google Calendar integration, followed by other providers only when their authentication, privacy disclosure, data retention, and revoke-account flows are approved.

Third-party integrations must use user-owned authorization, least-privilege scopes, secure token storage, explicit disconnect/revocation controls, and no background data collection beyond the user-selected refresh behavior. They are not part of the current EventKit-only Calendar Today feature.
