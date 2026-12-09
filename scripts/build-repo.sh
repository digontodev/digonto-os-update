#!/bin/bash
# Builds the Digonto apt repository (flat format) from the newest release of every app in apps.list
# and publishes it as the assets of the release "apt" in this repo:
#   deb [signed-by=/usr/share/keyrings/digonto-archive-keyring.gpg] https://github.com/<repo>/releases/download/apt ./
# Needs: GH_TOKEN, GITHUB_REPOSITORY, the signing key imported into gpg (APT_KEY_ID).
set -euo pipefail
REPO="$GITHUB_REPOSITORY"
OUT=$(mktemp -d)
cd "$OUT"
grep -vE '^\s*(#|$)' "$GITHUB_WORKSPACE/apps.list" | while read -r app; do
  # newest release that is not a draft, and not this repo's "apt" release
  tag=$(gh release list -R "$app" --exclude-drafts --limit 20 --json tagName,isPrerelease \
        --jq '[.[] | select(.tagName != "apt" and (.isPrerelease | not))][0].tagName' 2>/dev/null || true)
  if [ -z "$tag" ] || [ "$tag" = "null" ]; then echo "-- $app: no release"; continue; fi
  mkdir -p dl && rm -f dl/*
  gh release download "$tag" -R "$app" -D dl -p '*.deb' 2>/dev/null || true
  found=0
  for f in dl/*.deb; do
    [ -e "$f" ] || continue
    arch=$(dpkg-deb -f "$f" Architecture 2>/dev/null || echo "")
    case "$arch" in amd64|arm64|all) ;; *) continue ;; esac
    p=$(dpkg-deb -f "$f" Package); v=$(dpkg-deb -f "$f" Version | sed 's/^[0-9]*://')
    name="${p}_${v}_${arch}.deb"
    [ -e "$name" ] && continue                 # same package twice in one release (…-linux.deb + …_amd64.deb, …-linux-arm64.deb)
    mv "$f" "$name"; found=1
    echo "++ $app $tag -> $name"
  done
  [ $found -eq 1 ] || echo "-- $app $tag: no .deb"
  # Digonto Store: the app's own description + icon from that release (digonto-app.json, assets/<slug>-256.png)
  mkdir -p "$OUT/meta"
  short=${app#*/}
  if gh api "repos/$app/contents/digonto-app.json?ref=$tag" --jq .content 2>/dev/null | base64 -d > "$OUT/meta/$short.json" 2>/dev/null \
     && [ -s "$OUT/meta/$short.json" ]; then
    echo "$app" > "$OUT/meta/$short.repo"
    gh api "repos/$app/contents/assets/$short-256.png?ref=$tag" --jq .content 2>/dev/null | base64 -d > "icon-$short.png" 2>/dev/null || true
    [ -s "icon-$short.png" ] || rm -f "icon-$short.png"
  else
    rm -f "$OUT/meta/$short.json"
  fi
done
rm -rf dl
ls *.deb >/dev/null 2>&1 || { echo "nothing to publish"; exit 1; }
dpkg-scanpackages --multiversion . /dev/null > Packages
# Digonto Store catalog (one list for every Digonto store: PC now, Digonto Mobile later - "android" per app)
python3 "$GITHUB_WORKSPACE/scripts/build-catalog.py" Packages meta > catalog.json
rm -rf meta
gzip -9k Packages
xz -9k Packages
cat > /tmp/release.conf <<CONF
APT::FTPArchive::Release::Origin "Digonto";
APT::FTPArchive::Release::Label "Digonto OS";
APT::FTPArchive::Release::Suite "stable";
APT::FTPArchive::Release::Codename "digonto";
APT::FTPArchive::Release::Architectures "amd64 arm64 all";
APT::FTPArchive::Release::Description "Digonto OS apps and updates";
CONF
apt-ftparchive -c /tmp/release.conf release . > Release
gpg --batch --yes --default-key "$APT_KEY_ID" --clearsign -o InRelease Release
gpg --batch --yes --default-key "$APT_KEY_ID" -abs -o Release.gpg Release
cp "$GITHUB_WORKSPACE/digonto-archive-key.asc" .

# publish: the "apt" release holds exactly these files (old versions removed)
gh release view apt -R "$REPO" >/dev/null 2>&1 || \
  gh release create apt -R "$REPO" --title "Digonto apt repository" --latest=false \
     --notes "Package repository for Digonto OS - updated automatically. Do not delete."
gpg --batch --yes --default-key "$APT_KEY_ID" -abs -o catalog.json.sig catalog.json
gh release upload apt -R "$REPO" --clobber ./*.deb Packages Packages.gz Packages.xz Release InRelease Release.gpg \
   digonto-archive-key.asc catalog.json catalog.json.sig $(ls icon-*.png 2>/dev/null)
keep=$(ls)
gh release view apt -R "$REPO" --json assets --jq '.assets[].name' | while read -r a; do
  echo "$keep" | grep -qxF "$a" || { echo "removing old $a"; gh release delete-asset apt "$a" -R "$REPO" -y; }
done
echo "published $(ls *.deb | wc -l) packages"
