"""Writes AuraBook.lua (every buff and debuff the game shows, and which item leads to which) and SoundBook.lua (the clips) out of Forever's own
files on this PC. No download: BiSShell/dev/eyes reads the game's store.
    python dev/books.py [folder of BiSShell] [SoundKitConstants.lua]
Only whole numbers and our own words for the sounds go in: the names and pictures come from the game while it runs, in its own language.
Sections the game keeps locked stay locked: what is in them is missing here (an aura seen on somebody can still be dropped on the frame)."""
import os, re, struct, sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
SHELL = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "BiSShell")
KITS = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.environ.get("TEMP", "."), "uisrc", "soundkit.lua")
EYES = os.path.join(SHELL, "dev", "eyes")
sys.path.insert(0, EYES)
import casc, db2                                                                     # noqa: E402

store = casc.Store(cache_dir=os.path.join(EYES, "cache"))
T = dict(misc=1003144, effect=1140088, name=1990283, itemeffect=969941, itemx=3177687, kit=1237435)


def sections(b):
    p = 4 + (132 if b[:4] == b"WDC5" else 0)
    h = struct.unpack_from("<9I2H7I", b, p)
    p += 9 * 4 + 4 + 7 * 4
    return h[2], [struct.unpack_from("<Q8I", b, p + 40 * i) for i in range(h[17])]


def table(fid):
    """rows, and whose each row is (the spell of an effect, the item of an item's effect)"""
    b = store.read_fid(fid)
    rows, of = db2.rows(b), {}
    size, secs = sections(b)
    for key, off, n, strings, _, ids, rl, om, copies in secs:
        if key and not any(b[off:off + n * size]):
            continue
        end = off + n * size + strings
        idl = struct.unpack_from("<%dI" % (ids // 4), b, end) if ids else None
        at = end + ids + 8 * copies + 6 * om
        if rl and idl:
            for i in range(struct.unpack_from("<I", b, at)[0]):
                whose, row = struct.unpack_from("<II", b, at + 12 + 8 * i)
                of[idl[row]] = whose
        for k in range(copies):
            new, old = struct.unpack_from("<II", b, end + ids + 8 * k)
            if old in of:
                of.setdefault(new, of[old])
    return rows, of


misc, misc_of = table(T["misc"])
effect, effect_of = table(T["effect"])
known = set(table(T["name"])[0])
flags = {sp: misc[i][0][0] for i, sp in misc_of.items() if i in misc}
AURA = {6, 27, 35, 65, 119, 128, 129, 143}                                             # the effects that leave something on somebody
FOE = {6, 15, 16, 24, 28, 53, 54, 77, 93, 104, 108}                                     # whom it goes to: an enemy, those round one, those in front of you
auras, foes, triggers = set(), set(), defaultdict(list)
for i, sp in effect_of.items():
    r = effect[i]
    if r[3] in AURA:
        auras.add(sp)
        if r[28][0] in FOE or r[28][1] in FOE:
            foes.add(sp)
    if r[15] in known and r[15] > 1:
        triggers[sp].append(r[15])
def bad(sp):
    return sp in foes or bool(flags.get(sp, 0) & 0x04000000)


# 0x40 = always there by itself (a talent), 0x80 = the game never shows it, 0x04000000 = a debuff
seen = {sp for sp in auras if sp in known and not flags.get(sp, 0) & 0xC0}


def leads(sp, deep=0, been=()):
    if sp in seen:
        return sp
    if deep < 4 and sp not in been:
        for t in triggers.get(sp, ()):
            a = leads(t, deep + 1, been + (sp,))
            if a:
                return a


ie, _ = table(T["itemeffect"])
ix, ix_of = table(T["itemx"])
items = {}
for i, item in sorted(ix_of.items()):
    e = ie.get(ix[i][0])
    if not e or e[1] == 6:                                                             # (6 = it teaches a spell)
        continue
    a = leads(e[6])
    if a and not (e[1] == 0 and a == e[6]):                                            # (a use that gives its own buff: the game says so itself)
        items.setdefault(item, a)


def squeeze(ids):
    out, last = [], 0
    for i in ids:
        out.append("%d%s" % (i - last, "!" if bad(i) else ""))
        last = i
    return ",".join(out)


def lua(name, text):
    with open(os.path.join(HERE, "..", name), "w", encoding="utf8", newline="\r\n") as f:
        f.write(text)


def wrap(s, n=3000):
    """a long string in pieces: one line of 30,000 letters is no line"""
    out = []
    while s:
        k = s.rfind(",", 0, n) + 1 if len(s) > n else len(s)
        out.append('    "%s"' % s[:k])
        s = s[k:]
    return ",\n".join(out)


lua("AuraBook.lua", """-- BiSHealing :: AuraBook.lua - WRITTEN BY dev/books.py, not by hand. Every buff and debuff the game shows (%d), as the steps from one
-- spell number to the next ("!" = a debuff), and the items whose buff is not their own spell (%d: item, step to the next, its buff).
local _, NS = ...
NS = NS or {}
NS.AuraBook = { count = %d, steps = {
%s
}, items = {
%s
} }
""" % (len(seen), len(items), len(seen), wrap(squeeze(sorted(seen))),
       wrap(",".join("%d=%d" % kv for kv in sorted(items.items())))))

# ---------------------------------------------------------------- the clips
files = defaultdict(list)
for r in table(T["kit"])[0].values():
    files[r[0]].append(r[1])


def length(fid):
    try:
        b = store.read_fid(fid)
    except Exception:
        return None
    if b and b[:4] == b"OggS":
        i = b.find(b"\x01vorbis")
        return struct.unpack_from("<q", b, b.rfind(b"OggS") + 6)[0] / struct.unpack_from("<I", b, i + 12)[0] if i > 0 else None
    if b and (b[:3] == b"ID3" or b[0] == 0xFF):
        return len(b) * 8 / 128000.0


clips, taken, out = [], set(), []
for line in open(os.path.join(HERE, "clips.tsv"), encoding="utf8"):
    if line.strip() and not line.startswith("#"):
        cat, name, fid = line.rstrip("\n").split("\t")[:3]
        long = length(int(fid))
        if not long or long > 9 or int(fid) in taken:                                        # (the game stops a buff's sound after five)
            out.append((name, fid, long))
            continue
        taken.add(int(fid))
        clips.append((cat, name, int(fid), long))
SKIP = re.compile(r"SCROLL|LOOP|AMB_|GLUE|_STOP|CHARACTER_(SHEET|CREATE)|HOUSING|CATALOG|AZERITE|TORGHAST|SOULBIND|ANIMA|COVENANT|GARRISON|PET_BATTLE|TRANSMOG|WARFRONT|ISLAND|RUNECARV|PROFESSION|CHROMIE|PERKS|JOURNEYS|GM_CHAT")
SAME = set()
for line in open(KITS):
    m = re.match(r"\s*([A-Z0-9_]+) = (\d+)", line)
    if not m or SKIP.search(m[1]):
        continue
    for fid in files.get(int(m[2]), ())[:1]:
        long = length(fid)
        if long and 0.15 <= long <= 5 and fid not in taken:
            word = re.sub(r"^(UI|IG|GS|U|I)_|_?\d\d_(?=[A-Z])", "", m[1])
            word = re.sub(r"^(UI|IG)_", "", word).replace("_", " ").strip().lower()
            word = word[:1].upper() + word[1:]
            if word not in SAME and not re.match(r"^\d", word):
                SAME.add(word)
                taken.add(fid)
                clips.append(("The window", word, fid, long))
lua("SoundBook.lua", """-- BiSHealing :: SoundBook.lua - WRITTEN BY dev/books.py out of dev/clips.tsv and the game's own list, not by hand: %d clips that are in the
-- game already; on a buff the game stops each after five seconds. { shelf, name, file number, seconds }
local _, NS = ...
NS = NS or {}
NS.SoundBook = {
%s
}
""" % (len(clips), "\n".join('    { "%s", "%s", %d, %.1f },' % c for c in clips)))
print("auras", len(seen), "debuffs", sum(1 for i in seen if bad(i)), "items", len(items), "clips", len(clips), "left out", out)
