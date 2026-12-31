#!/usr/bin/env python3
"""Checks every game/locale/*.csv: columns, missing texts, duplicates, equal {placeholders} and format
codes, half-width punctuation inside Chinese, glyph coverage of the interface font, and keys that code
or data use but no fragment defines. Usage: python3 -I source/ui/check_text.py [-v]"""
import csv, glob, os, re, struct, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); GAME = os.path.join(ROOT, "game")
FONTS = ["assets/fonts/IBMPlexSansTC-Regular.ttf"]          # the Latin and the mono files fall back to it
def cmap(path):
    d = open(path, "rb").read(); n = struct.unpack(">H", d[4:6])[0]; out = set()
    for i in range(n):
        t, _, o, _l = struct.unpack(">4sIII", d[12 + 16 * i:28 + 16 * i])
        if t != b"cmap": continue
        for j in range(struct.unpack(">H", d[o + 2:o + 4])[0]):
            so = o + struct.unpack(">HHI", d[o + 4 + 8 * j:o + 12 + 8 * j])[2]; fmt = struct.unpack(">H", d[so:so + 2])[0]
            if fmt == 12:
                for g in range(struct.unpack(">I", d[so + 12:so + 16])[0]):
                    a, b, _ = struct.unpack(">III", d[so + 16 + 12 * g:so + 28 + 12 * g]); out.update(range(a, b + 1))
            elif fmt == 4:
                c = struct.unpack(">H", d[so + 6:so + 8])[0] // 2; ends = struct.unpack(f">{c}H", d[so + 14:so + 14 + 2 * c]); starts = struct.unpack(f">{c}H", d[so + 16 + 2 * c:so + 16 + 4 * c])
                for a, b in zip(starts, ends): out.update(range(a, b + 1))
    return out
glyphs = set().union(*(cmap(os.path.join(GAME, f)) for f in FONTS)); keys, bad = {}, []
CJK = r"[\u3400-\u9fff\u3000-\u303f\uff00-\uffef]"
for path in sorted(glob.glob(os.path.join(GAME, "locale/*.csv"))):
    name = os.path.basename(path); rows = list(csv.reader(open(path, encoding="utf-8")))
    if rows[0][:3] != ["keys", "en", "zh_TW"]: bad.append(f"{name}: header {rows[0]}"); continue
    for r in rows[1:]:
        if not r or not r[0] or r[0].startswith("#"): continue
        k = r[0]; r += [""] * (3 - len(r)); en, zh = r[1], r[2]
        if k in keys: bad.append(f"{name}: {k} already in {keys[k][0]}")
        keys[k] = (name, en, zh)
        if not en or not zh: bad.append(f"{name}: {k} lacks a text")
        for rx in (r"\{[a-z_]+\}", r"%[-0-9.]*[dsf]"):
            if sorted(set(re.findall(rx, en))) != sorted(set(re.findall(rx, zh))): bad.append(f"{name}: {k} placeholders differ")
        if re.search(CJK + r"[,;:?!]|" + CJK + r"\.(?!\.)|[,;?!]" + CJK, zh): bad.append(f"{name}: {k} half-width punctuation: {zh}")
        miss = {c for c in en + zh if ord(c) not in glyphs and c not in "\n\t"}
        if miss: bad.append(f"{name}: {k} glyphs missing {' '.join(f'{c} U+{ord(c):04X}' for c in sorted(miss))}")
used = {}
RX = re.compile(r'"((?:TITLE|MENU|UI|MAP|MAPDESC|MAPARCH|MAPCOND|MODE|MODEDESC|DIFF|DIFFDESC|DIFFG|DP|DPD|WCLASS|WDESC|UTIL|UTILDESC|STAT|STATS|LOAD|NOTE|BRIEF|OBJ|PAUSE|RESULT|HUD|KEY|ACT|BIND|TAB|TABD|SEC|SET|SETD|OPT|BENCH|CREDITS|ROOM|PROMPT|SCORE|FIRE|PREVIEW|SUB|SAY|TRAIN|TRAINING|QUIT|ABORT|RESTART|MISSION|PLAN)_[A-Z0-9_]*[A-Z0-9])"')
for base, dirs, files in os.walk(GAME):
    dirs[:] = [d for d in dirs if not d.startswith(".") and d != "qa"]
    for f in files:
        if f.endswith((".gd", ".tres", ".tscn")):
            for k in RX.findall(open(os.path.join(base, f), encoding="utf-8", errors="replace").read()): used.setdefault(k, os.path.relpath(os.path.join(base, f), GAME))
src = open(os.path.join(GAME, "autoload/settings.gd"), encoding="utf-8").read()
defs = src[src.index("const DEFS"):src.index("const PRESETS")]
for k in re.findall(r'&"([a-z]+/[a-z_]+)"', defs):
    for p in ("SET_", "SETD_"): used.setdefault(p + k.replace("/", "_").upper(), "Settings.DEFS")
for k in re.findall(r'&"([a-z_]+)"', src[src.index("const ACTIONS"):src.index("var _values")]): used.setdefault("ACT_" + k.upper(), "Settings.ACTIONS")
for m in re.finditer(r'&"([a-z]+/[a-z_]+)": \{t = "enum".*?o = \[(.*?)\]', defs):
    if m.group(1).split("/")[1] in ("resolution", "language", "fps_limit"): continue
    for o in re.findall(r'"([^"]+)"', m.group(2)): used.setdefault("OPT_" + o.upper(), m.group(1))
for p in re.findall(r"@export(?:_range\([^)]*\))? var (\w+)", open(os.path.join(GAME, "core/difficulty_data.gd")).read()):
    if p not in ("id", "name_key", "desc_key", "score_factor"): used.setdefault("DP_" + p.upper(), "DifficultyData"); used.setdefault("DPD_" + p.upper(), "DifficultyData")
for k in sorted(used):
    if k not in keys and not any(o.startswith(k + "_") or o.startswith(k) and k.endswith("_") for o in keys): bad.append(f"{used[k]}: {k} is used but not defined")
chars = {c for _, e, z in keys.values() for c in e + z}
print(f"TEXT keys={len(keys)} used_by_name={len(used)} distinct_characters={len(chars)} problems={len(bad)}")
for b in bad: print("  ", b)
sys.exit(1 if bad else 0)
