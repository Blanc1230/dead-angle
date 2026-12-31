"""Fills the tables of docs/AUDIO.md. doc_table.py BANK_DUMP_DIR MIX_DIR [MIX_DIR ...] (written by audio_validate.gd and audio_mixes.gd)."""
import glob, json, os, re, sys, numpy as np
import dsp as d
P = os.path.join(d.ROOT, "docs/AUDIO.md"); man = json.load(open(sys.argv[1] + "/manifest.json")); built = {}
for f in glob.glob(d.ROOT + "/source/audio/records/built/*.json"): built.update(json.load(open(f)))
rows = {}
for n, m in man.items(): rows.setdefault(re.sub(r"_\d+$", "", n).replace("__", "/"), m)
t = ["| Sound | Takes | Seconds | Loudness | Peak | Level | Gain | Bands dB (<200, <1k, <5k, >5k) |", "|---|---|---|---|---|---|---|---|"]
for k in sorted(rows): b = built[k]; m = rows[k]; t.append(f"| {k} | {b['n']} | {b['dur']:.2f} | {b['lufs'] if b['loop'] or k.startswith('music') else b['loud']:.1f} | {b['peak']:.1f} | {m['level']:.1f} | {m['volume']:+.1f} | {' '.join(str(round(q)) for q in b['bands'])} |")
u = ["Through the real mixer, defaults, medium dynamic range, 44.1 kHz.", "", "| Moment | Integrated LUFS | Loudest 100 ms | Peak dBFS | Left-right dB | Spectral centre Hz |", "|---|---|---|---|---|---|"]
for q in sys.argv[2:]:
    for p in sorted(glob.glob(q + "/*.f32")): x = d.resample(np.fromfile(p, "<f4").reshape(-1, 2).astype(float), 44100, d.SR); e = (x ** 2).mean(0) + 1e-12; u.append(f"| {os.path.basename(p)[:-4]} | {d.lufs(x):.1f} | {d.loud(x):.1f} | {d.peak(x):.1f} | {10 * np.log10(e[0] / e[1]):+.1f} | {d.centroid(x):.0f} |")
s = open(P).read(); s = re.sub(r"<!-- mixes -->.*?(?=\n## Loudness)", lambda _: "<!-- mixes -->\n" + "\n".join(u) + "\n", s, flags=re.S); s = re.sub(r"<!-- table -->.*", lambda _: "<!-- table -->\n" + "\n".join(t) + "\n", s, flags=re.S); open(P, "w").write(s); print(len(t) - 2, "sounds,", len(u) - 4, "mixes")
