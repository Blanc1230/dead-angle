"""tools/bl source/props/hospital/build.py [--only=id,id | --match=text | --list] [--out=dir]
Builds the ward and shared props into build/props_ward/<id>.json + .bin; then
tools/gd tool res://qa/tools/props_hospital_build.gd [--ids=a,b] makes the scenes."""
import glob, importlib, os, sys, time, traceback
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "../shared"), os.path.join(HERE, "..")]
import bpy, wkit
A = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else {}
only = [x for x in A.get("only", "").split(",") if x]; out = A.get("out", os.path.join(wkit.ROOT, "build/props_ward")); os.makedirs(out, exist_ok=True); order = {}
for f in sorted(glob.glob(os.path.join(HERE, "p_*.py")) + glob.glob(os.path.join(HERE, "../shared/s_*.py"))):
	importlib.import_module(os.path.basename(f)[:-3])
order = {k: v[0].__module__ for k, v in wkit.PROPS.items()}
if "list" in A: print("\n".join("%s %s" % (v, k) for k, v in order.items())); sys.exit()
taken = {f[:-5] for f in os.listdir(os.path.join(wkit.ROOT, "build/props")) if f.endswith(".json")} & set(wkit.PROPS) if os.path.isdir(os.path.join(wkit.ROOT, "build/props")) else set()
if taken: sys.exit("ids already used by another prop author: %s" % sorted(taken))
bad = []; want = [k for k in wkit.PROPS if (not only or k in only) and A.get("match", "") in k and A.get("file", "") in order[k]]
part = A.get("part"); want = want[int(part.split("/")[0])::int(part.split("/")[1])] if part else want
for k in want:
	t = time.time(); fn, info = wkit.PROPS[k]; p = wkit.P(k, dict(info, area=order[k]))
	try: fn(p); j = p.dump(out); print("PROP %-28s %6d tris  %s  %.1fs" % (k, j["tris"], " x ".join("%.2f" % x for x in j["size"]), time.time() - t), flush=True)
	except Exception: traceback.print_exc(); bad.append(k)
	for c in (bpy.data.objects, bpy.data.meshes):
		for x in list(c): c.remove(x)
print("done", len(want), "failed", bad); sys.exit(1 if bad else 0)
