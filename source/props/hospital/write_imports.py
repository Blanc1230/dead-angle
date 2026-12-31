#!/usr/bin/env python3
"""Import settings of the ward textures: VRAM compressed, mipmaps, normal maps flagged. Run before tools/gd import when a texture is new."""
import glob, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
for f in glob.glob(os.path.join(ROOT, "game/assets/models/ward_common/*.png")):
	b = os.path.basename(f); n = b.startswith("n_"); hq = b.startswith("atlas") or b == "grunge.png" or n
	if os.path.exists(f + ".import") and "compress/mode=2" in open(f + ".import").read(): continue
	open(f + ".import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/models/ward_common/%s"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=%s\ncompress/normal_map=%d\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n' % (b, str(hq).lower(), 1 if n else 2))
