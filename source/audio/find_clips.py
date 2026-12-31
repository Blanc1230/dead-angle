"""Search the FSD50K clip metadata (title, tags, labels, licence). Usage: find_clips.py ALL.json SPLIT_INDEX.json 'regex' [label=Label] [n=40]"""
import json, re, sys
d = json.load(open(sys.argv[1])); ix = json.load(open(sys.argv[2]))["files"]
rx = re.compile(sys.argv[3], re.I); opt = dict(a.split("=", 1) for a in sys.argv[4:]); n = int(opt.get("n", 40)); rows = []
for i, c in d.items():
    lic = c["license"]
    kind = "CC0" if "zero" in lic or "publicdomain" in lic else ("BY" if "/by/" in lic else None)
    if kind is None or i not in ix: continue
    if "label" in opt and opt["label"] not in c["labels"].split(","): continue
    if not rx.search(c["title"] + " " + " ".join(c["tags"]) + (" " + c["description"] if "deep" in opt else "")): continue
    rows.append((kind != "CC0", i, kind, c["uploader"], c["title"][:60], ix[i][4] // 88200, c["labels"][:60], re.sub(r"\s+", " ", c["description"])[:int(opt.get("d", 90))]))
for r in sorted(rows)[:n]: print("|".join(str(x) for x in r[1:]))
print(len(rows), "matches")
