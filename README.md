# NookBar

NookBar is a macOS top-edge companion: a compact, non-activating surface that expands into a lightweight system-status space without becoming a traditional window.

## Current capabilities

- Stays available from the menu bar after its settings window closes.
- Renders a top-centred surface on all displays or a selected display, using stable display UUIDs.
- Expands from hover or click with configurable hover delay and reversible animation.
- Uses Liquid Glass on macOS 26 when available, with accessible material and high-contrast fallbacks on earlier systems.
- Shows live internal-battery percentage and charging state, with immediate macOS power-source updates and a polling fallback.
- Offers an opt-in Today card for upcoming calendar events; NookBar never requests reminder access in this first Calendar slice.
- Offers an opt-in local Camera Mirror that creates no recordings and releases the camera when dismissed.
- Provides opt-in Music Activity for Apple Music and Spotify. Its expanded card shows local player metadata, artwork or a player-icon fallback, timeline, and only the controls supported by that provider. It asks for macOS Automation approval only after you enable the selected provider. Apple Music local lyrics, a compact track-change sneak peek, and an ambient (non-audio-capturing) visualizer are optional. YouTube Music currently opens as a browser handoff; it has no browser automation or account connection.
- Provides a persistent Drop Pad for files, HTTP(S) links, and text; dragging an accepted item over compact NookBar opens the pad before release. Text and links survive restarts as values, while files use security-scoped bookmarks to retain access. If a file can no longer be resolved, its Shelf row remains visible as a disabled “Reconnect file” item instead of disappearing.
- Lets you manage Shelf items from the expanded surface: share any item, Quick Look and reveal available files, reconnect missing files, drag items back out, or remove any item.

## Requirements

- macOS 14 or later
- Xcode 26 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.44 or later

## Build and test

```sh
xcodegen generate
xcodebuild -project NookBar.xcodeproj -scheme NookBar -destination 'platform=macOS' test
```

The generated app is available at `build/` or the Derived Data path chosen by Xcode.

## Development workflow

Work is intentionally incremental. Each approved feature is developed on its own `codex/feature-*` branch, verified with focused tests and the full suite, then documented in [the behavior matrix](Documentation/BEHAVIOR-MATRIX.md).

## Product boundary

NookBar has its own code, visual design, copy, tests, and product identity. It does not include third-party assets, credentials, signing material, update infrastructure, or restricted content from any reference application.

## License

NookBar is licensed under the [GNU General Public License v3.0](LICENSE).
