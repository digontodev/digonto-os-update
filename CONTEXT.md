# CONTEXT – digonto-os-update

> Read this first. Status and open work: [PROJECT_NOTES.md](PROJECT_NOTES.md).

## What it is
The **public apt repository and Digonto Store** of DigontoOS. Every Digonto PC gets its apps and system
updates from here with `sudo apt update && sudo apt upgrade` (or Settings → Updates).
The source of the OS itself is in the private repo `digontodev/digonto-os`.

## Structure
- `apps.list` – one `owner/repo` per line: the 16 Digonto apps + this repo (for `digonto-settings`).
- `community.list` – free apps of other developers, added by pull request after review (see `STORE.md`).
- `debian-apps.list` – popular Debian apps shown on the store's "From Debian" page (icons from AppStream).
- `scripts/build-repo.sh` – takes the newest release of every listed repo, its Linux .debs (amd64 + arm64),
  builds a flat, signed apt repo and publishes it as the assets of the release **`apt`**.
- `scripts/build-catalog.py` – `catalog.json` (+ signature, icons) for the store, from the Packages index and each
  app's `digonto-app.json`, `assets/<repo>-256.png`, `assets/screenshots/`.
- `scripts/build-site.py` – the store web page for GitHub Pages.
- `digonto-archive-key.asc` – public signing key (fingerprint `9F55 ECA8 1E91 32E8 A98B 5D36 38EA AC86 4855 88C0`).
- `.github/workflows/apt-repo.yml` – runs every hour (minute 17) and on "Run workflow".
  Secrets: `APT_SIGNING_KEY` (private key), optional `DIGONTO_READ_TOKEN`.

## The rule that links everything
An app release = a GitHub release in the app's repo with `<name>-linux.deb` (amd64) and `<name>-linux-arm64.deb`.
Package name = repo name, version must go up, pre-releases and drafts are ignored, the .deb must install on
plain Debian 13. `digonto-settings_1.0.<date>_all.deb` releases arrive here from digonto-os's workflow.

PC source line:
```
deb [signed-by=/usr/share/keyrings/digonto-archive-keyring.gpg] https://github.com/digontodev/digonto-os-update/releases/download/apt ./
```

## Rules
- Do not change the apt `Label`/`Origin` or the key without a plan: installed PCs would stop updating.
- Only free, open-source apps in the store; community apps are reviewed before merge.
- The store shows the name **DigontoOS**; one catalog for the PC store now and Digonto Mobile later.
