# Production releases: ZIP and Homebrew

[Back to README](../README.md)

MusicPlug can be distributed as a ZIP and through its own Homebrew tap without an Apple Developer certificate. These are **ad-hoc signed, non-notarized** builds. Homebrew verifies the archive checksum; it does not make the app Apple-notarized or guarantee that Gatekeeper will allow first launch. Review [Apple's guidance](https://support.apple.com/en-us/102445). Neither the app nor the cask removes quarantine or changes Gatekeeper settings.

For first-launch warnings, follow the [consumer instructions for a trusted download](USER_GUIDE.md#if-macos-blocks-first-launch).

## User experience

![Production update controls](images/updates.png)

- **ZIP:** download a production release's `MusicPlug-X.Y.Z-universal.zip`, extract it, quit MusicPlug, and drag `MusicPlug.app` into Applications. Replace the old app when updating. Playback continues in Apple's Music app.
- **Homebrew:** install from the tap described below. For updates, run `brew update` followed by `brew upgrade --cask 20ArmstrongD/musicplug/musicplug`. Quit MusicPlug before upgrading, then reopen it.
- **In the app:** Settings → General shows version/build, a Check for Updates button, and an automatic-check toggle. The quick menu also includes Check for Updates. Automatic checks run on launch and every 24 hours while running, and show an offer when a newer production ZIP is available. Manual checks report no-release, up-to-date, update-available, and error states. Checks contact GitHub without an account token and never transmit track metadata.
- **No self-installer:** View Release opens the official GitHub release page. The app never replaces its own executable or downloads/runs code. Homebrew owns upgrades for cask installations.
- **Existing builds:** the initial GitHub source commit has no updater. Existing users must install an updater-capable build once before receiving in-app offers. Source builds also retain the new version metadata.

## Prepare a release locally

Work on a feature/release branch and review it through a PR. Do not publish from an unreviewed working tree.

1. Set `VERSION` to a stable `MAJOR.MINOR.PATCH` (no `v`, beta, or build suffix). Set `BUILD_NUMBER` to a positive integer higher than every previously released build. The first prepared release is `1.0.0`, build `2`; the older local app used build `1`.
2. Quit MusicPlug before rebuilding its bundle. Build using full Xcode from a normal Terminal:

   ```sh
   ./build.sh --universal
   ```

   `--universal` builds both arm64 and x86_64 for macOS 26+. Without it, local builds target the host architecture. `--reuse-icon` is an explicit local-development option when the approved icon is unchanged and its already-compiled resources exist. Normal release builds must compile the icon with `actool`.

3. Run the focused checks:

   ```sh
   python3 -m unittest discover -s tests -p 'test_*.py'
   swiftc -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/MusicPlugCache" \
     ReleaseUpdates.swift tests/ReleaseUpdatesTests.swift -o /tmp/MusicPlug-release-tests
   /tmp/MusicPlug-release-tests
   codesign --verify --deep --strict --verbose=2 MusicPlug.app
   ```

4. Package the exact bundle:

   ```sh
   python3 scripts/release.py package
   ```

   This verifies bundle ID/version/build/minimum OS, both CPU architectures, and the ad-hoc code signature. It produces:

   ```text
   dist/MusicPlug-1.0.0-universal.zip
   dist/MusicPlug-1.0.0-universal.zip.sha256
   dist/MusicPlug-1.0.0-release.json
   Casks/musicplug.rb
   ```

   The cask's SHA-256 is calculated from that exact ZIP. ZIPs and the release manifest stay out of Git; the generated cask is committed with the source. Existing versioned output is not silently overwritten. If packaging needs correction before publication, use `--output /path/to/a/new/directory`, regenerate the cask, and review it again. Never replace an already published version's archive; release a new version.

5. Test the extracted ZIP and the app on Apple Silicon and Intel Macs as available. Exercise playback, Automation permissions, preferences, window placement, and the update UI. A universal binary build is not a substitute for runtime testing on both architectures.
6. Review and commit `VERSION`, `BUILD_NUMBER`, source, tests, docs, and `Casks/musicplug.rb`; merge the PR before tagging. Keep the exact generated ZIP/checksum until it is uploaded. Do not rebuild the archive after committing its checksum without regenerating/reviewing the cask.

## Publish only after review

The following commands **publish remotely**; run them only when you intend to make this release available. They are not run by the build or packaging scripts.

Review the tracked [1.0.0 release notes](../release-notes/1.0.0.md), including installation steps, supported macOS/architectures, and the non-notarized status. For later versions, add a matching versioned notes file. Fetch the merged main branch from a network-enabled Terminal before tagging; do not tag an outdated local main or an unmerged release-preparation branch. From the reviewed release commit:

```sh
git tag -s v1.0.0 -m "MusicPlug 1.0.0"
git push origin v1.0.0
gh release create v1.0.0 --repo 20ArmstrongD/MusicPlug --verify-tag --draft \
  --title "MusicPlug 1.0.0" --notes-file release-notes/1.0.0.md \
  dist/MusicPlug-1.0.0-universal.zip \
  dist/MusicPlug-1.0.0-universal.zip.sha256 \
  dist/MusicPlug-1.0.0-release.json
```

Keep existing GPG signing preferences intact. If tag signing fails, fix the signing access/key rather than silently disabling it. Inspect the draft's files, checksum, source commit, notes, and version. Once approved, publish it as a **stable** release in GitHub, or use:

```sh
gh release edit v1.0.0 --repo 20ArmstrongD/MusicPlug --draft=false --prerelease=false --latest
```

A tag or draft alone does not notify users. The in-app checker uses GitHub's latest published stable release endpoint and additionally verifies stable version syntax, expected repository URLs, and presence of the universal ZIP. Beta/prerelease builds never trigger production offers. On each new release, increment both version/build and regenerate the cask from the exact new ZIP.

## Homebrew tap

The MusicPlug repository doubles as a small tap through its `Casks/` directory; no separate repository is required. **These commands become usable only after the cask is on the repository's default branch and its referenced ZIP has been published.** The prepared cask must not be advertised as an already-live installation before that.

```sh
brew tap 20ArmstrongD/musicplug https://github.com/20ArmstrongD/MusicPlug.git
brew install --cask 20ArmstrongD/musicplug/musicplug
```

Updates:

```sh
brew update
brew upgrade --cask 20ArmstrongD/musicplug/musicplug
```

The explicit tap URL is intentional: the repository is named `MusicPlug`, not `homebrew-musicplug`. This is a third-party tap, not inclusion in Homebrew's official cask collection. Users should review the tap/cask and trust its publisher. The cask installs only the app and retains preferences on uninstall; it does not use install hooks, privileged scripts, or automatic privacy-setting resets.

## Remaining production checks

No Apple certificate or notarization is configured. Validate a real browser-downloaded (quarantined) archive on a separate Mac and test installation/upgrade from the published tap before claiming broad distribution support. The running app successfully contacted GitHub and displayed “No Production Releases Yet” during a manual check. Homebrew download/install and an actual `1.0.0 → 1.0.1` update offer still need real published assets. If a release must be withdrawn, remove it from latest production promotion and publish a corrected higher version; do not reuse the old version/checksum.

References: [Homebrew casks](https://docs.brew.sh/Cask-Cookbook), [custom taps](https://docs.brew.sh/Taps), [GitHub Releases API](https://docs.github.com/en/rest/releases/releases#get-the-latest-release).
