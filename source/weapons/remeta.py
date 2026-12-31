"""Refreshes markers, attachments, markings and metadata of an existing raw export without baking again.  tools/bl source/weapons/remeta.py <rawdir> <id>..."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from export import *
a = sys.argv[sys.argv.index("--") + 1:]
for wid in a[1:]:
    reset(); w = load(wid); m = meta(w); p = os.path.join(a[0], wid + ".json"); j = json.load(open(p)); j.update({k: m[k] for k in ("markers", "attach", "meta")}); j.update(decals=w.decals, wear=w.wear); json.dump(j, open(p, "w")); print("META", wid)
