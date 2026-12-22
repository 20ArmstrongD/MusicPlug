# MusicPlug user guide

[Back to README](../README.md)

## Player controls

![Compact player](images/player.png)

The floating player displays track title, artist, artwork, elapsed time, and playback controls. In the compact layout the right-hand time shows time remaining. Layout changes with window size; the larger control layout shows the total duration beside the timeline.

- **Open Apple Music (arrow leaving a window):** launches Music or brings its existing window forward, without changing playback. Available beside the compact transport controls and in the expanded player header.
- **Play/pause:** controls playback in Music.
- **Previous / next:** asks Music to move to the previous or next track.
- **Timeline:** drag to seek; the new position is sent when you release the slider.
- **Volume:** opens the volume control and changes Music's volume, rather than the Mac's master volume.
- **Artwork:** the compact player can show a vinyl record or square artwork. The record spins while playing.
- **Gear:** opens Settings.
- **Chevron:** hides the player while leaving MusicPlug in the menu bar.

Drag the player by its background and resize it to choose a compact or larger layout. Its minimum size is 285 × 160 points. The app remembers player dimensions and position, keeps the panel inside the current display's usable area, and supports use alongside full-screen apps. Playback and track details refresh approximately once per second.

## Up Next and Apple Music

MusicPlug is a remote control for Apple’s Music app, not an independent music player. Music owns audio playback and the listening queue. Click **Open Apple Music** to switch to Music, then open its Up Next view.

The installed Music scripting dictionary does not expose the live Up Next queue. Current playlist order is not a reliable replacement when shuffle, Play Next, or autoplay is involved, so MusicPlug does not display a speculative queue. No extra Accessibility permission or UI scripting is introduced for this feature.

## Appearance

See the [animated appearance walkthrough](images/appearance-switching.gif) to follow the appearance menu and compare the player modes.

### Real appearance examples

| Album colors | Light | Dark |
| :---: | :---: | :---: |
| ![Album colors appearance](images/appearance-album.png) | ![Light appearance](images/appearance-light.png) | ![Dark appearance](images/appearance-dark.png) |

| Liquid Glass — Regular | Liquid Glass — Clear |
| :---: | :---: |
| ![Regular glass appearance](images/appearance-glass.png) | ![Clear glass appearance](images/appearance-glass-clear.png) |

All examples show “Searching (LP Version)” by Change in the same player layout. Glass appearance depends on the background behind the window. Transparent corners let the captures sit cleanly on either light or dark documentation backgrounds.

![Settings overview](images/settings.png)

| Mode | Behavior and controls |
| --- | --- |
| Album colors | Uses enlarged, blurred album artwork with a dark overlay as the player background. |
| Liquid Glass | Native glass on macOS 26+, with Regular/Clear material, glass shading, tint color, and tint strength. |
| Light | Light player surface with adjustable shade, tint color, and tint strength. |
| Dark | Dark player surface with adjustable shade, tint color, and tint strength. |

**Reset appearance controls** restores the shading, tint, and glass defaults without selecting a different appearance mode. Settings use native controls and are stored locally.

The application icon's Default, Dark, Clear, and Tinted styles follow macOS **Appearance → Icon & widget style**. These are independent of the player window's appearance picker. The menu bar symbol uses macOS template rendering so it stays monochrome and legible, including when highlighted.

## Player window

- **Hide animation:** Genie, Scale, Fade, or None.
- **Show gear only on hover:** reduces visible chrome until the pointer enters the player.
- **Compact player vinyl:** chooses a vinyl visualization instead of square album artwork in the compact player.
- **Compact player:** returns the player to its compact dimensions.
- **Move below menu bar:** clears the saved position and returns the player below its menu bar icon.

## Menu bar icon

Follow the [animated menu customization walkthrough](images/menu-customization.gif) to see the native icon picker and how the music-note option changes the available controls.

![Menu bar customization](images/menu-bar-settings.png)

| Setting | Options |
| --- | --- |
| Icon | Vinyl + stylus, Vinyl, Music note. |
| Spin menu bar vinyl | Animate the record grooves while Music is playing; disabled for the music-note choice. |
| Track text | None, Title, Title and artist; long text is truncated to keep the status item bounded. |
| Paused | Keep visible, Dim, Music note only. Music note only also hides track text while paused. |

The vinyl/stylus design mirrors the app icon's record, center label, and triangular stylus without using color or a full-size icon in the menu bar.

## Hover, click, and shortcuts

- **On hover:** Show player, Quick menu, or Nothing.
- **Open after:** immediately, 0.35, 0.5, 1, or 2 seconds.
- **Hide after leaving:** immediately, 0.5, 1, 2, 3, or 5 seconds, or Never.
- **On click:** show/hide the player, show the quick menu, or do nothing.
- **Right-click toggles vinyl:** switches between the selected vinyl presentation and the music note.
- **Menu bar vinyl shortcut:** None, Control–Option–M, or Control–Option–A. This toggles the icon presentation; it is not a play/pause shortcut.

At least one of hover or click must remain available. The hover logic allows travel between the menu bar icon and the player and avoids dismissing the player during volume adjustments or resizing. If a shortcut is already in use, Settings displays an error so you can select the alternative.

## Quick menu

The quick menu can include Show/Hide Player, Play/Pause, and Quit MusicPlug. Settings always remains available. Assign Quick menu to hover or click in Menu bar actions to open it that way.

## Production updates

Settings → General shows the installed version/build, **Check for Updates…**, an update-check status, and **Check for updates automatically**. The quick menu also provides **Check for Updates…** (or **Update Available…** when an update has been found).

Automatic checks run at launch and every 24 hours while MusicPlug stays running; disable the toggle to stop them. A new stable release opens an offer to view its official GitHub release page. Manual checks distinguish no published release, already up to date, a newer release, and network/server errors. Drafts, prereleases, and releases without the expected universal ZIP are not offered. No GitHub account or music data is sent.

- ZIP installation: download the newer ZIP, quit MusicPlug, and replace the app in Applications.
- Homebrew installation: quit MusicPlug, run `brew update` and `brew upgrade --cask 20ArmstrongD/musicplug/musicplug`, then reopen it.

Music keeps playing independently. MusicPlug does not silently download or install code. Builds are not Apple-notarized, so macOS may block first launch. Use the [published release](https://github.com/20ArmstrongD/MusicPlug/releases/tag/v1.0.0); see [Releases & Homebrew](RELEASING.md) for installation details.

## Launch at login

Enable **General → Launch at login** to register MusicPlug with macOS. If approval is required, follow the message to System Settings → Login Items. Keep the built app in a stable location and avoid keeping multiple running copies.

## If macOS blocks first launch

MusicPlug 1.0.0 is not Apple-notarized. A download may be blocked because macOS cannot verify its developer or check it for malicious software. If you trust the [official release](https://github.com/20ArmstrongD/MusicPlug/releases/tag/v1.0.0) and believe the download is intact, Apple's supported per-app exception is:

1. Extract the ZIP, move **MusicPlug.app** to **Applications**, and try opening it once.
2. Open **System Settings → Privacy & Security** and find MusicPlug's blocked-app notice in the security area.
3. Choose **Open Anyway**, then authenticate if requested.
4. Confirm **Open** when macOS asks again.

This authorizes that copy of the app; it does not notarize it. Managed Macs may withhold this option—ask your administrator. A malware or damaged-app warning is different: stop and investigate rather than treating it as routine first-launch approval.

See [Apple's official instructions](https://support.apple.com/en-us/102445). No Terminal commands or global security changes are needed for these steps.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Developer verification / notarization warning | Follow [macOS first-launch instructions](#if-macos-blocks-first-launch) only for a trusted, intact download. |
| Open Apple Music | Launch Music using the provided button, then choose a track. |
| Choose a song in Music | Music is running but has no usable current track. |
| Automation permission message | Allow MusicPlug to control Music in Privacy & Security → Automation, then select Retry. |
| Missing artwork | Some tracks do not provide artwork. MusicPlug retries unavailable artwork periodically. |
| Player is in an inconvenient position | Use Move below menu bar; reconnecting displays also triggers placement recovery. |
| Shortcut unavailable | Choose the other built-in shortcut or disable the shortcut. |
| Updated source but old behavior | Quit the running MusicPlug instance, rebuild, and launch the new app. |
| Updated app icon still looks old | Quit/reopen the app and revisit the folder in Finder; native icon caches can lag behind an in-place rebuild. |
| Icon compilation fails | Confirm full Xcode is installed. Restricted execution environments can prevent `actool`'s icon exporter from running; build from your normal Terminal session. |

Playback features depend on the Music app's Apple Events interface and the availability of a current track. MusicPlug does not implement streaming, offline downloads, playlist editing, a library browser, or controls for other music services.
