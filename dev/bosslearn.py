"""BiS Healing: learns what each boss does and when, from combat logs, and writes BossBook.lua.

Arn, 27 Dec 2026: "can we make it learn mechanics we have not teached it?" Nobody types a mechanic in here. Read the logs
(.txt, .txt.gz), keep per boss pull what each enemy spell did and when, and give the addon only what PROVES itself: every
pull is predicted from the others with the same steps BossTimes.lua takes in the game, and a warning stays only when at
least RIGHT of what it would have said came true within NEAR seconds.

  python dev/bosslearn.py --pulls <pulls.json.gz> [--logs <file or folder> ...] [--out BossBook.lua] [--report]
  python dev/bosslearn.py --pulls <pulls.json.gz> --public --out BossBook.lua       (what the addon ships)
  python dev/bosslearn.py --selftest

TWO BOOKS (Arn, 27 Dec: "my raid log techers the app learns we hard code it for the public after we make sure the rule
works"). His own copy gets everything that holds against the other pulls, new after every raid night
(_bisdev/forever/boss-learn.ps1). `--public` keeps only a rule that also held on LATER nights: learned from the nights
before, tried on the nights after, right RIGHT of the time, at least MIN_SAID times. That book is committed and shipped.

`--pulls` is the memory: new pulls are added to it. No player's name or GUID goes into it or into the book.
"""
import sys, os, csv, json, gzip, re, glob, collections, statistics as st
from datetime import datetime

NEAR, RIGHT, LEAD = 3.0, 0.85, 5.0        # said "in 5 s": right when it lands within 3 s of that
MIN_PULLS, MIN_SAID, KEEP, LONG = 3, 4, 4, 20      # so many pulls, so many warnings to judge by, so many a boss, seconds
BURST, MISS, HALF = 1.0, 4.0, 0.5         # one burst; how late before "it did not come"; no sooner than half its pace
EVENTS = {"SPELL_DAMAGE", "RANGE_DAMAGE", "SPELL_PERIODIC_DAMAGE", "SPELL_AURA_APPLIED"}
SKIP = {"1604", "1308207"}                # Dazed, Fixate: nothing a healer waits for


def stamp(s):
    d, t = s.split(" ")[:2]
    mo, da, *y = d.split("/")
    h, m, x = re.split(r"[-+]", t)[0].split(":")
    return datetime(int(y[0]) if y else 2026, int(mo), int(da)).timestamp() + int(h) * 3600 + int(m) * 60 + float(x)


def row(b): return next(csv.reader([b]))


def num(v):
    try: return float(v)
    except (TypeError, ValueError): return 0.0


def read(path):
    """One log -> its boss pulls. People are numbers that mean nothing outside their pull."""
    out, cur = [], None
    op = gzip.open if path.endswith(".gz") else open
    with op(path, "rt", encoding="utf-8", errors="replace") as f:
        for line in f:
            i = line.find("  ")
            if i < 0: continue
            b = line[i + 2:].rstrip("\n")
            e = b.split(",", 1)[0]
            if e == "ENCOUNTER_START":
                p = row(b)
                cur = dict(id=int(p[1]), name=p[2], size=int(num(p[4])) if len(p) > 4 else 0, at=stamp(line[:i]), sp={}, hits=[])
                who, tank = {}, collections.Counter()
            elif e == "ENCOUNTER_END":
                if cur:
                    cur["len"] = round(stamp(line[:i]) - cur["at"], 1)
                    out.append(cur)
                cur = None
            elif cur and (e in EVENTS or e == "SWING_DAMAGE"):
                p = row(b)
                if len(p) < 10 or not p[1].startswith(("Creature", "Vehicle")) or not p[5].startswith("Player"): continue
                t = round(stamp(line[:i]) - cur["at"], 2)
                n = who.setdefault(p[5], len(who) + 1)
                if e == "SWING_DAMAGE":
                    tank[n] += 1
                    cur["hits"].append([t, 1, n])
                    continue
                if len(p) < 13: continue
                school = int(p[11], 16) if p[11].startswith("0x") else int(num(p[11]))
                s = cur["sp"].setdefault(p[9], dict(name=p[10], school=school, land=[], over=0))
                if e == "SPELL_AURA_APPLIED":
                    if p[12] != "DEBUFF": continue
                    share = 0
                else:
                    cur["hits"].append([t, school, n])
                    top = num(p[15]) if len(p) > 31 else 0
                    share = round(num(p[31]) / top, 3) if top > 100 else 0
                    if e == "SPELL_PERIODIC_DAMAGE":
                        s["over"] = round(s["over"] + share, 3)
                        continue
                main = tank.most_common(1)
                s["land"].append([t, n, share, int(bool(main) and main[0][0] == n)])
    return out


def same(a, b):          # one pull in two logs (another clock, a copy)
    d = abs(a["at"] - b["at"])
    return a["id"] == b["id"] and d < 86400 and min(d % 3600, 3600 - d % 3600) < 25 and abs(a["len"] - b["len"]) < 6


def worth(p): return (any(s["school"] for s in p["sp"].values()), len(p["hits"]))


def merge(pulls):
    out = []
    for p in sorted(pulls, key=lambda p: (p["id"], p["at"])):
        at = next((i for i in range(len(out) - 1, max(-1, len(out) - 12), -1) if same(out[i], p)), None)
        if at is None: out.append(p)
        elif worth(p) > worth(out[at]): out[at] = p
    return out


def times(s, gap=4.0):
    """When it landed: the first of each burst."""
    out, last = [], None
    for l in sorted(s["land"]):
        if last is None or l[0] - last > gap: out.append(l[0])
        last = l[0]
    return out


def bursts(p, school, many):
    """The moments `many` different people were hit by that school within BURST (what UNIT_COMBAT shows in the game)."""
    out, win = [], []
    for t, sc, n in sorted(p["hits"]):
        if sc != school: continue
        win = [w for w in win if t - w[0] <= BURST] + [(t, n)]
        if len({w[1] for w in win}) >= many:
            if not out or t - out[-1][1] > BURST: out.append([win[0][0], t])
            else: out[-1][1] = t
    return [b[0] for b in out]


def play(m, length, seen):
    """BossTimes.lua's own steps on one pull: the times it says "it lands at"."""
    said, due, last, i = [], m["first"], None, 0
    seen = list(seen)
    while True:
        nxt = seen[i] if i < len(seen) else None
        if due is None and nxt is None: break
        if nxt is not None and (due is None or nxt <= due + MISS):
            i += 1
            if last is not None and nxt - last < HALF * m["every"]: continue
            if last is None and due is not None and nxt < due - max(NEAR, HALF * due): continue
            if due is not None and nxt > due - LEAD: said.append(due)
            last, due = nxt, nxt + m["every"]
        else:
            if due > length - NEAR: break
            said.append(due)
            last = due
            due = due + m["every"] if m["clock"] and m["every"] else None
    return [t for t in said if t <= length - NEAR]


def judge(said, real):
    return sum(any(abs(t - r) <= NEAR for r in real) for t in said), len(said)


def fit(series):
    f = [s[0] for s in series if s]
    g = [b - a for s in series for a, b in zip(s, s[1:])]
    return (round(st.median(f), 1) if f else None), (round(st.median(g), 1) if g else None)


def learn_one(pulls, sid):
    has = [p for p in pulls if sid in p["sp"] and p["sp"][sid]["land"]]
    if len(has) < MIN_PULLS or len(has) < 0.6 * len(pulls): return None
    info = max((p["sp"][sid] for p in has), key=lambda s: s["school"])
    series = [times(p["sp"][sid]) if p in has else [] for p in pulls]
    people, hurt, tank, over = [], [], [], []
    for p in has:
        land = sorted(p["sp"][sid]["land"])
        if p["sp"][sid]["over"]: over.append(p["sp"][sid]["over"] / max(1, len(times(p["sp"][sid]))))
        for t in times(p["sp"][sid]):
            here = [l for l in land if 0 <= l[0] - t <= 3]
            people.append(len({l[1] for l in here}))
            hurt.append(sum(l[2] for l in here))
            tank.append(all(l[3] for l in here))
    size = st.median(max(p["size"], 1) for p in pulls)
    n = st.median(people)
    h = st.median([x for x in hurt if x] or [0]) + (st.median(over) if over else 0)      # the hit, and what it burns after
    m = dict(id=int(sid), name=info["name"], school=info["school"], n=n, hurt=round(h, 2),
             who="tank" if n <= 1.5 and sum(tank) >= 0.6 * len(tank) else "all" if n >= 0.6 * size else "some" if n >= 2 else "one")
    many = max(3, int(n * 0.5 + 0.5))
    best = None
    for clock in (True, False):
        for ears in ((False, True) if n >= 3 and info["school"] > 1 else (False,)):
            right = said = 0
            for i, p in enumerate(pulls):
                if ears and not any(x[1] == info["school"] for x in p["hits"]): continue      # a log without schools
                first, every = fit(series[:i] + series[i + 1:])
                if first is None or (every or 0) < 8: every = None
                if first is None or (every is None and (clock or ears)): continue
                q = dict(first=first, every=every, clock=clock)
                r, s = judge(play(q, p["len"], bursts(p, info["school"], many) if ears else []), series[i])
                right, said = right + r, said + s
            if said >= MIN_SAID and right >= RIGHT * said and (best is None or right > best[0]):
                best = (right, said, clock, many if ears else None)
    if not best: return None
    m["first"], m["every"] = fit(series)
    m["right"], m["said"], m["clock"], m["many"] = best
    if not (m["clock"] or m["many"]): m["every"] = None
    if (m["first"] or 0) < LEAD + 1 and not m["every"]: return None                 # (over before anybody could read it)
    m["series"] = series
    return m


def later(pulls, sid):
    """The proof for the public: what it learned up to a night, tried on the next nights. (right, said)"""
    night = lambda p: int((p["at"] - 6 * 3600) // 86400)
    right = said = 0
    for d in sorted({night(p) for p in pulls}):
        m = learn_one([p for p in pulls if night(p) < d], sid)
        if not m: continue
        for p in (p for p in pulls if night(p) == d):
            if m["many"] and not any(x[1] == m["school"] for x in p["hits"]): continue
            real = times(p["sp"][sid]) if sid in p["sp"] else []
            r, s = judge(play(m, p["len"], bursts(p, m["school"], m["many"]) if m["many"] else []), real)
            right, said = right + r, said + s
    return right, said


def matters(m, care):
    if str(m["id"]) in care: return 100
    if m["who"] == "tank": return m["hurt"] if m["hurt"] >= 0.30 else 0
    if m["n"] >= 3: return m["hurt"] + 0.2 * m["n"] if m["hurt"] >= 0.5 or m["n"] >= 4 else 0
    return m["hurt"] if m["hurt"] >= 0.45 else 0


def book(pulls, care, public=False):
    by, out = collections.defaultdict(list), {}
    for p in pulls:
        if p["len"] >= LONG: by[p["id"]].append(p)
    for eid, ps in sorted(by.items()):
        notes = sorted(int(k) for k in {k for p in ps for k in p["sp"]} & care)
        rows = []
        if len(ps) >= MIN_PULLS:
            for sid in {k for p in ps for k in p["sp"]} - SKIP:
                m = learn_one(ps, sid)
                if m and matters(m, care): rows.append(m)
        rows.sort(key=lambda m: (-matters(m, care), m["id"]))
        kept = []
        for m in rows:
            twin = any(k["name"] == m["name"] or (abs(k["first"] - m["first"]) < 2 and (k["every"] or 0) and abs((k["every"] or 0) - (m["every"] or 0)) < 1.5) for k in kept)
            if twin or len(kept) >= KEEP: continue
            m["later"] = later(ps, str(m["id"]))
            if public and not (m["later"][1] >= MIN_SAID and m["later"][0] >= RIGHT * m["later"][1]): continue
            kept.append(m)
        kept.sort(key=lambda m: m["first"])
        if kept or notes: out[eid] = dict(name=ps[0]["name"], pulls=len(ps), rows=kept, care=notes)
    return out


def known(folder):
    """The debuffs a healer must know about, off Debuffs.lua (don't cure, heals weaker, no heals, heal past)."""
    with open(os.path.join(folder, "Debuffs.lua"), encoding="utf-8") as f:
        return set(re.findall(r'\[(\d+)\] = \{ act = "(?:nodispel|reduce|noheal|past)"', f.read()))


def q(s): return '"' + s.replace("\\", "").replace('"', "'") + '"'


def lua(b, pulls):
    out = ["-- WRITTEN BY dev/bosslearn.py - do not edit. What each boss does and when, learned from combat logs, not typed in.",
           "-- first / every = seconds; clock = its pace holds by itself; school + many = the hits that set its clock again;",
           "-- right / said = how often it was right on pulls it had not learned from. care = debuffs to know about (Debuffs.lua).",
           "local _, NS = ...", "NS = NS or {}", "NS.BOSSBOOK = { pulls = %d, bosses = {" % len(pulls)]
    for eid, e in b.items():
        out.append("    [%d] = { name = %s, pulls = %d%s," % (eid, q(e["name"]), e["pulls"], ", care = { %s }" % ", ".join(map(str, e["care"])) if e["care"] else ""))
        for m in e["rows"]:
            x = ["id = %d" % m["id"], "name = " + q(m["name"]), "who = " + q(m["who"]), "first = %g" % m["first"]]
            if m["every"]: x.append("every = %g" % m["every"])
            if m["clock"] and m["every"]: x.append("clock = true")
            if m["many"]: x.append("school = %d, many = %d" % (m["school"], m["many"]))
            x.append("right = %d, said = %d" % (m["right"], m["said"]))
            out.append("        { %s }," % ", ".join(x))
        out.append("    },")
    return "\n".join(out + ["} }", ""])


def main(a):
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    def opt(k, many=False):
        if k not in a: return [] if many else None
        i = a.index(k) + 1
        j = i
        while j < len(a) and not a[j].startswith("--"): j += 1
        return a[i:j] if many else a[i]
    mem, pulls = opt("--pulls"), []
    if mem and os.path.exists(mem):
        with gzip.open(mem, "rt", encoding="utf-8") as f: pulls = json.load(f)
    files = []
    for l in opt("--logs", True):
        files += sorted(glob.glob(os.path.join(l, "*.txt")) + glob.glob(os.path.join(l, "*.txt.gz"))) if os.path.isdir(l) else [l]
    had = len(pulls)
    if len(files) > 1:
        from multiprocessing import Pool
        with Pool(min(6, len(files))) as pool: new = [p for r in pool.imap_unordered(read, files, 1) for p in r]
    else: new = [p for f in files for p in read(f)]
    pulls = merge(pulls + new)
    if mem and new:
        with gzip.open(mem + ".new", "wt", encoding="utf-8") as f: json.dump(pulls, f, separators=(",", ":"))
        os.replace(mem + ".new", mem)
    b = book(pulls, known(here), "--public" in a) if opt("--out") or "--report" in a else {}
    print("%d pulls (%d new), %d bosses, %d warnings" % (len(pulls), len(pulls) - had, len(b), sum(len(e["rows"]) for e in b.values())))
    if "--report" in a:
        for eid, e in b.items():
            print("%d %s, %d pulls%s" % (eid, e["name"], e["pulls"], ", care %s" % e["care"] if e["care"] else ""))
            for m in e["rows"]:
                print("   %-24s %-4s first %5.1f  every %-5s %-5s %-6s right %d of %d  later nights %d of %d  hurt %.2f" % (m["name"], m["who"], m["first"], m["every"] or "-",
                      "clock" if m["clock"] else "", "ears%d" % m["many"] if m["many"] else "", m["right"], m["said"], m["later"][0], m["later"][1], m["hurt"]))
    if opt("--out"):
        with open(opt("--out"), "w", encoding="utf-8", newline="\n") as f: f.write(lua(b, pulls))


def selftest():
    """A made-up boss: a wave every 20 s, one that comes when it likes, and a debuff with no pace of its own but its hits."""
    import random
    r = random.Random(7)
    pulls = []
    for k in range(8):
        hits, wave, wild, drift = [], [], [], []
        t = 12 + r.random()
        while t < 170:
            for n in range(1, 11): wave.append([round(t + n * .01, 2), n, .3, 0])
            t += 20 + r.uniform(-.3, .3)
        for t in sorted(r.uniform(5, 170) for _ in range(6)): wild += [[round(t, 2), n, .3, 0] for n in range(1, 11)]
        t = 9
        while t < 170:
            for n in range(1, 11): drift.append([round(t + n * .01, 2), n, .3, 0]) or hits.append([round(t + n * .01, 2), 32, n])
            t += 25 + r.choice((-2.4, 0, 2.4))
        sp = lambda name, school, land: dict(name=name, school=school, land=land, over=0)
        pulls.append(dict(id=1, name="Boss", size=10, at=k * 90000., len=175., hits=hits, sp={
            "10": sp("Wave", 4, wave), "11": sp("Whim", 8, wild), "12": sp("Drift", 32, drift)}))
    b = book(pulls, {"11"})[1]
    got = {m["id"]: m for m in b["rows"]}
    checks = [(10 in got and got[10]["clock"] and abs(got[10]["every"] - 20) < .3 and got[10]["who"] == "all", "the wave: its pace, on everyone"),
              (11 not in got, "what comes when it likes is never said"),
              (12 in got and got[12]["many"] == 5 and got[12]["right"] >= RIGHT * got[12]["said"], "the drifting one: heard, and set again by its hits"),
              (b["care"] == [11], "its known debuff is noted"),
              (len(merge(pulls + [dict(pulls[0], at=pulls[0]["at"] + 7205., len=174.)])) == 8, "one pull in two logs counts once"),
              ("Boss" in lua({1: b}, pulls) and "series" not in lua({1: b}, pulls), "the book is written"),
              (book(pulls[:2], set()).get(1) is None, "two pulls prove nothing"),
              (10 in {m["id"] for m in book(pulls, set(), True)[1]["rows"]}, "public: a rule that held on later nights"),
              (book([dict(p, at=k * 600.) for k, p in enumerate(pulls)], set(), True).get(1) is None, "public: one night alone is not enough")]
    line = '12/27/2026 19:00:0%d.000-8  '
    import tempfile
    d = tempfile.mkdtemp()
    f = os.path.join(d, "WoWCombatLog-1.txt")
    dmg = 'SPELL_DAMAGE,Creature-0-1,"Boss",0,0,Player-1-AA,"Somebody-Realm",0,0,77,"Slam",0x1,' + ",".join(["Player-1-AA", "0", "50", "200"] + ["0"] * 15 + ["100"] + ["0"] * 10)
    with open(f, "w", encoding="utf-8") as w:
        w.write("\n".join([line % 1 + 'ENCOUNTER_START,5,"Boss, the Big",1,5', line % 3 + dmg, line % 9 + 'ENCOUNTER_END,5,"Boss, the Big",1,5,0']))
    p = read(f)
    checks += [(len(p) == 1 and p[0]["name"] == "Boss, the Big" and p[0]["len"] == 8 and p[0]["sp"]["77"]["land"] == [[2.0, 1, 0.5, 0]], "a log line read: when, on whom (a number), half their health"),
               ("Somebody" not in json.dumps(p) and "Player-" not in json.dumps(p), "nobody's name is kept")]
    os.remove(f); os.rmdir(d)
    for ok, what in checks: print(("ok   " if ok else "!!   ") + what)
    return all(c[0] for c in checks)


if __name__ == "__main__":
    if "--selftest" in sys.argv: sys.exit(0 if selftest() else 1)
    main(sys.argv[1:])
