#!/usr/bin/env python3
"""Writes docs/ROOM_KEYS.md from every ROOM_ key in game/locale/*.csv. Usage: python3 source/ui/make_room_keys.py"""
import csv, glob, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); rows = {}
for p in sorted(glob.glob(os.path.join(ROOT, "game/locale/*.csv"))):
    for r in csv.reader(open(p, encoding="utf-8")):
        if len(r) >= 3 and r[0].startswith("ROOM_"): rows.setdefault(r[0].split("_")[1].lower(), []).append((r[0], r[1], r[2], os.path.basename(p)))
out = ["# Room keys", "", "Use these translation keys for `RoomVolume.name_key`. `room_id` should be the last part in lower case.", "A room that is not listed: add `ROOM_<MAP>_<NAME>` to your own `game/locale/<map>.csv`, then run `python3 source/ui/make_room_keys.py`.", ""]
for m in sorted(rows, key=lambda k: (k not in ("residence", "ward17", "level38"), ["residence", "ward17", "level38"].index(k) if k in ("residence", "ward17", "level38") else 0, k)):
    out += [f"## {m}", "| Key | English | 繁體中文 | File |", "|---|---|---|---|"] + [f"| `{k}` | {e} | {z} | {f} |" for k, e, z, f in rows[m]] + [""]
open(os.path.join(ROOT, "docs/ROOM_KEYS.md"), "w", encoding="utf-8").write("\n".join(out)); print("rooms:", {k: len(v) for k, v in rows.items()})
