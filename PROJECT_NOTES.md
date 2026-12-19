# PROJECT NOTES – digonto-os-update

Updated 19 Dec 2026. Context and rules: [CONTEXT.md](CONTEXT.md).

## Status
- Hourly apt build works (last run: success). Newest `digonto-settings`: `settings-1.0.202612111951` (11 Dec).
- Serves amd64 + arm64. Store catalog + web page built with each run.
- 19 Dec: **Digonto Logo is gone** (it lives on inside Digonto Vector) – removed from `apps.list`; Vector 1.7.7 has
  `Conflicts/Replaces: digonto-logo`, so `apt full-upgrade` removes the old Logo on PCs. **Digonto Video added** to `apps.list`.
- All 16 apps released 18/19 Dec (speed fix); the apt repo picks them up with the next hourly run.

## Open / next
- Digonto Store on its own subdomain **store.digonto.dev** (GitHub Pages + DNS).
- Later: system/UI updates for Digonto Mobile through this repo (Settings → Updates on the phone).
- Community apps: none yet in `community.list`.

## Where work happens
Claude project "Digonto", chats **DigontoOS and PC** and **apps**.
