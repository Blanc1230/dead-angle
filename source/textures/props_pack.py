#!/usr/bin/env python3
"""Textures and materials of the downloaded props. Run after props_convert.py, before qa/tools/materials_props_build.gd.
Shared folder game/assets/models/_ph: <material>_c/_n/_orm + <material>.tres; writes downloads/props_work/materials.json (prop -> material paths)."""
import json, os, shutil, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.dont_write_bytecode = True; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from props_table import P
from pack import lin, srgb, LUM, importfile, spectral, blur, norm01, smooth
ROOT = os.path.dirname(os.path.dirname(HERE)); RAW = os.path.join(ROOT, "downloads/props"); WORK = os.path.join(ROOT, "downloads/props_work"); OUT = os.path.join(ROOT, "game/assets/models/_ph"); RES = "res://assets/models/_ph/"; os.makedirs(OUT, exist_ok=True)
def rd(p): return np.asarray(Image.open(p).convert("RGB"), np.float32) / 255
def wr(a, name, q=92, sub=2):
	p = f"{OUT}/{name}"; u = (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
	if name.endswith(".webp"): Image.fromarray(u, "RGBA").save(p, quality=q, alpha_quality=95, exact=True, method=4)
	else: Image.fromarray(u, "RGB").save(p, quality=q, subsampling=sub)
	return RES + name
def fix(mat, c):
	"""edits that keep third-party lettering, brands and odd colours out of the game"""
	n = c.shape[0]; g = lambda x0, y0, x1, y1: (slice(int(y0 * n), int(y1 * n)), slice(int(x0 * n), int(x1 * n)))
	if mat == "korean_fire_extinguisher_01_body":
		for b, s in (((0, 0, .335, .185), (.45, .3)), ((.185, .57, .43, .68), (.1, .45))):   # painted over with a clean piece of the same red
			q = g(*b); h, w = c[q].shape[:2]; src = c[g(.03, .36, .17, .55)].copy(); src = np.asarray(Image.fromarray((src * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255; c[q] = src * .97
	if mat == "wall_clock": a, b, h = int(.595 * n), slice(int(.225 * n), int(.33 * n)), int(.055 * n); c[a:a + h, b] = c[a + h + 8:a + 2 * h + 8, b]
	if mat == "binder_notebook": r = int(.052 * n); y, x, y1 = int(.309 * n), int(.222 * n), int(.185 * n); c[y - r:y + r, x - r:x + r] = c[y1 - r:y1 + r, x - r:x + r]
	if mat == "CoffeeCart_01_props":   # parody brand names on machine, cans and cartons: smeared until unreadable
		for b in ((157, 134, 174, 186), (185, 45, 207, 95), (303, 98, 332, 148), (78, 22, 100, 62), (92, 108, 137, 148), (372, 8, 440, 182), (383, 228, 442, 374), (218, 326, 270, 388), (238, 442, 292, 510), (466, 300, 527, 352), (452, 492, 485, 522)):
			q = g(*(v / 544 for v in b)); w = c[q]; c[q] = np.stack([ndimage.gaussian_filter(w[..., i], (7, 7), mode="nearest") for i in range(3)], -1)
	if mat == "tool_cart":
		l = lin(c); gr = np.clip((l[..., 1] - np.maximum(l[..., 0], l[..., 2] * .9)) / np.maximum(l[..., 1], 1e-4) * 3.2, 0, 1)[..., None]; v = (l @ LUM)[..., None]; ivory = np.clip(v / max(float(np.median(v[gr[..., 0] > .6])), 1e-3), .3, 1.35) * np.array([.50, .49, .44]); c = l * (1 - gr) + ivory * gr; worn = (1 - gr) * np.clip((c[..., :1] - c[..., 2:] * 1.15) * 30, 0, 1); steel = np.clip((c @ LUM)[..., None] * 3.2, .10, .32) * np.array([1., .985, .96]); c = srgb(c * (1 - worn * .85) + steel * worn * .85)
	if mat == "industrial_wall_lamp": l = lin(c); v = (l @ LUM)[..., None]; c = srgb(np.clip((v + (l - v) * .25) * np.array([.62, .64, .64]), 0, 1))
	return c
ARTS = ["fog", "stair", "ink"]
def art(kind):
	"""own abstract pictures for the frames, 768 x 1024"""
	w, h = 768, 1024; y, x = np.mgrid[0:h, 0:w].astype(np.float32); u, v = x / w, y / h; n = lambda b, lo, hi, s: np.asarray(Image.fromarray(spectral(1024, b, lo, hi, s)).crop((0, 0, w, h)))
	if kind == 0:   # layered coast in mist
		c = np.ones((h, w, 3)) * np.array([.70, .71, .70]) * (1 - .18 * np.abs(v - .42))[..., None]
		for i, (y0, a, t) in enumerate(((.46, .035, .52), (.54, .05, .36), (.64, .07, .20), (.78, .05, .09))): r = y0 + a * (n(2.6, 1, 60, 100 + i)[i * 90] - .5) * 2.2; m = smooth(0, .004, v - r[None, :])[..., None]; fogm = np.exp(-np.clip(v - r[None, :], 0, 1) * 9)[..., None]; c = c * (1 - m) + m * (np.array([t, t * 1.02, t * 1.03]) * (1 - fogm * .5) + .55 * fogm * .5)
	elif kind == 1:   # concrete stair, hard side light
		c = np.ones((h, w, 3)) * .10; k = np.floor((v * 1.25 + .1 * 0) * 14); edge = .92 - k * .055; lit = smooth(-.002, .002, edge - u); tread = (v * 17.5) % 1; c = np.where(lit[..., None] > .5, (.62 - .30 * tread - .22 * v)[..., None], (.045 + .05 * (1 - v))[..., None]) * np.ones(3); c *= (1 + (n(1., 8, 400, 120) - .5) * .22)[..., None]; sh = smooth(-.01, .01, u - .15 - v * .35); c *= (.35 + .65 * sh)[..., None]
	else:   # ink field on cream paper
		m = n(2.8, 1, 30, 130); b = smooth(.50, .58, m + (n(1.2, 20, 400, 131) - .5) * .12) * smooth(.10, .16, u) * smooth(.10, .16, 1 - u) * smooth(.09, .13, v) * smooth(.12, .18, 1 - v); c = np.array([.78, .75, .68]) * (1 - b[..., None] * .96) + b[..., None] * np.array([.018, .022, .03])
	return srgb(np.clip(c * (1 + (np.random.default_rng(5).random((h, w, 1)) - .5) * .05), 0, 1))
def tres(name, kind, ext, props, surface="wood"):
	o = f'[gd_resource type="{kind}" load_steps={len(ext) + 1} format=3]\n\n' + "".join(f'[ext_resource type="Texture2D" path="{q}" id="{i + 1}"]\n' for i, (k, q) in enumerate(ext)) + f'\n[resource]\nresource_name = "{name}"\n' + "".join(f'{k} = ExtResource("{i + 1}")\n' for i, (k, q) in enumerate(ext)) + "".join(f"{k} = {v}\n" for k, v in props.items()) + f'metadata/surface = &"{surface}"\n'
	open(f"{OUT}/{name}.tres", "w").write(o); return f"{RES}{name}.tres"
def plain(name, color, rough, metal=0., **k): return tres(name, "StandardMaterial3D", [], dict(albedo_color="Color(%.4g, %.4g, %.4g, 1)" % tuple(color), roughness=rough, metallic=metal, **k), "glass")
done = {}
def build(pid, d, mats):
	src = d["src"]
	if src.startswith("fuel/"):   # separate PNG maps, 2K
		s = "fuel_" + pid; q = os.path.join(RAW, src); f = lambda k: next(os.path.join(q, x) for x in os.listdir(q) if x.rsplit(".", 1)[0].endswith("_" + k)); z = lambda k: np.asarray(Image.open(f(k)).convert("RGB").resize((1024, 1024), Image.LANCZOS), np.float32) / 255
		c = lin(z("Albedo")); red = np.clip((c[..., :1] - c[..., 1:2] * 1.6) * 12, 0, 1); v = (c @ LUM)[..., None]; c = c * (1 - red) + red * np.array([.050, .052, .056]) * (v / .11); o = np.dstack([np.ones((1024, 1024)), np.clip(z("Roughness")[..., 0] * 1. + red[..., 0] * .15, .05, 1), z("Metalness")[..., 0]])
		ext = [("albedo_texture", wr(srgb(np.clip(c, 0, .9)), s + "_c.jpg")), ("orm_texture", wr(o, s + "_orm.jpg", 90)), ("normal_texture", wr(z("Normal"), s + "_n.jpg", 94, 0))]
		for k, nm in (("c", 2), ("orm", 2), ("n", 1)): importfile(f"{OUT}/{s}_{k}.jpg", normal=nm)
		return [tres("ph_" + s, "ORMMaterial3D", ext, dict(normal_enabled="true"), d["surface"])]
	g = json.load(open(f"{RAW}/{src}/{src}_1k.gltf")); by = {m["name"]: m for m in g["materials"]}; out = []
	img = lambda t: os.path.join(RAW, src, g["images"][g["textures"][t["index"]]["source"]]["uri"]) if t else None
	for mn in mats:
		mn = mn.split(".0")[0]
		m = by.get(mn, {}); q = m.get("pbrMetallicRoughness", {}); s = mn.replace("korean_", "")
		if mn in d["mats"]: out.append(f"res://materials/{d['mats'][mn]}.tres"); continue
		if "bottle" == d["extra"] and "glass_" in mn:
			col = {"orange": (.030, .012, .003), "yellow": (.050, .044, .010), "clear": (.030, .034, .024), "green": (.004, .013, .005)}[mn.rsplit("_", 1)[1]]; out.append(plain("ph_" + s, srgb(np.array(col)), .06, metallic_specular=.6, clearcoat_enabled="true", clearcoat=.6, clearcoat_roughness=.05)); continue
		if "glass" in mn and src in ("security_camera_01", "security_camera_02", "wall_clock", "electric_stove", "korean_fire_extinguisher_01"): out.append(plain("ph_lens_dark", (.055, .058, .06), .05, metallic_specular=.6)); continue
		if mn == "CoffeeCart_01_mugs": out.append(plain("ph_mug_white", (.86, .85, .82), .16)); continue
		if "artwork" in mn:
			i = int(d["extra"][3]); n = f"art_{ARTS[i]}"
			if n not in done: done[n] = 1; p = wr(art(i), n + "_c.jpg", 93, 0); importfile(f"{OUT}/{n}_c.jpg", True); tres("ph_" + n, "StandardMaterial3D", [("albedo_texture", p)], dict(roughness=.38, clearcoat_enabled="true", clearcoat=1., clearcoat_roughness=.03), "glass")
			out.append(f"{RES}ph_{n}.tres"); continue
		key = "ph_" + s; out.append(f"{RES}{key}.tres")
		if key in done: continue
		done[key] = 1; tone = d["tone"].get(mn) if isinstance(d["tone"], dict) else d["tone"]; c = fix(mn, rd(img(q["baseColorTexture"])).copy()) if q.get("baseColorTexture") else np.ones((64, 64, 3)) * .8
		if tone: l = lin(c); v = (l @ LUM)[..., None]; c = srgb(np.clip((v + (l - v) * tone[1]) * np.array(tone[0]), .0, .9))
		cut = (m.get("alphaMode") == "MASK") and os.path.exists(f"{RAW}/{src}/textures/alpha.png"); leaf = cut; ext = []; props = {}
		if cut: a = np.asarray(Image.open(f"{RAW}/{src}/textures/alpha.png").convert("L"), np.float32) / 255; ext.append(("albedo_texture", wr(np.dstack([c, a]), s + "_c.webp"))); importfile(f"{OUT}/{s}_c.webp", True); props.update(transparency=2, alpha_scissor_threshold=.45, cull_mode=2, backlight_enabled="true", backlight="Color(0.16, 0.2, 0.07, 1)", alpha_antialiasing_mode=1, alpha_antialiasing_edge=.3)
		elif m.get("alphaMode") == "MASK" and "label" in str(img(q.get("baseColorTexture"))): a = smooth(.02, .06, c.max(-1)); ext.append(("albedo_texture", wr(np.dstack([c * .9, a]), s + "_c.webp"))); importfile(f"{OUT}/{s}_c.webp", True); props.update(transparency=2, alpha_scissor_threshold=.5)
		else: ext.append(("albedo_texture", wr(c, s + "_c.jpg"))); importfile(f"{OUT}/{s}_c.jpg")
		r = img(q.get("metallicRoughnessTexture"))
		if r:
			o = rd(r).copy()
			if r.endswith("rough_1k.jpg"): o[..., 0] = 1; o[..., 2] = 0
			if tone: o[..., 1] = np.clip(o[..., 1] * tone[3] + tone[2], .04, 1)
			if q.get("metallicFactor") == 0: o[..., 2] = 0
			ext.append(("orm_texture", wr(o, s + "_orm.jpg", 90))); importfile(f"{OUT}/{s}_orm.jpg")
		n = img(m.get("normalTexture"))
		if n: shutil.copyfile(n, f"{OUT}/{s}_n.jpg"); importfile(f"{OUT}/{s}_n.jpg", normal=1); ext.append(("normal_texture", f"{RES}{s}_n.jpg")); props["normal_enabled"] = "true"
		if not r: props["roughness"] = q.get("roughnessFactor", .5)
		if d["extra"] == "lamp" and (mn.endswith(("_light", "lights_glass")) or mn in ("industrial_wall_lamp_glass", "modern_ceiling_lamp_01_glass")):
			warm = {"modern_ceiling_lamp_01": (1., .80, .58), "desk_lamp_arm_01": (1., .82, .6), "industrial_wall_lamp": (1., .86, .68)}.get(src, (.90, .97, 1.)); props.update(emission_enabled="true", emission="Color(%g, %g, %g, 1)" % warm, emission_energy_multiplier=1.4 if src == "modern_ceiling_lamp_01" else 3.)
		tres(key, "ORMMaterial3D" if r else "StandardMaterial3D", ext, props, d["surface"])
	return out
if __name__ == "__main__":
	res = {}
	for pid, d in P.items():
		f = f"{WORK}/{pid}.json"
		if os.path.exists(f):
			try: res[pid] = build(pid, d, json.load(open(f))["materials"])
			except Exception as e: import traceback; traceback.print_exc(); print("FAILED", pid, e)
	json.dump({k: dict(materials=v, **{a: P[k][a] for a in ("desc", "tags", "mount", "surface", "mass", "gi", "extra", "src")}) for k, v in res.items()}, open(f"{WORK}/materials.json", "w"), indent=1); print(len(res), "props,", len(done), "materials")
