#!/usr/bin/env python3
"""Contact sheets and the catalogue section of the ward and shared props, from pictures written by qa/tools/props_hospital_shot.gd.
   catalog.py sheet out.png id,id,...  [--thumbs=dir] [--cols=4]    one sheet for review
   catalog.py all                                                   docs/catalog/props_ward_<n>.png and docs/PROP_CATALOG.md"""
import fcntl, glob, json, os, sys
from atlaskit import F, ROOT, is_cjk
from PIL import Image, ImageDraw
B = os.path.join(ROOT, "build/props_ward"); T = os.path.join(ROOT, "docs/qa/tmp/props_hospital/thumbs")
def info(i): return json.load(open(os.path.join(B, i + ".json")))
def sheet(out, ids, thumbs=T, cols=4, title=""):
	cw, ch = (480, 400) if cols < 5 else (400, 334); lab = 44; rows = -(-len(ids) // cols); top = 34 if title else 0; im = Image.new("RGB", (cols * cw, rows * (ch + lab) + top), (232, 230, 222)); d = ImageDraw.Draw(im)
	if title: d.text((12, 6), title, (40, 42, 42), F(18, 600))
	for k, i in enumerate(ids):
		x, y = k % cols * cw, k // cols * (ch + lab) + top; f = os.path.join(thumbs, i + ".png")
		if os.path.exists(f): im.paste(Image.open(f).convert("RGB").resize((cw - 4, ch - 4), Image.LANCZOS), (x + 2, y + 2))
		else: d.text((x + 20, y + 180), "no picture", (160, 40, 30), F(16))
		j = info(i); d.text((x + 8, y + ch + 2), i, (24, 26, 26), F(17, 650)); d.text((x + 8, y + ch + 23), "%.2f x %.2f x %.2f m  %s  %s  %d tris" % (*j["size"], j["mount"], "/".join(j["tags"]), j["tris"]), (90, 92, 88), F(12.5 if cols < 5 else 10.5))
	im.save(out, optimize=True)
GROUPS = [("Beds and patient care", "p_beds p_medical p_care"), ("Theatre, pharmacy, treatment", "p_theatre p_pharmacy"), ("Curtains, linen, cleaning", "p_soft"), ("Waiting, nursing station, offices", "p_ward p_office"), ("Ceiling, lighting, plant, lifts", "p_services p_plant"), ("Shared fittings", "s_fittings"), ("Shared storage and mission items", "s_storage"), ("Training hall", "s_training"), ("Signage", "s_signs"), ("Photoscanned CC0 pieces", "p_scans s_scans")]
def ids_of(files): return [os.path.basename(f)[:-5] for f in sorted(glob.glob(B + "/*.json"), key=lambda f: (files.split().index(json.load(open(f))["area"]) if json.load(open(f))["area"] in files.split() else 99, f)) if json.load(open(f))["area"] in files.split()]
def all_():
	n = 0; md = ["<!-- ward:begin -->", "## Ward 17 and shared equipment", "Made by `source/props/hospital` and `source/props/shared`; sheets `docs/catalog/props_ward_<n>.png`. Size is x (width) x y (height) x z (depth); the front faces -Z.", "Optional per instance: `mesh.set_instance_shader_parameter(\"wear_seed\", 0..10)` gives repeated props different stains. Marker3D children with metadata `light` tell where a real light belongs.", ""]
	for f in glob.glob(os.path.join(ROOT, "docs/catalog/props_ward_*.png")): os.remove(f)
	for title, files in GROUPS:
		ids = ids_of(files)
		if not ids: continue
		md += ["### " + title, "| id | size m | mount | tags | tris | gi | description |", "|---|---|---|---|---|---|---|"]
		for k in range(0, len(ids), 20): n += 1; sheet(os.path.join(ROOT, "docs/catalog/props_ward_%d.png" % n), ids[k:k + 20], cols=5, title="DEAD ANGLE props: %s (sheet %d)" % (title.lower(), n)); md.append("") if 0 else None
		for i in ids: j = info(i); md.append("| `%s` | %s | %s | %s | %d | %s | %s%s |" % (i, " x ".join("%.2f" % x for x in j["size"]), j["mount"], " ".join(j["tags"]), j["tris"], j["gi"], j["desc"], (", movable %g kg" % j["mass"]) if j["mass"] else ""))
		md.append("")
	md.append("<!-- ward:end -->"); p = os.path.join(ROOT, "docs/PROP_CATALOG.md")
	with open(p, "a+") as f:  # several authors append to this file
		fcntl.flock(f, fcntl.LOCK_EX); f.seek(0); s = f.read() or "# Prop catalogue\n"; a, b = s.find(md[0]), s.find(md[-1]); s = s[:a] + "\n".join(md) + s[b + len(md[-1]):] if a >= 0 and b > a else s.rstrip() + "\n\n" + "\n".join(md) + "\n"; f.seek(0); f.truncate(); f.write(s)
	print(n, "sheets")
if __name__ == "__main__":
	a = [x for x in sys.argv[1:] if not x.startswith("--")]; o = dict(x[2:].split("=") for x in sys.argv[1:] if x.startswith("--"))
	if a[0] == "sheet": sheet(a[1], a[2].split(","), o.get("thumbs", T), int(o.get("cols", 4)))
	else: all_()
