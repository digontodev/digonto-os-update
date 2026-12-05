# Digonto OS – updates

The public package repository of **Digonto OS**. Every Digonto PC gets its apps and updates from here:

```
sudo apt update && sudo apt upgrade
```
(or **Settings → Updates**).

## How it works
- `apps.list` names every Digonto app repository.
- Every hour (or with **Actions → Digonto apt repository → Run workflow**) the newest release of each
  app is collected – its Linux `amd64` `.deb` – and published, signed, in the release **`apt`** of this repo.
- To release a new app version: publish a GitHub release with the `.deb` in the app's own repo. Done.
- To add a new app: add one line to `apps.list`.

## Set up (once)
1. **Settings → Secrets and variables → Actions → New repository secret**
   - `APT_SIGNING_KEY` = the content of `DIGONTO_APT_SIGNING_KEY.asc` (the private signing key).
   - If some app repos are private: `DIGONTO_READ_TOKEN` = a token that can read them.
2. **Actions → Digonto apt repository → Run workflow** once.

Digonto OS uses:
```
deb [signed-by=/usr/share/keyrings/digonto-archive-keyring.gpg] https://github.com/digontodev/digonto-os-update/releases/download/apt ./
```
Key fingerprint: `9F55 ECA8 1E91 32E8 A98B  5D36 38EA AC86 4855 88C0`
