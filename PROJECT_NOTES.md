# PROJECT NOTES – digonto-os-update

Updated 17 Dec 2026. Context and rules: [CONTEXT.md](CONTEXT.md).

## Status
- Hourly apt build works (last run: success). Newest `digonto-settings`: `settings-1.0.202612111951` (11 Dec).
- Serves amd64 + arm64. Store catalog + web page built with each run.
- 5 apps have a newer version than their published release (their 11 Dec release run failed):
  Audio 1.7.5, Browser 0.4.7, Logo 1.7.7, Player 1.2.7, Write 1.8.7. The apt repo still serves the older ones
  until those releases are re-run in the app repos.

## Open / next
- Digonto Store on its own subdomain **store.digonto.dev** (GitHub Pages + DNS).
- Later: system/UI updates for Digonto Mobile through this repo (Settings → Updates on the phone).
- Community apps: none yet in `community.list`.

## Where work happens
Claude project "Digonto", chats **DigontoOS and PC** and **apps**.
