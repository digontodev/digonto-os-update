#!/bin/bash
# Builds the Digonto apt repository (flat format) from the newest release of every app in apps.list
# and publishes it as the assets of the release "apt" in this repo:
#   deb [signed-by=/usr/share/keyrings/digonto-archive-keyring.gpg] https://github.com/<repo>/releases/download/apt ./
# Needs: GH_TOKEN, GITHUB_REPOSITORY, the signing key imported into gpg (APT_KEY_ID).
set -euo pipefail
REPO="$GITHUB_REPOSITORY"
OUT=$(mktemp -d)
cd "$OUT"
# apps.list = Digonto's own apps; community.list = free apps of other developers, added after review (pull request)
{ grep -vE '^\s*(#|$)' "$GITHUB_WORKSPACE/apps.list" | sed 's/$/ digonto/' || true
  if [ -f "$GITHUB_WORKSPACE/community.list" ]; then
    grep -vE '^\s*(#|$)' "$GITHUB_WORKSPACE/community.list" | sed 's/$/ community/' || true
  fi
} | while read -r app kind; do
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
    [ "$kind" = digonto ] && echo "$p" >> "$OUT/our-packages"
  done
  [ $found -eq 1 ] || echo "-- $app $tag: no .deb"
  # Digonto Store: the app's own description + icon from that release (digonto-app.json, assets/<slug>-256.png)
  mkdir -p "$OUT/meta"
  short=${app#*/}
  if gh api "repos/$app/contents/digonto-app.json?ref=$tag" --jq .content 2>/dev/null | base64 -d > "$OUT/meta/$short.json" 2>/dev/null \
     && [ -s "$OUT/meta/$short.json" ]; then
    echo "$app" > "$OUT/meta/$short.repo"
    echo "$kind" > "$OUT/meta/$short.kind"
    gh api "repos/$app/contents/assets/$short-256.png?ref=$tag" --jq .content 2>/dev/null | base64 -d > "icon-$short.png" 2>/dev/null || true
    [ -s "icon-$short.png" ] || rm -f "icon-$short.png"
    # up to 4 screenshots from assets/screenshots/ (png/jpg, shown on the app's store page)
    n=0
    for shot in $(gh api "repos/$app/contents/assets/screenshots?ref=$tag" --jq '.[] | select(.type=="file") | .name' 2>/dev/null \
                  | grep -iE '\.(png|jpe?g)$' | sort | head -n 4); do
      n=$((n + 1)); ext=${shot##*.}
      gh api "repos/$app/contents/assets/screenshots/$shot?ref=$tag" --jq .content 2>/dev/null | base64 -d \
        > "shot-$short-$n.$ext" 2>/dev/null || true
      [ -s "shot-$short-$n.$ext" ] || rm -f "shot-$short-$n.$ext"
    done
  else
    rm -f "$OUT/meta/$short.json"
  fi
done
rm -rf dl
ls *.deb >/dev/null 2>&1 || { echo "nothing to publish"; exit 1; }

# digonto-apps: one small package that RECOMMENDS every Digonto app. DigontoOS has it installed, so when a line is
# added to apps.list, the next normal update ("apt full-upgrade") installs the new app on every Digonto PC.
# Recommends, not Depends: an app the user uninstalled stays uninstalled; only apps new on the list come in.
# Its version = time of the last change to apps.list, so it only changes when the list changes.
stamp=$(git -C "$GITHUB_WORKSPACE" log -1 --format=%cd --date=format:%Y%m%d%H%M -- apps.list 2>/dev/null || true)
[ -n "$stamp" ] || stamp=$(date -u +%Y%m%d%H%M)
recs=$(sort -u "$OUT/our-packages" | grep -vxE 'digonto-settings|digonto-apps' | paste -sd, | sed 's/,/, /g')
mkdir -p meta-apps/DEBIAN
cat > meta-apps/DEBIAN/control <<CTRL
Package: digonto-apps
Version: 1.0.$stamp
Architecture: all
Maintainer: Digonto <hello@digonto.dev>
Section: metapackages
Priority: optional
Recommends: $recs
Description: All Digonto apps
 Installs the Digonto apps on DigontoOS and brings in new Digonto apps with
 the normal updates. Uninstalled apps are not installed again.
CTRL
dpkg-deb --root-owner-group -b meta-apps "digonto-apps_1.0.${stamp}_all.deb" >/dev/null
rm -rf meta-apps
echo "++ digonto-apps 1.0.$stamp recommends: $recs"
dpkg-scanpackages --multiversion . /dev/null > Packages
# Digonto Store catalog (one list for every Digonto store: PC now, Digonto Mobile later - "android" per app)
# the real icons of the popular Debian apps (Debian's AppStream icons) - for apps that aren't installed yet
if curl -fsSL -o deb-icons.tar.gz https://deb.debian.org/debian/dists/trixie/main/dep11/icons-128x128.tar.gz; then
  mkdir -p deb-icons && tar -xzf deb-icons.tar.gz -C deb-icons 2>/dev/null || true
  { grep -v "^#" "$GITHUB_WORKSPACE/debian-apps.list" || true; } | while read -r pkg; do
    [ -n "$pkg" ] || continue
    f=$(find deb-icons -name "${pkg}_*.png" | head -1)
    if [ -n "$f" ]; then cp "$f" "deb-$pkg.png"; fi
  done
  rm -rf deb-icons deb-icons.tar.gz
fi
python3 "$GITHUB_WORKSPACE/scripts/build-catalog.py" Packages meta > catalog.json
rm -rf meta
# the store as a web page (GitHub Pages; deployed by the workflow when Pages is switched on)
mkdir -p "$GITHUB_WORKSPACE/site"
python3 "$GITHUB_WORKSPACE/scripts/build-site.py" catalog.json "$GITHUB_WORKSPACE/site"
cp icon-*.png shot-* deb-*.png "$GITHUB_WORKSPACE/site/" 2>/dev/null || true
gzip -9k Packages
xz -9k Packages
cat > /tmp/release.conf <<CONF
APT::FTPArchive::Release::Origin "Digonto";
APT::FTPArchive::Release::Label "DigontoOS";
APT::FTPArchive::Release::Suite "stable";
APT::FTPArchive::Release::Codename "digonto";
APT::FTPArchive::Release::Architectures "amd64 arm64 all";
APT::FTPArchive::Release::Description "DigontoOS apps and updates";
CONF
apt-ftparchive -c /tmp/release.conf release . > Release
gpg --batch --yes --default-key "$APT_KEY_ID" --clearsign -o InRelease Release
gpg --batch --yes --default-key "$APT_KEY_ID" -abs -o Release.gpg Release
cp "$GITHUB_WORKSPACE/digonto-archive-key.asc" .

# publish: the "apt" release holds exactly these files (old versions removed)
gh release view apt -R "$REPO" >/dev/null 2>&1 || \
  gh release create apt -R "$REPO" --title "Digonto apt repository" --latest=false \
     --notes "Package repository for DigontoOS - updated automatically. Do not delete."
gpg --batch --yes --default-key "$APT_KEY_ID" -abs -o catalog.json.sig catalog.json
gh release upload apt -R "$REPO" --clobber ./*.deb Packages Packages.gz Packages.xz Release InRelease Release.gpg \
   digonto-archive-key.asc catalog.json catalog.json.sig $(ls icon-*.png shot-* deb-*.png 2>/dev/null)
keep=$(ls)
gh release view apt -R "$REPO" --json assets --jq '.assets[].name' | while read -r a; do
  echo "$keep" | grep -qxF "$a" || { echo "removing old $a"; gh release delete-asset apt "$a" -R "$REPO" -y; }
done
echo "published $(ls *.deb | wc -l) packages"
