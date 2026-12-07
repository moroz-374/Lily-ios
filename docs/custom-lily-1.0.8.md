# Lily Custom 1.0.8 (experimental fork)

Based on the uploaded Lily 1.0.7 source snapshot and the fork's existing queue-menu change. All upstream license terms and notices remain in effect.

## New settings

Settings → Appearance → Speed dial: columns 2–5, rows 1–4, card and page limits (0/unlimited), tracks-only filter and optional random-play tile. Limits apply to cards already supplied by Home, not additional network fetching. The random tile is separate from the card limit and never exceeds a finite page limit.

Settings → Playback → Network recovery: stream retries (0–5, default 3), Retry stream errors (default off), Skip failed tracks (default on), Resume when back online (default on). Enable Retry stream errors and disable Skip failed tracks to keep a failed track selected. The native reconnect path still stops after its retry budget; automatic resume is subject to iOS lifecycle limitations. This does not bypass authentication, access restrictions, host checks or media availability.

Track menus: Play next, Add to queue and Go to artist in track lists and track cards; artist navigation in Up next and the Now Playing menu. If the track has no artist identifier, Find artist searches by its name instead. Podcast episodes retain their podcast-specific actions.

Settings → Appearance → Player → Player Live Activity: optional separate ActivityKit player with track/artist, progress, buffering, previous/play-pause/next and a deep link to Now Playing. Lyrics on the Lock Screen can be enabled independently. Start playback with Lily open. The accessory rectangular Now Playing widget can also be added on the Lock Screen. Keep the widget extension when signing and use compatible provisioning profiles for the app and its extension. ActivityKit availability, prioritization, and app launch are controlled by iOS; this does not repair conflicting code-signing identifiers or replace the system media panel/status bar.

## Verification

Source parsing and patch/metadata checks were performed on Linux. Xcode compilation, Apple-platform unit tests, installation and the new widgets must be tested on a macOS runner and a real iPhone. The fork workflow builds an unsigned-for-distribution IPA (ad-hoc local code signatures for packaging); sign it with your valid authorized signing setup before installation. It does not contain any private keys or account credentials. Last.fm keys are optional; without them Last.fm remains unavailable. New strings are translated into Russian, with English fallback elsewhere.
