<p align="center">
  <img src="docs/images/app-icon.png" width="128" height="128" alt="MusicPlug copper record and stylus app icon">
</p>

# MusicPlug

**Apple Music controls, one glance away.**

MusicPlug is a native macOS menu bar companion that controls Apple’s existing Music app. **It is not a separate music player:** Music handles playback, your library, streaming, and the Up Next queue. Open a small floating player, see the current track and artwork, and control playback without switching windows. A copper-accented app icon and a matching monochrome vinyl-and-stylus menu bar symbol give it a consistent identity.

Built with **SwiftUI · AppKit · Core Animation**. No third-party package dependencies.

**Distribution status:** versioned ZIP packaging and a Homebrew cask are prepared, but the first production download must still be published. Builds are ad-hoc signed and not Apple-notarized; macOS may block a downloaded app on first launch. See the [release/install guide](docs/RELEASING.md).

<p align="center">
  <img src="docs/images/player.png" width="348" alt="MusicPlug compact player showing artwork, track details, playback controls, and Open Apple Music button">
</p>

[Features](#features) · [Screenshots](#screenshots) · [Build & run](#build--run) · [User guide](docs/USER_GUIDE.md) · [Development](docs/DEVELOPMENT.md) · [Releases & Homebrew](docs/RELEASING.md) · [Upload to GitHub](docs/GITHUB.md)

## Features

| Feature | What it does |
| --- | --- |
| Now playing | Displays the Music app's current title, artist, artwork, playback position, and remaining time in the compact layout. |
| Open Apple Music | Bring Music to the front from the compact or expanded player, including while a song is playing. |
| Playback controls | Play/pause, previous/next track, seek, and adjust the Music app's volume. |
| Floating player | Drag and resize the window; the layout adapts to available space and remembers its size and position. |
| Vinyl artwork | Show a spinning record with album artwork at its center; in the compact layout, choose vinyl or square artwork. |
| Four player appearances | Album colors, Liquid Glass, Light, and Dark. Glass offers Regular/Clear material; non-album modes offer tint controls. |
| Native app icon | Layered Icon Composer asset with macOS-managed default/light, dark, clear, and tinted appearances. |
| Menu bar choices | Vinyl + stylus, vinyl, or a music note; optional spinning vinyl and track text. Template rendering follows the system's menu bar contrast. |
| Flexible interaction | Choose hover and click actions, opening/dismissal delays, a quick menu, and right-click vinyl toggling. |
| Keyboard shortcut | Optionally use Control–Option–M or Control–Option–A to toggle the vinyl/menu-note presentation. |
| Production updates | Check GitHub for published stable releases, open release notes/downloads, and update using ZIP replacement or Homebrew. No automatic code installation. |
| Personal preferences | Configure paused appearance, hide animation, quick-menu items, and launch at login. |

See the [full user guide](docs/USER_GUIDE.md) for each setting and its behavior. MusicPlug controls **Apple's Music app**, rather than acting as a standalone music player or a universal Spotify/browser controller.

## Screenshots

These are real captures of MusicPlug playing **“Searching (LP Version)” by Change**. Playback continued during capture, so the timestamps vary. The PNGs have transparent rounded corners; text, artwork, and controls were not regenerated or retouched.

### Player appearances

| Album colors | Light | Dark |
| :---: | :---: | :---: |
| ![Album colors player showing Searching by Change](docs/images/appearance-album.png) | ![Light player showing Searching by Change](docs/images/appearance-light.png) | ![Dark player showing Searching by Change](docs/images/appearance-dark.png) |

| Liquid Glass — Regular | Liquid Glass — Clear |
| :---: | :---: |
| ![Regular Liquid Glass player](docs/images/appearance-glass.png) | ![Clear Liquid Glass player](docs/images/appearance-glass-clear.png) |

The glass captures use the existing 30% shading and zero tint; their look depends on the content behind the window. All five captures use the same player size. Choose **Settings → Appearance** to change modes, or **Material** within Liquid Glass to choose Regular/Clear.

<details>
<summary>Settings, menu bar customization, and update controls</summary>

| Settings overview | Menu bar customization |
| :---: | :---: |
| ![Grouped settings and appearance picker](docs/images/settings.png) | ![Vinyl and stylus, animation, track text, and paused behavior settings](docs/images/menu-bar-settings.png) |

<img src="docs/images/updates.png" width="354" alt="General settings with version, update check, automatic checks, and release status">

</details>

The app icon and the menu bar symbol are separate: macOS styles the layered application icon; the menu bar uses a compact monochrome template image. Player appearance settings change the player window.

## Build & run

### Requirements

- A Mac with **macOS 26 or later** for the documented visual feature set.
- **Python 3.9+** for build metadata and release packaging (standard library only).
- **Full Xcode**, including `actool`, Swift, and Icon Composer support. Command Line Tools alone do not provide the complete icon build pipeline.
- Apple's **Music** app and a selected track for playback controls. A subscription is only relevant to the music you choose to play; MusicPlug does not provide a music service.

The current app was built and checked on macOS 27.3 with Xcode 27.3. Other OS/toolchain combinations have not been verified.

From the repository directory:

```sh
./build.sh
open MusicPlug.app
```

Add `--universal` to build for both Apple Silicon and Intel; `VERSION` and `BUILD_NUMBER` define release metadata.

The script compiles `MusicPlug.icon` into `Assets.car` and an `.icns` fallback, writes the app bundle metadata, compiles `MusicPlug.swift`, then ad-hoc signs and verifies `MusicPlug.app`. The generated app is ignored by Git.

Xcode is expected at `/Applications/Xcode.app`. If yours is elsewhere:

```sh
DEVELOPER_DIR="/path/to/Xcode.app/Contents/Developer" ./build.sh
```

### First launch

1. Open Music and select a track.
2. Open MusicPlug and allow it to control Music when macOS asks.
3. Use the menu bar icon to open the player; use its gear button for Settings.
4. Optionally move the built app to Applications before enabling launch at login. Quit an older running copy before launching a replacement build.

If access was denied, review **System Settings → Privacy & Security → Automation**, then use **Retry** in MusicPlug. See [troubleshooting](docs/USER_GUIDE.md#troubleshooting) for other cases.

## Privacy & permissions

MusicPlug uses Apple Events to read track metadata/artwork and control the local Music app. Preferences are stored locally using macOS user defaults. There is no analytics SDK or account sign-in. Update checks contact GitHub’s public Releases API with the installed app version as User-Agent, without a token or music metadata. Checks run on launch and daily while running by default; disable them in Settings → General. Music itself may use the network to stream music; that is separate from MusicPlug.

Launch at login is optional and uses Apple's ServiceManagement API. The build uses an ad-hoc signature, not Developer ID signing or notarization; this repository currently provides source rather than a notarized installer. Do not treat a successful local build as release signing.

## Project layout

```text
MusicPlug.swift          Player, menu bar, settings, and Music integration
ReleaseUpdates.swift    Stable release lookup and version validation
VERSION / BUILD_NUMBER  User-visible version and monotonic build number
MusicPlug.icon/          Approved editable layered app icon and SVG layers
build.sh                 Native icon compilation, Swift build, and ad-hoc signing
docs/USER_GUIDE.md       Feature details and troubleshooting
docs/DEVELOPMENT.md      Build architecture and verification notes
scripts/release.py      Verified ZIP packaging and checksum-backed cask generation
Casks/musicplug.rb       Generated Homebrew cask for the prepared release
tests/                  Release lookup and packaging configuration checks
docs/RELEASING.md        ZIP/Homebrew installation and production release procedure
docs/GITHUB.md           First upload and repository preparation
docs/CHATGPT_PROMPT.md   Optional creative artwork handoff
docs/images/            Actual screenshots and compiled icon preview
```

Local recovery backups, generated `.app` bundles, and earlier flat icon exports remain on disk but are excluded from version control.

### Up Next

The current Music AppleScript dictionary does not expose the live Up Next queue. MusicPlug does not show a guessed playlist order as the queue. Use **Open Apple Music** in the player and view Up Next in Music. Embedded queue viewing is not implemented; Spotify support is also not implemented.

## Status & licensing

This is a personal macOS utility. See [verification notes](docs/DEVELOPMENT.md#verification) for checks actually performed and their limits. The project is licensed under the [MIT License](LICENSE). The license applies to this project’s code and original assets, not third-party music, album artwork, or Apple/Spotify materials. Music artwork shown in screenshots belongs to its respective rights holders. MusicPlug is not affiliated with or endorsed by Apple.
