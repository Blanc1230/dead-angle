#!/usr/bin/env python3
"""docs/MATERIAL_CATALOG.md, docs/assets/materials.json, docs/assets/props_downloaded.json and our section of docs/PROP_CATALOG.md from the tables."""
import json, os, re, sys
sys.dont_write_bytecode = True; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); R = os.path.dirname(os.path.dirname(H)); J = lambda p: json.load(open(os.path.join(R, p)))
from props_table import P
man = J("source/textures/manifest.json"); acg = {a["id"] for a in man["ambientcg"]}; models = {m["id"]: m for m in man["poly_haven_models"]}
PH = {"concrete": "Rob Tuytel", "walnut_veneer": "Jenelle van Heerden", "garage_floor": "Jenelle van Heerden", "linoleum_brown": "Rob Tuytel", "rough_linen": "colormass, Rico Cilliers"}; HD = {"belfast_sunset_puresky": "Dimitrios Savva, Greg Zaal, Jarod Guest", "kloppenheim_07_puresky": "Greg Zaal, Jarod Guest"}
if len(sys.argv) > 1: HD.update(json.loads(sys.argv[1]))
pack = open(os.path.join(H, "pack.py")).read() + open(os.path.join(H, "decals.py")).read(); assets = []
SRC = {}
for m in re.finditer(r'SETS\["(\w+)"\] = B\("(\w+)"', pack): SRC.setdefault(m[2], []).append(f"game/assets/textures/surf/{m[1]}_c.webp, _n.webp")
for s, o in (("Concrete044A", "surf/concrete_board"), ("Wood051", "surf/concrete_board"), ("Fingerprints002", "surf/mask_wear.webp, decals/hand_smear"), ("Fingerprints009", "surf/mask_glass.webp"), ("Leaking012B", "surf/mask_wear.webp"), ("SurfaceImperfections003", "surf/mask_wear.webp, surf/mask_glass.webp"), ("SurfaceImperfections014", "surf/mask_wear.webp, decals/dust_film"), ("Scratches003", "surf/mask_wear.webp, surf/steel_scratch"), ("Scratches005", "surf/mask_wear.webp, surf/steel_scratch"), ("Leaking012C", "decals/drips_wide"), ("Leaking007", "decals/damp_base"), ("Wallpaper002C", "decals/mould_a")): SRC.setdefault(s, []).append("game/assets/textures/" + o)
for s, o in sorted(SRC.items()):
	ph = s.startswith("ph_"); n = s[3:] if ph else s
	assets.append(dict(name=n, creator=PH[n] + " (Poly Haven)" if ph else "ambientCG (Lennart Demes)", source_url=f"https://polyhaven.com/a/{n}" if ph else f"https://ambientcg.com/a/{n}", license="CC0 1.0", attribution="", modifications="recoloured to a calibrated albedo, resized, channels repacked, partly combined with own noise", project_path="; ".join(sorted(set(o)))))
for n, c in HD.items(): assets.append(dict(name=n, creator=c + " (Poly Haven)", source_url=f"https://polyhaven.com/a/{n}", license="CC0 1.0", attribution="", modifications="none (colour is changed in the sky shader)", project_path=f"game/assets/hdri/{n}.hdr"))
json.dump(assets, open(os.path.join(R, "docs/assets/materials.json"), "w"), indent=1, ensure_ascii=False)
use = {}
for k, d in P.items(): use.setdefault(d["src"], []).append("ph_" + k)
pr = [dict(name=s, creator=", ".join(models[s]["authors"]) + " (Poly Haven)", source_url=f"https://polyhaven.com/a/{s}", license="CC0 1.0", attribution="", modifications="parts separated or joined, decimated, colours and roughness unified, third-party lettering removed where needed, own collision boxes", project_path="; ".join(f"game/assets/models/{i}/" for i in o) + "; textures in game/assets/models/_ph/") for s, o in sorted(use.items()) if not s.startswith("fuel/")]
pr.append(dict(name="Red Pleather Rolling Office Chair / Office Chair", creator="zhixson; SDF version by Cole Biesemeyer (Open Robotics)", source_url="https://fuel.gazebosim.org/1.0/OpenRobotics/models/Office%20Chair", license="CC BY 4.0", attribution="\"Red Pleather Rolling Office Chair\" by zhixson (https://sketchfab.com/3d-models/red-pleather-rolling-office-chair-d36c84dc98284e93b6719cc67ea01514), distributed by Open Robotics on Gazebo Fuel as \"Office Chair\", licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: recoloured to charcoal, textures reduced to 1K, converted, collision boxes added.", modifications="recoloured, textures reduced to 1K, converted, own collision boxes", project_path="game/assets/models/ph_office_chair/; textures in game/assets/models/_ph/"))
json.dump(pr, open(os.path.join(R, "docs/assets/props_downloaded.json"), "w"), indent=1, ensure_ascii=False)
open(os.path.join(R, "docs/licenses/CC0-1.0_ambientCG_PolyHaven.txt"), "w").write("""Textures, sky images and models from ambientCG (https://ambientcg.com) and Poly Haven (https://polyhaven.com) are released under
Creative Commons CC0 1.0 Universal (public domain dedication). Full legal text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
Licence statements: https://docs.ambientcg.com/license/ and https://polyhaven.com/license
No attribution is required; the individual works and authors are listed in docs/assets/materials.json and docs/assets/props_downloaded.json.
""")
mp_ = os.path.join(H, "materials_measured.json"); meas = json.load(open(mp_)) if os.path.exists(mp_) else {}
def alb(k): m = meas.get(k); return f"{.2126 * m['albedo'][0] + .7152 * m['albedo'][1] + .0722 * m['albedo'][2]:.2f} / {m['orm'][1]:.2f}" if m and not k.startswith(("glass", "light_panel")) else ""
idx = J("source/textures/materials_index.json"); dec = J("game/assets/textures/decals/index.json"); pages = sorted(f for f in os.listdir(os.path.join(R, "docs/catalog")) if f.startswith(("materials_", "decals", "sky_", "baked_")))
idx.update({"facade_dusk": {"surface": "concrete", "note": "self-lit tower facade at sunset, any box"}, "facade_night": {"surface": "concrete", "note": "self-lit tower facade at night, any box"}})
t = open(os.path.join(H, "catalog_intro.md")).read(); t += "\n## Pictures\n" + "".join(f"![{p}](catalog/{p})\n" for p in pages) + "\n## Materials\nUse `load(\"res://materials/<name>.tres\")`. `get_meta(\"surface\")` gives the collider surface.\n\n| name | surface | what it is | albedo / roughness as baked |\n|---|---|---|---|\n" + "".join(f"| {k} | {v['surface']} | {v['note']} | {alb(k)} |\n" for k, v in idx.items())
t += "\n## Decals\nTextures in `res://assets/textures/decals/<name>_c.webp` (albedo + alpha), `_n.webp` (normal, not for all), `_orm.webp`. Size in metres = `Decal.size.x`, `Decal.size.z`.\n\n| name | size (m) | what it is |\n|---|---|---|\n" + "".join(f"| {k} | {v['size'][0]} x {v['size'][1]} | {v['note']} |\n" for k, v in dec.items())
open(os.path.join(R, "docs/MATERIAL_CATALOG.md"), "w").write(t)
W = os.path.join(R, "downloads/props_work"); rows = ""
for k, d in P.items():
	f = f"{W}/{k}.json"
	if not os.path.exists(f) or not os.path.exists(os.path.join(R, f"game/assets/models/ph_{k}/ph_{k}.tscn")): continue
	g = json.load(open(f)); rows += f"| ph_{k} | {g['size'][0]:.2f} x {g['size'][1]:.2f} x {g['size'][2]:.2f} | {d['mount']} | {', '.join({'r': 'residence', 'w': 'ward17', 'l': 'level38', 'a': 'any'}[c] for c in d['tags'])} | {g['tris']} | {d['desc']} |\n"
sec = "<!-- downloaded props: begin (written by source/textures/make_docs.py) -->\n## Downloaded props (Poly Haven CC0; the office chair is CC BY 4.0)\nAll ids start with `ph_`. Size is width x height x depth. Lamps carry metadata `lamp_surface` (surface index whose emission can be switched).\n\n" + "".join(f"![{p}](catalog/{p})\n" for p in sorted(os.listdir(os.path.join(R, "docs/catalog"))) if p.startswith("props_downloaded_")) + f"\n| id | size (m) | mount | tags | tris | description |\n|---|---|---|---|---|---|\n{rows}<!-- downloaded props: end -->\n"
p = os.path.join(R, "docs/PROP_CATALOG.md"); old = open(p).read() if os.path.exists(p) else "# Prop catalogue\n\n"
a, b = "<!-- downloaded props: begin", "<!-- downloaded props: end -->\n"
open(p, "w").write(old[:old.index(a)] + sec + old[old.index(b) + len(b):] if a in old and b in old else old.rstrip("\n") + "\n\n" + sec)
print(len(assets), "sources,", len(pr), "models,", len(idx), "materials,", len(dec), "decals,", rows.count("\n"), "props")
