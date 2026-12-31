#!/usr/bin/env python3
"""How hard and how long the missions are for a careful average person (qa/bot/qa_human.gd): plays many missions and writes a table.

  python3 source/balance_table.py run --logs=DIR [--maps=residence,ward17,level38] [--modes=clearance,recovery,survival]
          [--difficulties=recruit,..] [--missions=8] [--first=1] [--par=2] [--skill=human] [--budget=200]
          Plays until every cell has its missions. One process holds one map, starts no mission after `budget` seconds and is over
          before 300 s, so that short runs of others are never kept waiting. Every log stays in DIR; what is there is not repeated.
  python3 source/balance_table.py show DIR [DIR ..]     table of these logs on the console
  python3 source/balance_table.py write DIR [DIR ..]    the same into docs/qa/results/balance.md and balance.json"""
import collections, json, math, os, re, subprocess, sys, threading, time
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); GD = os.path.join(ROOT, "tools/gd"); OUT = os.path.join(ROOT, "docs/qa/results")
LEVELS = ["recruit", "regular", "professional", "veteran", "realism"]; MAPS = ["residence", "ward17", "level38"]; MODES = ["clearance", "recovery", "survival"]
PART = dict(residence=20, ward17=12, level38=12)      # missions handed to one process
WANTED = dict(recruit=(85, 95), regular=(60, 75), professional=(35, 50), veteran=(20, 30), realism=(8, 15))

def play(folder, skill, m, wanted, budget):
    path = os.path.join(folder, f"{m}_{time.strftime('%H%M%S')}_{wanted[0].replace(':', '_')}.log")
    p = subprocess.run([GD, "headless", "-t", "298", "--", "--fixed-fps", "60", "--", "--qa=balance", f"--skill={skill}", f"--map={m}", f"--budget={budget}", "--list=" + ",".join(wanted)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    text = p.stdout; full = re.search(r"full log: (\S+)", text)
    if full and os.path.exists(full.group(1)): text = open(full.group(1), errors="replace").read() + text[-200:]
    open(path, "w").write(text); done = re.findall(r"^MISSION .*?: (won|DIED)", text, re.M); print(time.strftime("%H:%M"), os.path.basename(path), f"{done.count('won')}/{len(done)} won", "" if "QA_DONE" in text else "NOT FINISHED", flush=True)
    return len(re.findall(r"^BALANCE_ROW ", text, re.M))

def missing(folder, m, modes, levels, first, n):
    """Seeds that a cell still needs, dealt out in turns so that every cell grows at the same pace. A mission with a fault is replaced by the next seed."""
    cells, faults, bad = read([folder]); out = []
    for k in range(n * 3):
        for l in levels:
            for mode in modes:
                have = cells.get((m, mode, l), {}); lost = bad.get((m, mode, l), set()); seeds = [s for s in range(first, first + n + len(lost)) if s not in lost]
                if k < len(seeds) and seeds[k] not in have: out.append(f"{l}:{mode}:{seeds[k]}")
    return out

def read(folders):
    cells = collections.defaultdict(dict); faults = []; bad = collections.defaultdict(set)
    for d in folders:
        for f in sorted(os.listdir(d)):
            if not f.endswith(".log"): continue
            text = open(os.path.join(d, f), errors="replace").read()
            if "QA_DONE" not in text: faults.append(f + ": did not finish")
            for l in text.splitlines():
                if not l.startswith("BALANCE_ROW "): continue
                r = json.loads(l[12:]); key = (r["map"], r["mode"], r["difficulty"])
                if "fault" in r: bad[key].add(r["seed"]); faults.append(f"{r['map']} {r['mode']} {r['difficulty']} seed {r['seed']}: {r['fault'][:200]}")
                else: cells[key][r["seed"]] = r
    return cells, faults, bad

def span(k, n, z=1.28):
    if n == 0: return 0, 100
    p = k / n; d = 1 + z * z / n; c = (p + z * z / (2 * n)) / d; w = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d; return max(0, c - w) * 100, min(1, c + w) * 100
def mean(a): a = list(a); return sum(a) / len(a) if a else 0.0
def median(a): a = sorted(a); return a[len(a) // 2] if a else 0.0

def table(cells, faults, details):
    out = []
    for m in [x for x in MAPS if any(k[0] == x for k in cells)]:
        out += [f"## {m}", "", "| Difficulty | wanted | " + " | ".join(MODES) + " | all three |", "|---|---|" + "---|" * 4]
        for l in LEVELS:
            row = []; every = []
            for mode in MODES:
                r = list(cells.get((m, mode, l), {}).values()); every += r; won = [x for x in r if x["won"]]
                row.append(f"{100 * len(won) / len(r):.0f} % ({len(won)}/{len(r)}), {mean(x['s'] for x in won) / 60:.1f} min" if r else "")
            if not every: continue
            k = sum(x["won"] for x in every); lo, hi = span(k, len(every)); want = WANTED[l]; fits = lo <= want[1] and hi >= want[0]
            out.append(f"| {l} | {want[0]} to {want[1]} % | " + " | ".join(row) + f" | **{100 * k / len(every):.0f} %** ({k}/{len(every)}; {lo:.0f} to {hi:.0f}){'' if fits else ' outside'} |")
        out.append("")
    if details:
        out += ["## All maps together", "", "| Difficulty | wanted | won | length won / lost, minutes | accuracy | health lost when won | opponents down of all |", "|---|---|---|---|---|---|---|"]
        for l in LEVELS:
            r = [x for k, v in cells.items() if k[2] == l for x in v.values()]
            if not r: continue
            won = [x for x in r if x["won"]]; frac = lambda t: int(t.split("/")[0]) / max(int(t.split("/")[1]), 1); lo, hi = span(len(won), len(r))
            out.append(f"| {l} | {WANTED[l][0]} to {WANTED[l][1]} % | {100 * len(won) / len(r):.0f} % ({len(won)}/{len(r)}; {lo:.0f} to {hi:.0f}) | {mean(x['s'] for x in won) / 60:.1f} / {mean(x['s'] for x in r if not x['won']) / 60:.1f} | {100 * mean(frac(x['hits']) for x in r if x['hits'] != '0/0'):.0f} % | {mean(x['lost'] for x in won):.0f} | {100 * mean(frac(x['kills']) for x in r):.0f} % |")
        dead = [x["death"] for v in cells.values() for x in v.values() if not x["won"]]; falls = [f for v in cells.values() for x in v.values() for f in x.get("falls", [])]
        count = lambda a: ", ".join(f"{k} {n}" for k, n in collections.Counter(a).most_common())
        out += ["", f"What the opponent did who ended a mission: {count(x.get('state', '?') for x in dead)}. In view at that moment: {100 * mean(bool(x.get('seen')) for x in dead):.0f} %, distance {mean(x.get('metres', 0) for x in dead):.1f} m.",
                f"What opponents did when they fell ({len(falls)}): {count(f['state'] for f in falls)}. {100 * mean(f['moved'] > 8 for f in falls):.0f} % were more than 8 m from their post, distance of the shot {mean(f['metres'] for f in falls):.1f} m.", ""]
    if faults: out += [f"Faults: {len(faults)}", ""] + ["- " + f for f in faults] + [""]
    return "\n".join(out)

def main():
    if len(sys.argv) < 3: print(__doc__); return 2
    opt = {k: v for k, _, v in (a.lstrip("-").partition("=") for a in sys.argv[2:] if a.startswith("--"))}
    if sys.argv[1] == "run":
        folder = opt["logs"]; os.makedirs(folder, exist_ok=True); pick = lambda k, d: opt[k].split(",") if k in opt else d; budget = int(opt.get("budget", 200)); taken = set(); hold = threading.Lock(); failed = collections.Counter()
        def worker(_):
            while True:
                with hold:              # the map with the most work left
                    todo = {m: [x for x in missing(folder, m, pick("modes", MODES), pick("difficulties", LEVELS), int(opt.get("first", 1)), int(opt.get("missions", 8))) if (m, x) not in taken] for m in pick("maps", MAPS)}
                    m = max(todo, key=lambda k: len(todo[k])); part = todo[m][:PART[m]]
                    if not part: return
                    taken.update((m, x) for x in part)
                if play(folder, opt.get("skill", "human"), m, part, budget) == 0: failed[m] += 1
                if failed[m] > 2: print("three processes without a result, stopped"); return
                with hold: taken.difference_update((m, x) for x in part)
        with ThreadPoolExecutor(int(opt.get("par", 2))) as ex: list(ex.map(worker, range(int(opt.get("par", 2)))))
        print(table(*read([folder])[:2], True)); return 0
    folders = [a for a in sys.argv[2:] if not a.startswith("--")]; cells, faults, _ = read(folders); text = table(cells, faults, True); print(text)
    if sys.argv[1] == "write":
        total = sum(len(v) for v in cells.values())
        head = f"# Balance\n\n{time.strftime('%Y-%m-%d %H:%M')}: {total} missions played by the human profile (`game/qa/bot/qa_human.gd`), one attempt each, with changing weapons and devices.\nEach cell shows the share of won missions, won/played, and the mean length of a won mission. Behind the total of a row: the 80 % confidence interval; \"outside\" means that it does not touch the wanted range.\nThe profile sees only what is in the picture, hears with an error, reacts in 0.25 to 0.45 s, misses, hesitates and hides. It never reads a note, never gets lost and never stops to think, so a careful real person takes longer.\nRepeat: `python3 source/balance_table.py run --logs=<folder>`, then `write <folder>`.\n\n"
        open(os.path.join(OUT, "balance.md"), "w").write(head + text + "\n")
        json.dump([{"map": k[0], "mode": k[1], "difficulty": k[2], "missions": sorted(v.values(), key=lambda x: x["seed"])} for k, v in sorted(cells.items())], open(os.path.join(OUT, "balance.json"), "w"), indent=0)
    return 0
sys.exit(main())
