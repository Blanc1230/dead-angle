#!/usr/bin/env python3
"""Writes game/materials/*.tres from the table below. The table is the only place where materials are tuned; never edit the .tres by hand."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); GAME = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game"); OUT = os.path.join(GAME, "materials")
T = "res://assets/textures/surf/"; MASKS = {"mask_macro": T + "mask_macro.webp", "mask_wear": T + "mask_wear.webp", "mask_detail": T + "mask_detail.webp"}
def hexc(s): s = s.lstrip("#"); return tuple(int(s[i:i + 2], 16) / 255 for i in (0, 2, 4))
class Col(tuple): pass
def col(*c): return Col(c)   # sRGB colour that may exceed 1: lifts a texture above its own mean
def val(k, v):
	if isinstance(v, Col): return "Color(%.4g, %.4g, %.4g, 1)" % v
	if isinstance(v, bool): return str(v).lower()
	if isinstance(v, str): return "Color(%.4g, %.4g, %.4g, 1)" % hexc(v)
	if isinstance(v, tuple): return f"Vector{len(v)}({', '.join('%.5g' % x for x in v)})"
	return "%d" % v if isinstance(v, int) and k.startswith("cell_turn") else repr(float(v))
M, INFO = {}, {}
def mat(name, surface, shader, tex=None, note="", **p): M[name] = (surface, shader, tex, p); INFO[name] = note
def L(name, surface, tex, tile, note="", **p): mat(name, surface, "surf_layered", tex, note, tile=tile if isinstance(tile, tuple) else (tile, tile), **p)
def G(name, surface, tex, tile, cell, note="", **p): mat(name, surface, "surf_grid", tex, note, tile=tile if isinstance(tile, tuple) else (tile, tile), cell=cell, **p)
def S(name, surface, note="", tex=None, **p): M[name] = (surface, None, tex, p); INFO[name] = note   # StandardMaterial3D, properties as written in a .tres
exec(open(os.path.join(HERE, "materials_table.py")).read())
def write():
	os.makedirs(OUT, exist_ok=True)
	for n, (surface, shader, tex, p) in M.items():
		if shader is None:
			ext = [f'[ext_resource type="Texture2D" path="{q}" id="{i + 1}"]\n' for i, (k, q) in enumerate((tex or {}).items())]; body = "".join(f'{k} = ExtResource("{i + 1}")\n' for i, k in enumerate(tex or {})) + "".join(f"{k} = {val(k, v) if isinstance(v, str) and v[:1] == '#' else (str(v).lower() if isinstance(v, bool) else v)}\n" for k, v in p.items())
			open(f"{OUT}/{n}.tres", "w").write(f'[gd_resource type="StandardMaterial3D" load_steps={len(ext) + 1} format=3]\n\n{"".join(ext)}\n[resource]\nresource_name = "{n}"\n{body}metadata/surface = &"{surface}"\n'); continue
		ext = [("Shader", f"res://shaders/{shader}.gdshader")]; par = []
		def ref(path): ext.append(("Texture2D", path)); return f'ExtResource("{len(ext)}")'
		if tex: par += [("tex_c", ref(T + tex + "_c.webp")), ("tex_n", ref(T + tex + "_n.webp"))]
		src = open(os.path.join(GAME, "shaders", shader + ".gdshader")).read(); src += open(os.path.join(GAME, "shaders/surf_common.gdshaderinc")).read() if "surf_common" in src else ""
		for k, t in MASKS.items():
			if f"sampler2D {k} " in src: par.append((k, ref(t)))
		if "sampler2D tex_prints " in src: par.append(("tex_prints", ref(T + "mask_glass.webp")))
		for k in p:
			if f" {k} " not in src and f" {k};" not in src: sys.exit(f"{n}: shader {shader} has no parameter {k}")
		par += [(k, val(k, v)) for k, v in p.items()]
		o = f'[gd_resource type="ShaderMaterial" load_steps={len(ext) + 1} format=3]\n\n' + "\n".join(f'[ext_resource type="{t}" path="{q}" id="{i + 1}"]' for i, (t, q) in enumerate(ext))
		o += f'\n\n[resource]\nresource_name = "{n}"\nshader = ExtResource("1")\n' + "\n".join(f"shader_parameter/{k} = {v}" for k, v in par) + f'\nmetadata/surface = &"{surface}"\n'
		open(f"{OUT}/{n}.tres", "w").write(o)
	json.dump({n: {"surface": M[n][0], "note": INFO[n]} for n in M}, open(os.path.join(HERE, "materials_index.json"), "w"), indent=1); print(len(M), "materials")
write()
