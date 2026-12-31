"""Writes docs/assets/audio.json: one entry per third-party recording that is really used, with licence, source page and what was made of it.
Licences come from the metadata of the FSD50K release (Zenodo record 4060432), kept for the used clips in records/fsd50k_used.json."""
import glob, json, os, sys
import dsp
REC = os.path.join(dsp.ROOT, "source/audio/records"); built = {}
for f in glob.glob(REC + "/built/*.json"): built.update(json.load(open(f)))
use = {}
for name, v in built.items():
    for s in v["src"]: use.setdefault(s, []).append(name)
kept = os.path.join(REC, "fsd50k_used.json"); meta = json.load(open(kept)) if os.path.exists(kept) else {}
if len(sys.argv) > 1:
    full = json.load(open(sys.argv[1])); meta = {i: {k: full[i][k] for k in ("title", "uploader", "license", "description")} for i in use if i in full}; json.dump(meta, open(kept, "w"), indent=0, ensure_ascii=False, sort_keys=True)
gun = {}; commons = {}; folder = ""
for l in open(os.path.join(dsp.ROOT, "source/audio/guns.txt")):
    if "|" in l and not l.startswith("#"): folder, files = [x.strip() for x in l.split("|")]; gun.update({f: folder for f in files.split()})
for l in open(os.path.join(dsp.ROOT, "source/audio/commons.txt")): n = l.strip().rsplit("/", 1)[1]; commons[os.path.splitext(__import__("urllib.parse").parse.unquote(n))[0]] = n
PD = {"Clickick_switch": "stephan", "Dipswitch_on_off": "stephan", "Metal_rotary_knob": "stephan", "Door_handle_creaking": "stephan", "Open_metallic_door": "hc", "Hydraulic_elevator_ride": "stephan", "Elevator_ride": "stephan", "Rain_against_the_window": "cori", "Table_ventilator": "stephan"}
def paths(s): return "; ".join(sorted({"game/assets/audio/%s_*.%s" % (n, built[n]["ext"]) for n in use[s]}))
MOD = "cut, resampled to 48 kHz, filtered, layered and level-matched by source/audio/build_*.py"; out = []; unknown = []; by = []
for s in sorted(use):
    if s in gun: out.append(dict(name=f"The Free Firearm Sound Library, {gun[s]}/{s}.wav", creator="Ben Jaszczak, Brian Nelson, Kevin Heras, Matthew Nanney", source_url="https://github.com/buddingmonkey/FreeFirearmsSFXLibrary/tree/beb2f4041f3d6740fa0aeaf0e71159bd65a78c1b", license="CC0 1.0", attribution="", modifications=MOD, project_path=paths(s)))
    elif s in PD: out.append(dict(name=s.replace("_", " "), creator=PD[s] + " (PDSounds)", source_url="https://commons.wikimedia.org/wiki/File:" + commons[s], license="Public domain", attribution="", modifications=MOD, project_path=paths(s)))
    elif s in meta:
        m = meta[s]; lic = m["license"]; cc0 = "zero" in lic; e = dict(name=m["title"], creator=m["uploader"], source_url=f"https://freesound.org/s/{s}/", license="CC0 1.0" if cc0 else "CC-BY-3.0", license_url=lic, attribution="" if cc0 else f"\"{m['title']}\" by {m['uploader']} (https://freesound.org/s/{s}/), CC BY 3.0", modifications=MOD, project_path=paths(s), via="FSD50K, Zenodo record 4060432"); out.append(e)
        if not cc0: by.append(s)
    else: unknown.append(s)
own = sorted(n for n, v in built.items() if not v["src"]); out.append(dict(name="Synthesised sounds", creator="DEAD ANGLE", source_url="source/audio", license="made for this project", attribution="", modifications="", project_path="; ".join("game/assets/audio/%s_*.%s" % (n, built[n]["ext"]) for n in own)))
json.dump(out, open(os.path.join(dsp.ROOT, "docs/assets/audio.json"), "w"), indent=1, ensure_ascii=False); print(len(out) - 1, "third-party recordings,", len(by), "need attribution:", by, "| without record:", unknown, "| synthesised:", len(own))
