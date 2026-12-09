#!/usr/bin/env python3
"""Digonto Store as a web page (GitHub Pages): site/index.html from catalog.json, in the Digonto dusk look.
usage: build-site.py catalog.json site-dir"""
import html
import json
import os
import sys

SECTIONS = [("productivity", "Productivity &amp; Finance"), ("social", "Social"), ("entertainment", "Entertainment"),
            ("creativity", "Creativity"), ("information", "Information &amp; Reading"), ("utilities", "Utilities"),
            ("other", "Other")]


def card(a):
    e = html.escape
    icon = f'<img src="{e(a["icon"])}" alt="" loading="lazy">' if a.get("icon") else '<div class="ph"></div>'
    badge = '<span class="badge">Community</span>' if a.get("community") else ""
    shots = "".join(f'<img src="{e(s)}" alt="Screenshot of {e(a["name"])}" loading="lazy">'
                    for s in a.get("screenshots", []))
    shots = f'<div class="shots">{shots}</div>' if shots else ""
    arch = ", ".join(sorted(a.get("platforms", {}).get("linux", {}).get("arch", {}).keys()))
    return (f'<article class="app" id="{e(a["id"])}">{icon}<div class="txt"><h3>{e(a["name"])} {badge}</h3>'
            f'<p>{e(a.get("summary", ""))}</p><p class="meta">Version {e(a.get("version", ""))} · {e(arch)} · '
            f'Free · <a href="{e(a.get("repo", ""))}">Source code</a></p>{shots}</div></article>')


def main():
    cat = json.load(open(sys.argv[1], encoding="utf-8"))
    out = sys.argv[2]
    apps = cat.get("apps", [])
    parts = []
    for key, title in SECTIONS:
        group = [a for a in apps if a.get("section") == key]
        if group:
            parts.append(f'<section><h2>{title}</h2><div class="grid">{"".join(card(a) for a in group)}</div></section>')
    page = f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Digonto Store</title>
<style>
body{{margin:0;font-family:Inter,system-ui,sans-serif;color:#F3ECF8;
background:linear-gradient(180deg,#1D1548 0%,#2B1B42 45%,#231636 100%);min-height:100vh}}
header{{padding:56px 24px 40px;text-align:center;background:linear-gradient(180deg,#1D1548,#4A1F6E 70%,#8A2150)}}
header h1{{margin:0;font-size:40px}} header p{{opacity:.85}}
main{{max-width:1080px;margin:0 auto;padding:24px}}
h2{{font-size:20px;margin:32px 0 14px}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(320px,1fr));gap:14px}}
.app{{display:flex;gap:14px;padding:16px;border-radius:18px;background:rgba(255,255,255,.06);
border:1px solid rgba(255,255,255,.10)}}
.app>img,.ph{{width:64px;height:64px;border-radius:14px;flex:none}}
.ph{{background:linear-gradient(135deg,#E3A27F,#9E5A6E)}}
.txt h3{{margin:2px 0 4px;font-size:16px}} .txt p{{margin:0 0 6px;font-size:13px;opacity:.8}}
.meta a{{color:#E3A27F}} .badge{{font-size:11px;padding:2px 8px;border-radius:99px;background:rgba(199,124,110,.35)}}
.shots{{display:flex;gap:8px;overflow-x:auto;margin-top:8px}} .shots img{{height:120px;border-radius:10px}}
footer{{text-align:center;opacity:.6;font-size:12px;padding:40px}}
</style></head><body>
<header><h1>Digonto Store</h1><p>Free apps for Digonto OS - open the Digonto Store app on your PC to install them.</p></header>
<main>{"".join(parts)}</main>
<footer>Updated {html.escape(cat.get("generated", ""))} · Free apps only · Packages signed by Digonto</footer>
</body></html>"""
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "index.html"), "w", encoding="utf-8") as f:
        f.write(page)


if __name__ == "__main__":
    main()
