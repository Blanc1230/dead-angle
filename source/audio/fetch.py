"""Download the raw material listed in clips.txt, guns.txt and commons.txt into downloads/audio (git-ignored).
fetch.py fsd | guns | commons     Existing files are skipped, so it can be restarted. Zenodo asks for 10 s between requests."""
import json, os, struct, subprocess, sys, time, urllib.parse, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); RAW = os.path.join(HERE, "../../downloads/audio"); UA = "asset-fetch/1.0"
GUNS = "https://raw.githubusercontent.com/buddingmonkey/FreeFirearmsSFXLibrary/beb2f4041f3d6740fa0aeaf0e71159bd65a78c1b/"
ZEN = "https://zenodo.org/records/4060432/files/"; last = 0.0
def lines(f): return [l.strip() for l in open(os.path.join(HERE, f)) if l.strip() and not l.startswith("#")]
def curl(url, out=None, rng=None, delay=0.0):
    global last
    for n in range(5):
        time.sleep(max(0.0, last + delay - time.time())); last = time.time()
        r = subprocess.run(["curl", "-s", "-f", "-L", "-A", UA, "-m", "400", *(["-r", rng] if rng else []), *(["-o", out] if out else []), url], capture_output=True)
        if r.returncode == 0: return r.stdout
        print("retry", url[-60:], r.returncode, flush=True); time.sleep(8 * (n + 1))
    return None
def fsd():
    ix = json.load(open(os.path.join(HERE, "records/fsd_index_used.json")))     # position of every used clip in the split archive; os.makedirs(os.path.join(RAW, "fsd"), exist_ok=True)
    ids = [(l.split()[0], i) for l in lines("clips.txt") for i in l.split()[1:]]
    for cat, i in ids:
        out = os.path.join(RAW, "fsd", i + ".wav")
        if os.path.exists(out): continue
        split, part, off, cs, us, method, nl = ix["files"][i]; size = ix["parts"][part]; end = off + 30 + nl + 256 + cs
        d = curl(ZEN + part + "?download=1", rng=f"{off}-{min(end, size) - 1}", delay=10.0)
        if d and end > size:
            names = [p for p in ix["parts"] if "." + split + "_" in p]; k = names.index(part)
            if k + 1 < len(names): d += curl(ZEN + names[k + 1] + "?download=1", rng=f"0-{end - size - 1}", delay=10.0) or b""
        if not d or d[:4] != b"PK\x03\x04": print("FAILED", i, flush=True); continue
        a, b = struct.unpack("<HH", d[26:30]); z = d[30 + a + b:30 + a + b + cs]; w = zlib.decompress(z, -15) if method == 8 else z
        if len(w) != us or w[:4] != b"RIFF": print("BAD", i, flush=True); continue
        open(out, "wb").write(w); print(cat, i, len(w), flush=True)
def guns():
    os.makedirs(os.path.join(RAW, "guns"), exist_ok=True)
    for l in lines("guns.txt"):
        folder, files = [x.strip() for x in l.split("|")]
        for f in files.split():
            out = os.path.join(RAW, "guns", f + ".wav")
            if os.path.exists(out): continue
            if curl(GUNS + urllib.parse.quote(f"{folder}/{f}.wav"), out + ".part") is None: print("FAILED", f, flush=True); continue
            os.rename(out + ".part", out); print(f, os.path.getsize(out), flush=True)
def commons():
    os.makedirs(os.path.join(RAW, "commons"), exist_ok=True)
    for u in lines("commons.txt"):
        out = os.path.join(RAW, "commons", urllib.parse.unquote(u.rsplit("/", 1)[1]).replace(" ", "_"))
        if os.path.exists(out): continue
        ok = curl(u, out, delay=2.0) is not None; print("ok" if ok else "FAILED", out.rsplit("/", 1)[1], flush=True)
{"fsd": fsd, "guns": guns, "commons": commons}[sys.argv[1]]()
print("DONE", sys.argv[1])
