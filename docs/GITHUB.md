# Uploading MusicPlug to GitHub

[Back to README](../README.md)

This folder is intended to be a local source repository. No GitHub repository has been created and nothing has been uploaded by this preparation.

## Before publishing

1. Review `git status`, the staged files, and the screenshots. They show the current track and artwork.
2. Review your Git author name/email. Commit metadata becomes visible when you publish. Use your GitHub-provided no-reply address if you prefer.
3. Choose repository visibility. This project now includes the MIT license in `LICENSE`; keep its notice when distributing the code.
4. Keep local backups, `.app` bundles, credentials, and old icon exports excluded. The existing `.gitignore` covers them.

## First upload

Create an **empty** repository named `MusicPlug` under your GitHub account, with your chosen visibility. Leave GitHub's README, .gitignore, and license generation unchecked because this local repository already contains its documentation.

From this folder, inspect the existing commit/history first:

```sh
git status
git diff --cached --stat
```

The repository was initialized on `main` and its source/documentation were staged. The initial commit attempt was blocked because this restricted session could not access the configured GPG signing service. Signing was not disabled and no Git identity settings were changed. Run the following in your normal Terminal session after reviewing the staged files:

```sh
git commit -m "Prepare MusicPlug source and documentation"
```

Then replace `YOUR_USERNAME` below with your actual account:

```sh
git remote add origin https://github.com/YOUR_USERNAME/MusicPlug.git
git push -u origin main
```

If `origin` already exists, inspect it with `git remote -v` before changing it. Do not force-push over an existing repository's history.

The README images use relative paths and will render from the repository itself. No image host, GitHub Pages site, or paid service is required. The detailed feature page is `docs/USER_GUIDE.md`.

## Future updates

```sh
git diff
git add MusicPlug.swift build.sh MusicPlug.icon README.md docs .gitignore
git commit -m "Describe the change"
git push
```

Distributing compiled apps is a separate release task. Developer ID signing/notarization and a release archive are not part of the current ad-hoc local build.
