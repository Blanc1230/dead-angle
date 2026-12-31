#!/usr/bin/env python3
"""Turns docs/manual/MANUAL_zh-TW.md (plus CONTROLS.md as an appendix) into a designed page and a PDF of it.
    python3 source/make_manual.py            writes docs/manual/manual.html and docs/manual/DEAD ANGLE 玩家手冊.pdf
The text lives only in the Markdown files. The PDF is printed by Google Chrome, started with an empty profile of its own;
without Chrome only the page is written. Fonts and pictures come from the project."""
import html, os, re, shutil, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); DIR = os.path.join(ROOT, "docs/manual")
PDF = os.path.join(DIR, "DEAD ANGLE 玩家手冊.pdf"); CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def slug(text):
    """The anchor GitHub gives a heading, which the table of contents of the manual uses."""
    return re.sub(r"[^\w\- ]", "", text.strip().lower()).replace(" ", "-")


def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r"`([^`]+)`", r"<code>\1</code>", t)
    t = re.sub(r"!\[([^\]]*)\]\(([^)]+)\)", r'<img src="\2" alt="\1">', t)
    t = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", lambda m: m.group(1) if m.group(2).startswith("..") else f'<a href="{link(m.group(2))}">{"附錄" if m.group(2) == "CONTROLS.md" else m.group(1)}</a>', t)      # a link out of the folder would print a private path
    return re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", t)


def link(target):
    if target == "CONTROLS.md": return "#appendix"
    return target


def cells(line): return [c.strip() for c in line.strip().strip("|").split("|")]


def convert(text, prefix=""):
    out, lines, i = [], text.split("\n"), 0
    while i < len(lines):
        l = lines[i]
        if not l.strip(): i += 1; continue
        m = re.match(r"(#{1,4}) (.*)", l)
        if m:
            n = len(m.group(1)); out.append(f'<h{n} id="{prefix}{slug(m.group(2))}">{inline(m.group(2))}</h{n}>'); i += 1
        elif l.startswith("---"): i += 1                                       # sections are separated by the layout
        elif l.startswith("> "): out.append(f'<p class="quote">{inline(l[2:])}</p>'); i += 1
        elif l.startswith("!["):
            m = re.match(r"!\[([^\]]*)\]\(([^)]+)\)", l); out.append(f'<figure><img src="{m.group(2)}" alt=""><figcaption>{html.escape(m.group(1))}</figcaption></figure>'); i += 1
        elif l.startswith("|"):
            head = cells(l); i += 2; rows = []
            while i < len(lines) and lines[i].startswith("|"): rows.append(cells(lines[i])); i += 1
            width = len(head); empty = all(not h for h in head[:1]); body = "".join("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r + [""] * (width - len(r))) + "</tr>" for r in rows)
            out.append(f'<table class="c{width}{" cross" if empty else ""}"><thead><tr>' + "".join(f"<th>{inline(h)}</th>" for h in head) + f"</tr></thead><tbody>{body}</tbody></table>")
        elif re.match(r"(\d+\.|-) ", l):
            tag = "ol" if l[0].isdigit() else "ul"; items = []
            while i < len(lines) and re.match(r"(\d+\.|-) ", lines[i]): items.append(re.sub(r"^(\d+\.|-) ", "", lines[i])); i += 1
            out.append(f"<{tag}>" + "".join(f"<li>{inline(x)}</li>" for x in items) + f"</{tag}>")
        else:
            part = []
            while i < len(lines) and lines[i].strip() and not re.match(r"(#|\||- |\d+\. |!\[|> |---)", lines[i]): part.append(lines[i]); i += 1
            out.append(f"<p>{inline(' '.join(part))}</p>")
    return "\n".join(out)


CSS = """
@font-face { font-family: Plex; font-weight: 200; src: url(../../game/assets/fonts/IBMPlexSansTC-ExtraLight.ttf); }
@font-face { font-family: Plex; font-weight: 300; src: url(../../game/assets/fonts/IBMPlexSansTC-Light.ttf); }
@font-face { font-family: Plex; font-weight: 400; src: url(../../game/assets/fonts/IBMPlexSansTC-Regular.ttf); }
@font-face { font-family: Plex; font-weight: 500; src: url(../../game/assets/fonts/IBMPlexSansTC-Medium.ttf); }
@font-face { font-family: PlexMono; font-weight: 400; src: url(../../game/assets/fonts/IBMPlexMono-Regular.ttf); }
:root { --ink: #1c1d1a; --mute: #6f7069; --line: #cfcabd; --paper: #f5f2ea; --green: #4d5a40; --amber: #a86f1c; }
@page { size: A4; margin: 21mm 20mm 20mm 20mm; background: #f5f2ea;
  @bottom-left { content: "DEAD ANGLE 死角"; font: 300 7.5pt Plex; color: #6f7069; letter-spacing: .08em; }
  @bottom-right { content: counter(page); font: 300 7.5pt Plex; color: #6f7069; } }
@page cover { margin: 0; background: #0b0c0b; @bottom-left { content: none; } @bottom-right { content: none; } }
* { box-sizing: border-box; }
html { background: var(--paper); }
body { margin: 0; color: var(--ink); font: 300 10.6pt/1.78 Plex, "PingFang TC", sans-serif; text-align: start; line-break: strict; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
.cover { page: cover; break-after: page; position: relative; width: 210mm; height: 297mm; background: #0b0c0b; color: #e8e3d8; overflow: hidden; }
.cover img { position: absolute; left: 0; top: 0; width: 100%; height: 178mm; object-fit: cover; object-position: 42% 50%; }
.cover .veil { position: absolute; left: 0; top: 118mm; width: 100%; height: 61mm; background: linear-gradient(rgba(11,12,11,0), #0b0c0b); }
.cover .title { position: absolute; left: 20mm; top: 196mm; font: 200 41pt/1 Plex; letter-spacing: .14em; }
.cover .zh { position: absolute; left: 20mm; top: 217mm; font: 300 15pt/1 Plex; letter-spacing: .5em; color: #c9c4b8; }
.cover .rule { position: absolute; left: 20mm; right: 20mm; top: 236mm; height: .3mm; background: #3a3c36; }
.cover .line { position: absolute; left: 20mm; top: 243mm; font: 300 10.5pt/1.7 Plex; color: #e8e3d8; }
.cover .foot { position: absolute; left: 20mm; right: 20mm; bottom: 16mm; font: 300 8pt/1 Plex; color: #8c8d86; display: flex; justify-content: space-between; }
h1 { display: none; }
h2 { font: 300 21pt/1.3 Plex; margin: 0 0 6mm; padding: 0 0 3.4mm; border-bottom: .3mm solid var(--ink); break-before: page; break-after: avoid; }
h3 { font: 500 11.5pt/1.5 Plex; margin: 6mm 0 2mm; break-after: avoid; }
h2.near { break-before: auto; margin-top: 12mm; }
p { margin: 0 0 3mm; orphans: 3; widows: 3; }
p:has(> strong:only-child) { margin-top: 5mm; break-after: avoid; }
.quote { display: none; }
strong { font-weight: 500; }
a { color: inherit; text-decoration: underline; text-decoration-color: var(--line); text-underline-offset: .22em; }
ul, ol { margin: 0 0 4mm; padding-left: 5.2mm; }
li { margin: 0 0 1.3mm; padding-left: 1mm; break-inside: avoid; }
li::marker { color: var(--mute); font-weight: 300; }
code { font: 400 8.6pt PlexMono, monospace; background: #e9e4d7; padding: .3mm 1.2mm; }
figure { margin: 5mm 0 6mm; break-inside: avoid; }
figure img { display: block; width: 100%; }
figcaption { font: 300 8.4pt/1.5 Plex; color: var(--mute); margin-top: 1.6mm; }
table { width: 100%; border-collapse: collapse; margin: 3mm 0 6mm; font-size: 9.8pt; line-height: 1.6; }
thead { display: table-header-group; }
th { text-align: left; font-weight: 400; font-size: 8.4pt; color: var(--mute); border-bottom: .3mm solid var(--ink); padding: 0 3mm 1.4mm 0; vertical-align: bottom; }
td { border-bottom: .15mm solid var(--line); padding: 1.8mm 3mm 1.8mm 0; vertical-align: top; }
td:first-child { white-space: nowrap; padding-right: 6mm; }
.cross td:first-child { color: var(--mute); }
tr { break-inside: avoid; }
.contents { break-after: page; }
.contents ol { list-style: none; padding: 0; margin: 8mm 0 0; columns: 1; }
.contents li { display: flex; border-bottom: .15mm solid var(--line); padding: 2.1mm 0; margin: 0; font-size: 10.5pt; }
.contents li span { width: 12mm; color: var(--mute); font: 300 10.5pt/1.78 Plex; }
.contents a { text-decoration: none; }
#appendix ~ h2 { font-size: 14pt; break-before: auto; border-bottom: 0; margin: 8mm 0 0; padding: 0; }
.appendix table { font-size: 8.8pt; } .appendix td { padding: 1.05mm 3mm 1.15mm 0; } .appendix td:first-child { width: 44mm; }
@media screen { body { max-width: 860px; margin: 0 auto; padding: 0 32px 80px; font-size: 16px; } .cover { width: auto; height: 78vh; margin: 0 -32px 48px; } .cover img { height: 62%; } .cover .veil { display: none; }
  .cover .title { top: 66%; left: 32px; } .cover .zh { top: 78%; left: 32px; } .cover .rule { top: 85%; left: 32px; right: 32px; } .cover .line { top: 87%; left: 32px; } .cover .foot { display: none; }
  h2 { margin-top: 64px; } table { font-size: 15px; } th, figcaption { font-size: 13px; } }
"""

SHORT = {"16"}                                                                  # follows its neighbour on the same page


def main():
    text = open(os.path.join(DIR, "MANUAL_zh-TW.md"), encoding="utf-8").read(); extra = open(os.path.join(DIR, "CONTROLS.md"), encoding="utf-8").read()
    version = re.search(r"版本 ([\d.]+)", text).group(1); lead = re.search(r"\n\n(DEAD ANGLE 是.*?)\n", text).group(1); start = text.index("## 1. ")
    chapters = re.findall(r"^## (\d+)\. (.*)$", text, re.M); body = convert(text[start:])
    body = re.sub(r'<h2 id="([^"]*)">(\d+)\. ', lambda m: f'<h2 id="{m.group(1)}"{" class=near" if m.group(2) in SHORT else ""}>{m.group(2)}　', body)
    toc = "".join(f'<li><span>{n}</span><a href="#{slug(n + ". " + t)}">{html.escape(t)}</a></li>' for n, t in chapters) + '<li><span>附</span><a href="#appendix">操作對照表 Control reference</a></li>'
    controls = convert(extra[extra.index("\n") + 1:], "c-")
    page = f"""<!DOCTYPE html>
<html lang="zh-Hant-TW"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>DEAD ANGLE 死角　玩家手冊</title><style>{CSS}</style></head><body>
<section class="cover"><img src="img/residence.jpg" alt=""><div class="veil"></div><div class="title">DEAD ANGLE</div><div class="zh">死角　玩家手冊</div><div class="rule"></div>
<div class="line">你永遠無法看見房間的全貌。<br>You never see the entire room.</div><div class="foot"><span>版本 {version}</span><span>適用 Apple 晶片的 Mac</span></div></section>
<section class="contents"><p>{inline(lead)}</p><ol>{toc}</ol></section>
<main>{body}</main>
<section class="appendix"><h2 id="appendix">附錄　操作對照表 Control reference</h2>{controls}</section>
</body></html>"""
    out = os.path.join(DIR, "manual.html"); open(out, "w", encoding="utf-8").write(page); print("written", os.path.relpath(out, ROOT), len(chapters), "chapters")
    missing = [s for s in re.findall(r'src="([^"]+)"', page) if not os.path.exists(os.path.join(DIR, s))]
    ids = set(re.findall(r'id="([^"]+)"', page)); broken = [a for a in re.findall(r'href="#([^"]+)"', page) if a not in ids]
    if missing or broken: print("MISSING pictures", missing, "BROKEN links", broken); return 1
    if not os.path.exists(CHROME): print("Google Chrome is not installed, no PDF"); return 0
    profile = tempfile.mkdtemp(prefix="manual_chrome_")
    try:
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-first-run", "--no-default-browser-check", "--disable-extensions", "--disable-sync", "--disable-background-networking", "--allow-file-access-from-files",
                        f"--user-data-dir={profile}", "--no-pdf-header-footer", f"--print-to-pdf={PDF}", "file://" + out], check=True, timeout=100, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    finally: shutil.rmtree(profile, ignore_errors=True)
    print("written", os.path.relpath(PDF, ROOT), f"{os.path.getsize(PDF) / 1e6:.1f} MB"); return 0


sys.exit(main())
