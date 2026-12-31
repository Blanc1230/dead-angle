#!/usr/bin/env python3
"""Downloads the raw third-party sources of the material library into downloads/ (git-ignored).
   python fetch.py textures|hdri|models [id ...]     sizes and md5 come from manifest.json (Poly Haven API); ambientCG has no published checksum, so size + zip CRC."""
import concurrent.futures as cf, hashlib, json, os, sys, urllib.request, zipfile
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE)); DL = os.path.join(ROOT, "downloads")
M = json.load(open(os.path.join(HERE, "manifest.json"))); UA = {"User-Agent": "asset-fetch/1.0"}
ACG_2K = "Concrete044A Concrete031 Concrete034 Wood051 Marble012 Marble016 PaintedPlaster017 Terrazzo001 Carpet012 Asphalt025C PavingStones127 Leaking012B Leaking012C Leaking007".split()
ACG_1K = "Wallpaper002C Rubber001 Rubber004 Metal027 PaintedMetal010 Plastic012B Leather026 Fabric030 Fabric066 Carpet016 Ground048 Moss002 Gravel024 Granite002A Fingerprints002 Fingerprints009 Scratches003 Scratches005 SurfaceImperfections003 SurfaceImperfections014".split()
PH_2K = "concrete walnut_veneer garage_floor linoleum_brown rough_linen".split()
HDRI = {"kloppenheim_07_puresky": "2k", "belfast_sunset_puresky": "4k"}
def get(url, path, size=0, md5=""):
	if os.path.exists(path) and (not size or os.path.getsize(path) == size): return "kept"
	os.makedirs(os.path.dirname(path), exist_ok=True)
	with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r: data = r.read()
	if size and len(data) != size: raise IOError(f"size {len(data)} != {size}")
	if md5 and hashlib.md5(data).hexdigest() != md5: raise IOError("md5 mismatch")
	open(path, "wb").write(data); return f"{len(data) / 1e6:.1f} MB"
def acg(i, res):
	d = os.path.join(DL, "textures", i); z = os.path.join(DL, "textures", f"{i}_{res}.zip")
	if os.path.isdir(d) and len(os.listdir(d)) > 1: return "kept"
	r = get(f"https://ambientcg.com/get?file={i}_{res}-JPG.zip", z); os.makedirs(d, exist_ok=True)
	with zipfile.ZipFile(z) as f:
		if f.testzip(): raise IOError("bad zip")
		for n in f.namelist():
			b = os.path.basename(n)
			if b.lower().endswith((".jpg", ".png")) and "NormalDX" not in b and "_" in b: open(os.path.join(d, b.split("-JPG_")[-1]), "wb").write(f.read(n))
	os.remove(z); return r
def api(i):
	p = os.path.join(DL, "api", i + ".json")
	get(f"https://api.polyhaven.com/files/{i}", p); return json.load(open(p))
def ph_tex(i, res):
	f = api(i); out = []
	for k, n in (("Diffuse", "Color"), ("nor_gl", "NormalGL"), ("arm", "ARM"), ("Displacement", "Displacement")):
		if k in f: e = f[k][res]["jpg"]; out.append(get(e["url"], os.path.join(DL, "textures", "ph_" + i, n + ".jpg"), e["size"], e["md5"]))
	return ",".join(out)
def hdri(i, res): e = api(i)["hdri"][res]["hdr"]; return get(e["url"], os.path.join(DL, "hdri", f"{i}.hdr"), e["size"], e["md5"])
def model(m, res="1k"):
	for e in m["files"][res]: get(e["url"], os.path.join(DL, "props", m["id"], e["path"]), e["size"], e["md5"])
	a = M["foliage_alpha"].get(m["id"])
	if a: get(a["url"], os.path.join(DL, "props", m["id"], "textures/alpha.png"), a["size"], a["md5"])
	return "ok"
def fuel_chair(_):
	d = os.path.join(DL, "props/fuel/Office_Chair"); z = os.path.join(DL, "props/fuel/office_chair.zip")
	if os.path.isdir(d): return "kept"
	get("https://fuel.gazebosim.org/1.0/OpenRobotics/models/Office%20Chair.zip", z); os.makedirs(d)
	with zipfile.ZipFile(z) as f:
		if f.testzip(): raise IOError("bad zip")
		for n in f.namelist():
			if not n.endswith("/"): open(os.path.join(d, os.path.basename(n)), "wb").write(f.read(n))
	os.remove(z); return "ok"
def main():
	what, only = sys.argv[1], sys.argv[2:]; jobs = []
	if what == "textures": jobs = [(acg, i, "2K") for i in ACG_2K] + [(acg, i, "1K") for i in ACG_1K] + [(ph_tex, i, "2k") for i in PH_2K]
	if what == "hdri": jobs = [(hdri, i, r) for i, r in HDRI.items()]
	if what == "models": from props_table import P; used = {d["src"] for d in P.values()}; jobs = [(model, m) for m in M["poly_haven_models"] if m["id"] in used] + [(fuel_chair, "office_chair")]
	if only: jobs = [j for j in jobs if (j[1]["id"] if isinstance(j[1], dict) else j[1]) in only]
	with cf.ThreadPoolExecutor(6) as ex:
		fs = {ex.submit(j[0], *j[1:]): j for j in jobs}
		for f in cf.as_completed(fs):
			n = fs[f][1]; n = n["id"] if isinstance(n, dict) else n
			try: print(n, f.result(), flush=True)
			except Exception as e: print("FAILED", n, e, flush=True)
main()
