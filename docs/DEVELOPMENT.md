# Development

[Back to README](../README.md)

## Architecture

MusicPlug uses `MusicPlug.swift` for the UI/player, `ReleaseUpdates.swift` for the Foundation-only release client, and a shell build script. Preserve this small structure unless a concrete change needs more separation.

- **Player:** owns the status item and floating panel, Music Apple Events, settings, timers, window placement, and shortcut registration.
- **Panel:** SwiftUI player and grouped settings views hosted in AppKit.
- **VinylView / Vinyl:** Core Animation-backed record artwork, with rotation paused/resumed according to playback state.
- **HoverGate / HoverExit:** hover delay, suppression, travel, and dismissal behavior.
- **Menu bar drawing:** cached 18-point `NSImage` template frames; the stationary stylus and center label stay fixed while groove arcs rotate.
- **App icon:** editable Icon Composer document in `MusicPlug.icon`, compiled by `actool`. Keep its SVG layers and JSON together.

Music metadata is read through `NSAppleScript`; the app requests Automation permission using its Info.plist usage description. Preferences use `@AppStorage` / `UserDefaults`. Login registration uses `SMAppService`, and keyboard shortcut registration uses Carbon.

## Build

```sh
./build.sh
```

The build script expects a normal macOS environment (`TMPDIR` falls back to `/tmp`) and full Xcode at `/Applications/Xcode.app` unless `DEVELOPER_DIR` is supplied. It does not install dependencies or publish anything. It outputs `MusicPlug.app` beside the source, with bundle identifier `local.donnie.MusicPlug`, menu bar-only `LSUIElement` behavior, compiled icons, and an ad-hoc signature.

The script writes the app in place. Quit the running copy before replacing a build, and preserve a local backup when making changes you may need to undo. Backups and generated apps are deliberately ignored by Git.

## Verification

Completed locally on 2026-12-21, using macOS 27.3 / Xcode 27.3:

- The full existing build script successfully compiled the approved copper Icon Composer asset and app from the user's Terminal session.
- The subsequent menu bar update compiled successfully with `swiftc`; the already-compiled approved app icon resources were preserved byte-for-byte.
- `codesign --verify --deep --strict` passed for the rebuilt application.
- Finder displayed the compiled application icon under native Default/light, Dark, Clear, and Tinted icon styles; the original system style was restored.
- The menu bar drawing function was rendered in light/dark preview backgrounds; the rebuilt app relaunched and displayed current Music metadata and playback controls.
- Documentation images were captured from the running app. No app functionality or build behavior was changed for the initial repository preparation. The subsequent Open Apple Music enhancement added a native NSWorkspace action in both player layouts and a visible launch-error alert.

The Open Apple Music enhancement compiled and passed app signature verification. The rebuilt compact player exposed an accessible Open Apple Music button; the action was exercised while a track continued playing, and the player screenshot was refreshed. Launching Music from a fully closed state and the missing-application/error alert path were not manually exercised. The installed Music scripting dictionary was inspected and exposes no live Up Next queue class, command, or property.

The restricted agent environment could not run `actool`'s icon exporter, even with the previous icon; this is why the full build was completed in the user's Terminal. Release-client tests and packaging-configuration tests are now included; there is no broad UI regression suite, CI, notarization, or Intel/Apple Silicon runtime compatibility matrix. Visual checks and a successful build do not establish every playback, multi-display, permission, or login-item edge case.

For a functional change, run focused checks appropriate to it, then verify:

```sh
swiftc -typecheck -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/MusicPlugCache" MusicPlug.swift ReleaseUpdates.swift
codesign --verify --deep --strict --verbose=2 MusicPlug.app
```

Before distributing a build, manually exercise playback/seek/volume, permission denial/retry, hover and click actions, menu choices, shortcut conflicts, player resize/placement, and launch-at-login behavior as relevant. Do not claim unexecuted checks passed.

## Assets and screenshots

`docs/images/player.png`, `settings.png`, and `menu-bar-settings.png` are actual application-window captures. `app-icon.png` is the native `.icns` export from the compiled copper icon, not the obsolete flat PNG retained locally. The screenshots use Album colors and show real music artwork/metadata; they are documentation captures, not product artwork or an endorsement by the music's rights holders.

Keep screenshots honest: do not synthesize controls, features, or operating-system UI. Creative promotional images can be prepared separately using the [ChatGPT handoff](CHATGPT_PROMPT.md).

## Production distribution

See [RELEASING.md](RELEASING.md) for the version/build policy, universal ZIP packaging, exact archive checksum and Homebrew cask, and manual publication steps. The update client uses the public GitHub API; it does not install updates. The code uses an explicit `@main` entry point now that the app has multiple Swift source files. No Sparkle dependency or signing keys were introduced.

Local verification for this change: production filtering/version/HTTP/offline tests passed using an injected URLSession; all Python release-configuration tests passed; both arm64 and x86_64 optimized app builds compiled. The extracted ZIP passed code-signature verification, and its checksum matches the generated cask and manifest. Duplicate packaging was refused without modifying the existing ZIP. Ruby syntax checking passed for the cask. The relaunched app displayed version 1.0.0/build 2, performed a real manual check reporting no production releases, and allowed automatic checking to be toggled off/on. Playback continued after returning to the player. `docs/images/updates.png` captures the actual controls. Full icon compilation used the previously verified approved resources via explicit `--reuse-icon`, because this session cannot run actool's exporter; no icon source changed. Real Homebrew install/upgrade and Intel runtime testing have not been performed.

## Screenshot refresh

The player and appearance gallery were captured live while “Searching (LP Version)” by Change played. Album colors, Light, Dark, and both Liquid Glass materials use the same player dimensions. Original appearance, Regular glass material, tint/shading, disclosure state, and player layout were restored; playback was not paused or changed. Settings/menu/update captures were refreshed as well.

Screenshot JPEGs were converted losslessly from their decoded pixels to PNG, with a supersampled rounded alpha mask applied only at the window perimeter. Every RGB pixel and original image dimension was preserved; no UI, text, or artwork was generated or retouched. Raw captures are retained in the ignored local backups folder. The application icon preview remains unchanged.

## Animated walkthroughs

`docs/images/menu-customization.gif` and `appearance-switching.gif` are six-frame looping walkthroughs assembled from genuine MusicPlug window captures, with editorial captions and pauses between steps. They are not continuous recordings of the system menu bar or fabricated UI. The menu walkthrough shows the settings icon picker, selecting Music note, restoring Vinyl + stylus, and returning to the player. The appearance walkthrough shows the native appearance picker and the current player in Album colors, Regular Liquid Glass, Light, and Dark.

Captured while “Rodney Yates” by David Holmes played. Playback was not paused or skipped. Original icon, animation, appearance, material, shading/tint, and disclosure settings were restored. Only the screenshot perimeter was masked before compositing; GIF palette quantization is lossy. Both GIFs have transparent outer corners, loop indefinitely, use a 416 × 444 canvas, and are under 220 KB. Raw captures, accessibility-state receipts, renderer, and PNG previews are retained locally under ignored `.build/demo/`.
