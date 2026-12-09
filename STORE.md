# Publishing a free app in the Digonto Store

The Digonto Store lists free apps for Digonto OS. Digonto's own apps are in `apps.list`; apps from other
developers are in `community.list` and are marked **Community** in the store.

## Rules
- Free of charge, open source (a licence file in the repo), no ads, no tracking.
- The app's GitHub repo has a `digonto-app.json` (name, comment, version, categories, keywords) and
  `assets/<repo-name>-256.png` (icon). Optional: up to 4 screenshots in `assets/screenshots/` (PNG/JPG, under 1 MB).
- Every release has a Linux `.deb` for amd64 (`<name>-linux.deb` or `<pkg>_<ver>_amd64.deb`) and, if possible,
  arm64 (`<name>-linux-arm64.deb`). The package name equals the repo name.

## How to submit
1. Open a pull request that adds one line `owner/repo` to `community.list`.
2. Digonto reviews the code and the package (what it installs, what it runs as root). Only then it is merged.
3. After the merge the next repository build (hourly) publishes it, signed with the Digonto key, and it shows up
   in the store on every Digonto PC. New releases of the app are picked up automatically - and can be removed
   again from `community.list` at any time.
