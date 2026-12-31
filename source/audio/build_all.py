"""Rebuilds every sound from the raw recordings: fetch.py guns|fsd|commons first, then this, then tools/gd import."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
H = os.path.dirname(os.path.abspath(__file__)); jobs = [["build_guns.py", w] for w in ("tern9", "halden6", "kitec", "orsk12", "lode9")] + [[m] for m in ("build_handling.py", "build_steps.py", "build_impacts.py", "build_doors.py", "build_foley.py", "build_voices.py", "build_objects.py", "build_ui_music.py", "build_amb_storm.py")]
def run(j): r = subprocess.run([sys.executable, *j], cwd=H, capture_output=True, text=True); print("ok    " if r.returncode == 0 else "FAILED", " ".join(j), "" if r.returncode == 0 else r.stderr[-600:], flush=True); return r.returncode
with ThreadPoolExecutor(4) as p: bad = sum(p.map(run, jobs))
bad += run(["build_amb_site.py"]) + run(["build_furniture.py"]) + run(["finish.py"]) + run(["credits.py"]); sys.exit(1 if bad else 0)      # the distant doors are made from the finished doors, the chair from finished slides, knocks and cloth
