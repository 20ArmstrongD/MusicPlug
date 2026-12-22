<p align="center">
  <img src="docs/images/app-icon.png" width="112" height="112" alt="MusicPlug record and copper stylus icon">
</p>

<h1 align="center">MusicPlug</h1>

<p align="center"><strong>Your music. Within reach.</strong></p>

<p align="center">
  A small, native menu bar companion for Apple Music on macOS.<br>
  See what’s playing, skip a track, and get back to what you were doing.
</p>

<p align="center">
  <a href="https://github.com/20ArmstrongD/MusicPlug/releases">View releases</a> ·
  <a href="#install">Install</a> ·
  <a href="#see-it-in-action">Watch walkthroughs</a> ·
  <a href="#choose-your-look">Appearance gallery</a> ·
  <a href="docs/USER_GUIDE.md">User guide</a>
</p>

<p align="center">
  <img src="docs/images/player.png" width="368" alt="MusicPlug playing Searching by Change, with album artwork, timeline, playback controls, and an Open Apple Music button">
</p>

MusicPlug gives **Apple’s existing Music app** a compact floating controller. Music still handles your library, streaming, audio playback, and Up Next queue. MusicPlug keeps the controls close while you work.

## A little player that fits your Mac

- **Control the essentials.** Play/pause, skip, seek, and adjust Music’s volume without switching windows.
- **Keep the song in view.** See the title, artist, album artwork, elapsed time, and time remaining in the compact player.
- **Put it where you want it.** Drag and resize the floating window; MusicPlug remembers its size and position.
- **Make it yours.** Choose album-inspired colors, Liquid Glass, Light, or Dark, with shading and tint options where available.
- **Keep the menu bar tidy.** Pick vinyl + stylus, vinyl, or a music note. Add spinning grooves or track text if you like.
- **Jump into Music.** Open Apple Music directly from the player whenever you want your library or Up Next.

## See it in action

| Customize the menu bar | Switch appearances |
| :---: | :---: |
| ![Looping walkthrough of the native menu bar icon picker, music note option, and restored vinyl-and-stylus setting](docs/images/menu-customization.gif) | ![Looping walkthrough of the appearance picker and Album colors, Liquid Glass, Light, and Dark player](docs/images/appearance-switching.gif) |

Real app captures, paused between steps for readability. Open either GIF for a larger view.

## Choose your look

Same player, five looks. These are real screenshots playing **“Searching (LP Version)” by Change**.

| Album colors | Light | Dark |
| :---: | :---: | :---: |
| ![Album colors appearance](docs/images/appearance-album.png) | ![Light appearance](docs/images/appearance-light.png) | ![Dark appearance](docs/images/appearance-dark.png) |

| Liquid Glass · Regular | Liquid Glass · Clear |
| :---: | :---: |
| ![Regular Liquid Glass appearance](docs/images/appearance-glass.png) | ![Clear Liquid Glass appearance](docs/images/appearance-glass-clear.png) |

Choose a look in **Settings → Appearance**. Liquid Glass also offers Regular and Clear materials; its appearance changes with the background behind the window.

<details>
<summary>Explore the settings</summary>

| Player preferences | Menu bar preferences |
| :---: | :---: |
| ![MusicPlug appearance and player settings](docs/images/settings.png) | ![MusicPlug menu bar icon, spinning vinyl, track text, and paused behavior settings](docs/images/menu-bar-settings.png) |

Fine-tune hover and click actions, opening/dismissal delays, hide animations, the quick menu, paused behavior, and launch at login. Optional **Control–Option–M** or **Control–Option–A** shortcuts toggle the vinyl/music-note menu bar presentation.

The [user guide](docs/USER_GUIDE.md) walks through every setting.

</details>

## Install

You’ll need **macOS 26 or later** and Apple’s **Music** app.

Check [GitHub Releases](https://github.com/20ArmstrongD/MusicPlug/releases) for a published production ZIP. **If no ZIP is listed, a packaged download isn’t available yet**; you can build from source using the instructions below. Homebrew installation also depends on the release ZIP being published and its cask being available on the default branch.

### Download a ZIP

When a production release is available:

1. Download `MusicPlug-X.Y.Z-universal.zip` from [Releases](https://github.com/20ArmstrongD/MusicPlug/releases).
2. Open the ZIP and drag **MusicPlug.app** into **Applications**.
3. Open MusicPlug. Its controls live in the menu bar; it does not use a Dock icon.

**Before you install:** current builds are ad-hoc signed and **not Apple-notarized**. macOS may block first launch. Review [Apple’s guidance on downloaded apps](https://support.apple.com/en-us/102445) and install only software you trust. MusicPlug does not alter Gatekeeper or remove quarantine protections.

### If macOS blocks MusicPlug

For a trusted download, try opening the app once, then use **System Settings → Privacy & Security → Open Anyway** and confirm **Open**. Read the [step-by-step first-launch guide](docs/USER_GUIDE.md#if-macos-blocks-first-launch), including managed-Mac and damaged-app exceptions.

### Install with Homebrew

Once the production ZIP and cask are published:

```sh
brew tap 20ArmstrongD/musicplug https://github.com/20ArmstrongD/MusicPlug.git
brew install --cask 20ArmstrongD/musicplug/musicplug
```

This uses MusicPlug’s own third-party tap, rather than Homebrew’s official cask collection. It installs the same non-notarized app as the ZIP. See the [installation and release guide](docs/RELEASING.md) for details.

## Your first song

1. Open **Music** and choose a song.
2. Open **MusicPlug** and allow it to control Music when macOS asks.
3. Click the menu bar icon to show the player; click the **gear** to customize it.

You can also configure the player to open on hover. Enable **Settings → General → Launch at login** if you’d like MusicPlug to start with your Mac.

If you denied access, review **System Settings → Privacy & Security → Automation**, then use **Retry** in MusicPlug. More help is in the [troubleshooting guide](docs/USER_GUIDE.md#troubleshooting).

## Staying up to date

Use **Settings → General → Check for Updates…**, or the update action in the quick menu. Automatic checking is on by default: MusicPlug checks on launch and every 24 hours while running. You can turn it off in General settings.

When a newer production release is available, MusicPlug offers to open its release page. It does not silently download or install updates.

- **ZIP users:** quit MusicPlug and replace the app in Applications with the newer download.
- **Homebrew users:** quit MusicPlug, run the commands below, then reopen it:

  ```sh
  brew update
  brew upgrade --cask 20ArmstrongD/musicplug/musicplug
  ```

Your music continues playing in Apple Music while MusicPlug is closed. Drafts and prereleases are not offered as production updates. Older builds without update checking need a one-time manual upgrade.

## Questions

**Is this another music player?**

MusicPlug is a controller for Apple’s Music app. It doesn’t host music, replace your library, or provide a streaming service.

**Do I need an Apple Music subscription?**

MusicPlug itself does not require one. Music availability depends on what you play in the Music app, including your own library.

**Does it work with Spotify?**

Spotify support is not implemented. MusicPlug currently controls Apple’s Music app only.

**Can I see Up Next?**

Use **Open Apple Music** in the player to view the queue in Music. An embedded Up Next list is not currently available.

**Does it change my Mac’s volume?**

The volume control adjusts the Music app’s volume, not the system master volume.

## Privacy

No MusicPlug account or analytics SDK is required. Preferences stay on your Mac. With your Automation permission, MusicPlug reads the current track and artwork and sends playback commands to Music.

Update checks contact GitHub’s public Releases API with the installed app version, without an account token or music metadata. Disable automatic checks in General settings if you prefer manual checks. Apple’s Music app may separately use the network for streaming and other Music features.

## Build from source

<details>
<summary>Developer requirements and build commands</summary>

You’ll need full **Xcode** with Swift, `actool`, and Icon Composer support, plus **Python 3.9+**. Command Line Tools alone do not provide the complete icon build pipeline. No third-party package dependencies are required.

From a source checkout:

```sh
./build.sh
open MusicPlug.app
```

For a universal Apple Silicon/Intel build:

```sh
./build.sh --universal
```

The current build was checked on macOS 27.3 with Xcode 27.3. Both architectures compile, but Intel runtime testing remains outstanding. The app targets macOS 26 or later.

Xcode defaults to `/Applications/Xcode.app`. If yours is elsewhere:

```sh
DEVELOPER_DIR="/path/to/Xcode.app/Contents/Developer" ./build.sh
```

`VERSION` and `BUILD_NUMBER` define release metadata. The build compiles the layered app icon and Swift sources, then ad-hoc signs and verifies `MusicPlug.app`. Generated app bundles and local backups are excluded from Git.

[Development and verification](docs/DEVELOPMENT.md) · [Packaging and publishing](docs/RELEASING.md) · [GitHub workflow](docs/GITHUB.md)

</details>

## Feedback & license

Found a problem or have an idea? [Open an issue](https://github.com/20ArmstrongD/MusicPlug/issues). Include your macOS version, MusicPlug version, and what happened.

MusicPlug is available under the [MIT License](LICENSE). Third-party music, album artwork, and Apple/Spotify materials retain their respective rights. MusicPlug is an independent project and is not affiliated with or endorsed by Apple or Spotify.
