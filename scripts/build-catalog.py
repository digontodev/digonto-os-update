#!/usr/bin/env python3
"""Digonto Store catalog: catalog.json from the apt Packages index + each app's digonto-app.json.

One catalog for every Digonto store: the PC store installs the "linux" package through the signed apt
repository; Digonto Mobile will read the "android" entry (APK) of the same app later. Free apps only.
usage: build-catalog.py Packages meta-dir > catalog.json
"""
import json
import os
import sys
import time

CATS = {  # freedesktop categories -> store sections (same as the launcher)
    "productivity": {"Office", "Finance", "ProjectManagement", "Calendar", "Spreadsheet", "WordProcessor", "Presentation"},
    "social": {"Chat", "InstantMessaging", "Email", "VideoConference", "Telephony"},
    "entertainment": {"Game", "AudioVideo", "Audio", "Video", "Player", "Music"},
    "creativity": {"Graphics", "2DGraphics", "VectorGraphics", "RasterGraphics", "Photography", "Publishing",
                   "AudioVideoEditing"},
    "information": {"WebBrowser", "Education", "Science", "Viewer", "Documentation", "TextEditor"},
    "utilities": {"System", "Settings", "Utility", "TerminalEmulator", "FileManager", "Security", "Development"},
}
ORDER = ["productivity", "social", "entertainment", "creativity", "information", "utilities"]


def packages(path):
    out, cur = {}, {}
    for line in open(path, encoding="utf-8", errors="replace").read().splitlines() + [""]:
        if not line.strip():
            if cur.get("Package"):
                arch = cur.get("Architecture", "all")
                out.setdefault(cur["Package"], {})[arch] = {"version": cur.get("Version", ""),
                                                            "size": int(cur.get("Size", "0") or 0),
                                                            "file": cur.get("Filename", "").lstrip("./")}
            cur = {}
        elif ":" in line and not line.startswith(" "):
            k, v = line.split(":", 1)
            cur[k] = v.strip()
    return out


def section(cats):
    for key in ORDER:
        if cats & CATS[key]:
            return key
    return "other"


def main():
    pk = packages(sys.argv[1])
    meta = sys.argv[2]
    apps = []
    for f in sorted(os.listdir(meta)):
        if not f.endswith(".json"):
            continue
        short = f[:-5]
        try:
            m = json.load(open(os.path.join(meta, f), encoding="utf-8"))
        except ValueError:
            continue
        slug = m.get("slug", short)
        if slug not in pk:
            continue
        repo = open(os.path.join(meta, short + ".repo")).read().strip()
        kind_file = os.path.join(meta, short + ".kind")
        kind = open(kind_file).read().strip() if os.path.exists(kind_file) else "digonto"
        shots = sorted(f for f in os.listdir(".") if f.startswith(f"shot-{short}-"))
        cats = set(filter(None, m.get("categories", "").split(";")))
        arch = pk[slug]
        version = next(iter(arch.values()))["version"]
        apps.append({
            "id": slug,
            "name": m.get("name", slug),
            "summary": m.get("comment", ""),
            "version": version,
            "section": section(cats),
            "categories": sorted(cats),
            "keywords": [k for k in m.get("keywords", "").split(";") if k],
            "publisher": "Digonto" if kind == "digonto" else repo.split("/")[0],
            "community": kind == "community",
            "screenshots": shots,
            "price": "free",
            "repo": f"https://github.com/{repo}",
            "icon": f"icon-{short}.png" if os.path.exists(f"icon-{short}.png") else "",
            "platforms": {
                "linux": {"package": slug, "arch": {a: {"size": v["size"]} for a, v in arch.items()}},
                "android": None,
            },
        })
    deb = {f[4:-4]: f for f in sorted(os.listdir(".")) if f.startswith("deb-") and f.endswith(".png")}
    json.dump({"format": 1, "generated": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "apps": apps,
               "debian_icons": deb},
              sys.stdout, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
