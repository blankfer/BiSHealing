--[[ BiSHealing :: Tempo.lua (NS.TE) - WHO GETS HIT NEXT, AND WHEN TO PRESS (30 Dec 2026).

  Arn, after Onyxia: "it could show her face with a fireball that way I know oh my God, this guy is about to get hit"; "what cadence
  they're swinging ... we look at the cast speed of my heel, and we overlay it as a like a green little time"; its place: "squeeze this
  tempo bar under the manna bar, that way it's in between the manna bar and the tank up top". Picks of
  https://claude.ai/artifact/Db5wvmdmFHMJaktGXvtMcR: the face on the health, the swing by the mana, a green line. Switches:

    tempo     one line between your mana and the boxes. It fills up to the boss's next blow; press your heal as it reaches the green
              line and the heal lands just after. A spell the boss aims at somebody takes the line over while it is cast and flies.
    incoming  the boss's face and the spell on the health of whoever it is for.

  WHOM: threat. It stays plain in a raid's boss fight (probe, 29 Dec: 21 of 22 people), the boss's target does not. No boss1 in
  Onyxia: the boss is found through what people have targeted.
  A SPELL NEEDS NO LEARNING. The game hands us an object for the boss's cast. Its seconds left go into a bar unread, so a bar with a
  scale of SECONDS shows it right, and the line stands where your own heal's seconds are. Learned per boss, only to be nicer: how
  long it flies after the cast, and whether it hits the one it was for at all (a roar does not: no face after a few of those).
  A SWING IS HEARD. UNIT_COMBAT says plainly that somebody was hit, dodged or parried, not by whom. The middle of the last gaps is
  the guess, and it is marked right or wrong each time; the green line stands only while most of the last guesses were right. On
  Arn's own log of 29 Dec that is 80 of 100, and silence with whelps on the tank. It never guesses out loud.
  Plain frames, built at the layout; it runs in a fight only. ASK "HIDDEN?" FIRST, everywhere. ]]
local _, NS = ...
local TE = { d = {}, score = {}, melee = {}, said = {} }
NS.TE = TE
local RD, RU, EN, WH = NS.RD, NS.RU, NS.EN, NS.WH

TE.LOOK = 0.1                                            -- who, and does it cast: so often
TE.NEAR = 0.3                                            -- a guess this close was right
TE.KEEP, TE.SURE, TE.LEAST = 8, 0.7, 4                   -- of the last 8 guesses 7 in 10, and at least 4 of them made
TE.GAPS = 7
TE.PAUSE = 4.6                                           -- longer without a blow: it did something else, no gap
TE.AFTER = 0.1                                           -- your heal lands this long behind the blow
TE.WINDOW = 0.45                                         -- how long pressing is still good
TE.SCALE, TE.FLY = 4, 0.5                                -- a cast never seen before: the bar holds 4 s, and it flies half a second
TE.FLYMAX = 2.5                                          -- no hit by then: it was for nobody
TE.KNOW, TE.AIMED = 4, 0.4                               -- seen so often, and it hits its person less than this: no face
TE.BOSSES = 60
TE.RED, TE.DULL = { 0.541, 0.196, 0.188 }, { 0.30, 0.17, 0.17 }     -- art
TE.BACK, TE.GO = { 0.141, 0.078, 0.086 }, { 0.180, 0.902, 0.659 }   -- art
TE.AMBER = { 1.00, 0.69, 0.24 }                                     -- art

local function hidden(v) return NS.Secret and NS.Secret(v) or false end
local function plain(v) if hidden(v) or v == nil then return nil end return v end
local function num(v) v = plain(v) return type(v) == "number" and v == v and v or nil end
local function ask(f, ...) if not f then return nil end local ok, v = pcall(f, ...) if ok then return plain(v) end end
local function fight() return InCombatLockdown and InCombatLockdown() and true or false end

-- ------------------------------------------------------------------ the switches
local at
for i, s in ipairs(RD.SW) do if s.key == "bosstimes" then at = i end end
for i, s in ipairs({
    { key = "tempo", name = "The boss's next blow", tip = "In dungeons and raids: a line between your mana and the boxes fills up to the boss's next blow. Press your heal at the green line and it lands right after." },
    { key = "incoming", name = "Boss's face on who is next", tip = "While a boss casts at somebody: its face and the spell on their health." },
}) do
    s.group, s.layout = "BOSS", true
    table.insert(RD.SW, (at or #RD.SW) + i, s)
end
local MINE = { tempo = true, incoming = true }
local listed = RD.SwInList
function RD.SwInList(s) if MINE[s.key] and RU.old then return false end return listed(s) end                  -- (the new deck's)

--- Is this a place for it?
function TE.Here()
    if not (RU.On() and RD.On and RD.On()) then return false end
    if not (RD.Sw("tempo") or RD.Sw("incoming")) then return false end
    local ok, _, kind = pcall(IsInInstance)
    kind = ok and plain(kind) or nil
    return kind == "party" or kind == "raid"
end
--- Which click your heal is on: saved `radar.tempoclick`, nil = left.
function TE.Click()
    local d = NS.DB and NS.DB()
    local k = type(d) == "table" and type(d.radar) == "table" and d.radar.tempoclick
    for _, s in ipairs(NS.FM and NS.FM.SLOTS or {}) do if s.key == k then return k end end
    return "left"
end
function TE.SetClick(k)
    local d = NS.DB()
    d.radar = d.radar or {}
    d.radar.tempoclick = k ~= "left" and k or nil
    TE.heal, TE.healAt = nil, nil
    return TE.Click()
end

-- ------------------------------------------------------------------ your heal's seconds

--- The book's seconds for a spell of that rank (no rank = your highest), nil while the game hides them. A low rank is often faster:
--- the bare name would answer for the highest.
function TE.BookSecs(name, rank)
    local FM = NS.FM
    local ids = FM.BookIds and FM.BookIds(name) or {}
    local id = ids[#ids] or name
    if rank then for _, v in ipairs(ids) do if FM.RankOf(v) == rank then id = v break end end end
    if not (C_Spell and C_Spell.GetSpellInfo) then return nil end
    local ok, info = pcall(C_Spell.GetSpellInfo, id)
    local ms = ok and type(info) == "table" and num(info.castTime) or nil
    return ms and ms / 1000
end
--- What that click casts and how long it takes with your lag, or nil (nothing there, a ping, a macro, not known).
function TE.Heal()
    local FM = NS.FM
    local cast = FM and FM.Get and FM.Get("", TE.Click())
    if type(cast) ~= "string" or (FM.PingOf and FM.PingOf(cast)) or (FM.MacroOf and FM.MacroOf(cast)) then return nil end
    local name, rank = FM.Split(cast)
    if not name then return nil end
    local secs = TE.BookSecs(name, rank)
    if secs then TE.said[cast] = secs else secs = TE.said[cast] or FM.CastSecs(name) end      -- (hidden in a fight: what it was before)
    return secs and secs + EN.Lag() or nil, name
end
--- Where the green line stands, 0 to 1 of the bar: `all` seconds long, the blow at its end. A heal longer than one swing is for a
--- later one: the same place, a swing earlier. nil = no line. (`once` = a spell, there is no other after it.)
function TE.Mark(all, heal, once)
    if not (all and heal) or all <= 0 then return nil end
    local press = all + TE.AFTER - heal
    if once then return math.max(0, math.min(1, press / all)) end
    return (press % all) / all
end

-- ------------------------------------------------------------------ the rhythm

function TE.Forget(all)
    TE.d, TE.last = {}, nil
    if all then TE.score, TE.gap, TE.sure = {}, nil, false end
end
function TE.Middle()
    local n = #TE.d
    if n < 3 then return nil end
    local s = {}
    for i = math.max(1, n - TE.GAPS + 1), n do s[#s + 1] = TE.d[i] end
    table.sort(s)
    local m = #s
    return m % 2 == 1 and s[(m + 1) / 2] or (s[m / 2] + s[m / 2 + 1]) / 2
end
--- A blow of a weapon on whoever has the boss. Answers the gap to the next one, and whether we trust it.
function TE.Blow(now)
    local gap = TE.last and now - TE.last
    if gap and gap < 0.05 then return TE.gap, TE.sure end
    if gap and gap <= TE.PAUSE and not TE.spoke then
        if TE.gap then
            table.insert(TE.score, math.abs(TE.gap - gap) <= TE.NEAR and 1 or 0)
            if #TE.score > TE.KEEP then table.remove(TE.score, 1) end
        end
        TE.d[#TE.d + 1] = gap
        if #TE.d > TE.GAPS then table.remove(TE.d, 1) end
    end
    TE.last, TE.spoke = now, false
    TE.gap = TE.Middle()
    local good = 0
    for _, v in ipairs(TE.score) do good = good + v end
    TE.sure = TE.gap ~= nil and #TE.score >= TE.LEAST and good / #TE.score >= TE.SURE
    return TE.gap, TE.sure
end

-- ------------------------------------------------------------------ what it knows of this boss's spells

--- { n, hit, fly, secs } for the one with the boss on them ("tank") or for anybody else ("far"). `make` = a new one.
function TE.Book(kind, make)
    local d = NS.DB and NS.DB()
    local id = TE.boss
    if not id then TE.now = TE.now or {} d, id = { tempo = TE.now }, 0 end
    if type(d) ~= "table" then return nil end
    d.tempo = type(d.tempo) == "table" and d.tempo or {}
    if not d.tempo[id] then
        if not make then return nil end
        local n = 0
        for _ in pairs(d.tempo) do n = n + 1 end
        if n >= TE.BOSSES then return nil end
        d.tempo[id] = {}
    end
    local b = d.tempo[id]
    if not b[kind] and make then b[kind] = { n = 0, hit = 0 } end
    return b[kind]
end
--- One more seen: how long the cast was, how long it flew (nil = it hit nobody it was for).
function TE.Learn(kind, secs, fly)
    local b = TE.Book(kind, true)
    if not b then return end
    if b.n >= 40 then b.n, b.hit = b.n / 2, b.hit / 2 end
    b.n = b.n + 1
    if secs then b.secs = math.floor((b.secs and b.secs * 0.7 + secs * 0.3 or secs) * 100 + 0.5) / 100 end
    if fly then b.hit, b.fly = b.hit + 1, math.floor((b.fly and b.fly * 0.7 + fly * 0.3 or fly) * 100 + 0.5) / 100 end
end
--- Does a spell for this one hit them? Not known yet = we say yes.
function TE.Hits(kind)
    local b = TE.Book(kind)
    return not b or b.n < TE.KNOW or b.hit / b.n >= TE.AIMED
end

-- ------------------------------------------------------------------ who

local function boss(tok) return ask(UnitExists, tok) == true and ask(UnitCanAttack, "player", tok) == true end
local pets = {}
local function crew(sp)
    local u = sp.ru and not sp.pair and sp.unit
    if not u then return nil end
    if pets[u] == nil then pets[u] = u:find("pet", 1, true) ~= nil end
    return not pets[u] and u or nil
end
local function has(unit, tok) local v = num(ask(UnitThreatSituation, unit, tok)) return v ~= nil and v >= 2 end
--- A name to ask the boss by: its own, your target, else whoever of us has it targeted. Without one the game calls a boss: your target, else the target of
--- somebody of us that is ON them. (30 Dec 2026, five bosses in Gnomeregan: no boss1 and nobody's target answered UnitIsBossMob; a healer has no target.)
function TE.Boss()
    local old = TE.tok
    if old and boss(old) and (old == "boss1" or ask(UnitIsBossMob, old) == true) then return old end
    TE.tok = nil
    if boss("boss1") then TE.tok = "boss1" return "boss1" end
    for _, t in ipairs({ "target", "focus" }) do if boss(t) and ask(UnitIsBossMob, t) == true then TE.tok = t return t end end
    local now = GetTime()
    if not TE.walked or now - TE.walked >= 0.5 then
        TE.walked, TE.onUs = now, nil
        for _, sp in ipairs(RD.spokes or {}) do
            local t = crew(sp) and sp.tok
            if t and boss(t) then
                if ask(UnitIsBossMob, t) == true then TE.tok = t return t end
                if not TE.onUs and has(sp.unit, t) then TE.onUs = t end
            end
        end
    end
    if boss("target") then return "target" end
    return TE.onUs and boss(TE.onUs) and TE.onUs or nil
end
--- The box of whoever it is on, by threat; nil = nobody, or the game does not say.
function TE.Holder(tok)
    local sp = TE.sp
    if sp and crew(sp) == TE.who and TE.who and has(TE.who, tok) then return sp end
    for _, s in ipairs(RD.spokes or {}) do
        local u = crew(s)
        if u and u ~= TE.who and has(u, tok) then return s end
    end
    return nil
end

-- ------------------------------------------------------------------ the line under your mana

function TE.High(M) return M.name + 4, M.gap end
local stripAt = RU.StripAt
function RU.StripAt(M)
    local l, t, r, b, h = stripAt(M)
    if not (l and TE.stands) then return l, t, r, b, h end
    local high, gap = TE.High(M)
    return l, t - high - gap, r, b - high - gap, h
end
local function flat(host, layer, c, a)
    local t = host:CreateTexture(nil, layer)
    t:SetColorTexture(c[1], c[2], c[3], a or 1)
    return t
end
--- A bar that runs from left to right while the seconds LEFT are handed to it, hidden or not: the dark cover on its right shrinks.
local function runs(parent)
    local b = CreateFrame("Frame", nil, parent)
    b:EnableMouse(false)
    b.fill = flat(b, "BACKGROUND", TE.RED)
    b.fill:SetAllPoints(b)
    b.cover = CreateFrame("StatusBar", nil, b)
    b.cover:EnableMouse(false)
    b.cover:SetAllPoints(b)
    b.cover:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    b.cover:SetStatusBarColor(TE.BACK[1], TE.BACK[2], TE.BACK[3], 1)
    if b.cover.SetReverseFill then b.cover:SetReverseFill(true) end
    b.cover:SetMinMaxValues(0, 1)
    b.cover:SetValue(1)
    return b
end
function TE.Lay()
    local M, b = RU.sizes, TE.bar
    if fight() then return end
    if not (TE.stands and M and RU.at) then if b then b:Hide() end return end
    if not b then
        b = runs(RD.conLayer or RD.frame)
        b.top = CreateFrame("Frame", nil, b)
        b.top:EnableMouse(false)
        b.top:SetAllPoints(b)
        if b.top.SetClipsChildren then b.top:SetClipsChildren(true) end
        b.zone = flat(b.top, "ARTWORK", TE.GO, 0.28)
        b.mark = flat(b.top, "OVERLAY", TE.GO)
        b.word = b.top:CreateFontString(nil, "OVERLAY")
        b.word:SetFont(RU.FONT, 11, "")
        b.word:SetJustifyH("LEFT")
        if b.word.SetWordWrap then b.word:SetWordWrap(false) end
        TE.bar = b
    end
    local l, _, r, foot = stripAt(M)
    local high = TE.High(M)
    RU.Put(b, M, l, foot - high, r, foot)
    b.w, b.h = (r - l) * M.u, high * M.u
    local lvl = (RD.conLayer or RD.frame):GetFrameLevel()
    if type(lvl) == "number" then b:SetFrameLevel(lvl + 2) b.cover:SetFrameLevel(lvl + 3) b.top:SetFrameLevel(lvl + 4) end
    RU.Letters(b.word, M, math.min(M.name, high - 2))
    b.word:ClearAllPoints()
    b.word:SetPoint("LEFT", b.top, "LEFT", 5 * M.u, 0)
    b.sig = nil
    b:Show()
    TE.Idle()
end
local strip, away = RU.Strip, RU.StripOff
function RU.Strip(...)
    TE.stands = TE.Here() and RD.Sw("tempo") and not (WH and WH.Here() and RD.Sw("foetop")) and true or false      -- (first: the strip asks)
    local r = strip(...)
    TE.Lay()
    return r
end
function RU.StripOff(...) TE.stands = false if TE.bar then TE.bar:Hide() end TE.Unface() return away(...) end

--- Its words, colour and line; the same again does nothing. `mark` = 0 to 1, or nil for no line.
function TE.Dress(word, all, mark, loud)
    local b, M = TE.bar, RU.sizes
    if not (b and M and TE.stands) then return false end
    local veil = hidden(word)
    local sig = not veil and ("%s|%.2f|%.3f|%s"):format(word or "", all or 0, mark or -1, tostring(loud)) or nil
    if sig and sig == b.sig then return false end
    b.sig = sig
    pcall(b.word.SetText, b.word, word or "")
    local c = loud and RU.INK or RU.SOFT
    b.word:SetTextColor(c[1], c[2], c[3], 1)
    c = loud and TE.RED or TE.DULL
    b.fill:SetColorTexture(c[1], c[2], c[3], 1)
    b.mark:SetShown(mark ~= nil)
    b.zone:SetShown(mark ~= nil)
    if mark then
        local thick = 3 * M.u
        local x = math.min(b.w - thick, mark * b.w)
        b.mark:ClearAllPoints()
        b.mark:SetPoint("TOPLEFT", b.top, "TOPLEFT", x, 0)
        b.mark:SetSize(thick, b.h)
        b.zone:ClearAllPoints()
        b.zone:SetPoint("TOPLEFT", b.top, "TOPLEFT", x, 0)
        b.zone:SetSize(math.max(thick, math.min(b.w - x, b.w * TE.WINDOW / math.max(0.1, all or 1))), b.h)
    end
    return true
end
function TE.Idle()
    local b = TE.bar
    if not b then return end
    b.cover:SetMinMaxValues(0, 1)
    b.cover:SetValue(1)
    TE.Dress("Boss's next hit", 0, nil, false)
end

-- ------------------------------------------------------------------ the face on the health

function TE.Face(sp, tok)
    local c, M, f = sp and sp.ru, RU.sizes, TE.face
    if not (c and M and tok and RD.Sw("incoming")) then return TE.Unface() end
    if not f then
        f = CreateFrame("Frame", nil, RD.conLayer or RD.frame)
        f:EnableMouse(false)
        f.bg = flat(f, "BACKGROUND", RU.GROUND)
        f.bg:SetAllPoints(f)
        f.head, f.pic = f:CreateTexture(nil, "ARTWORK"), f:CreateTexture(nil, "ARTWORK")
        f.head:SetTexCoord(0.12, 0.88, 0.12, 0.88)
        f.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.run = CreateFrame("StatusBar", nil, f)
        f.run:EnableMouse(false)
        f.run:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        f.run:SetStatusBarColor(TE.AMBER[1], TE.AMBER[2], TE.AMBER[3], 1)
        TE.face = f
    end
    if f.sp ~= sp or f.high ~= c.high or f.w ~= c.w then
        f.sp, f.high, f.w = sp, c.high, c.w
        local s = math.max(10, math.min(22, c.high - M.tag - 3))
        local wide = 2 * s + 1
        -- beside your heals over time, never on the right third: the missing health is read there
        local x = math.max(2, math.min(math.floor(c.w * 0.3), math.floor(c.w * 2 / 3) - wide))
        RU.Put(f, M, c.l + x, c.life - s - 3, c.l + x + wide, c.life - 1)
        local u = M.u
        f.head:ClearAllPoints() f.head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0) f.head:SetSize(s * u, s * u)
        f.pic:ClearAllPoints() f.pic:SetPoint("TOPLEFT", f, "TOPLEFT", (s + 1) * u, 0) f.pic:SetSize(s * u, s * u)
        f.run:ClearAllPoints() f.run:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0) f.run:SetSize(wide * u, 2 * u)
        local lvl = sp.heal:GetFrameLevel()
        if type(lvl) == "number" then f:SetFrameLevel(lvl + 7) f.run:SetFrameLevel(lvl + 8) end
    end
    if f.cast ~= TE.cast then                                  -- (its face and the spell: once a cast, both handed on unread)
        f.cast = TE.cast
        if SetPortraitTexture then pcall(SetPortraitTexture, f.head, tok) end
        local ok, _, _, tex = pcall(UnitCastingInfo, tok)
        f.pic:SetTexture(nil)
        if ok and type(tex) ~= "nil" then pcall(f.pic.SetTexture, f.pic, tex) end
    end
    f:Show()
    return true
end
function TE.Unface()
    local f = TE.face
    if f and f.sp then f.sp, f.cast = nil, nil f:Hide() end
    return false
end

-- ------------------------------------------------------------------ a fight

--- The boss began to cast (we see it at the next look). For whom may still change: it follows.
function TE.Begin(tok, dur, now)
    local kind = TE.who and TE.melee[TE.who] and now - TE.melee[TE.who] < 10 and "tank" or "far"
    local b = TE.Book(kind)
    local c = { at = now, tok = tok, dur = dur, kind = kind, secs = b and b.secs or TE.SCALE, fly = b and b.fly or TE.FLY }
    TE.cast, TE.spoke = c, true
    TE.Scale(c)
    return c
end
function TE.Scale(c)
    local ok, name = pcall(UnitCastingInfo, c.tok)
    if not ok or type(name) == "nil" then name = "Casting" end
    local all = c.secs + c.fly
    if TE.bar then
        TE.bar.sig = nil
        pcall(TE.bar.cover.SetMinMaxValues, TE.bar.cover, -c.fly, c.secs)
        TE.Dress(name, all, TE.Hits(c.kind) and TE.Mark(all, TE.heal, true) or nil, true)
    end
end
--- It landed on the one it was for (`now`), or on nobody (nil).
function TE.Land(now)
    local c = TE.cast
    if not c then return end
    TE.Learn(c.kind, c.stop and c.stop - c.at, now and c.stop and math.max(0, now - c.stop) or nil)
    TE.cast = nil
    TE.Unface()
    TE.swinging = nil
end
function TE.Look(now)
    if not TE.healAt or now - TE.healAt >= 1 then TE.heal, TE.healAt = TE.Heal(), now end
    local tok = TE.Boss()
    local sp = tok and TE.Holder(tok) or nil
    local who = sp and crew(sp) or nil
    if who ~= TE.who then
        TE.who, TE.sp = who, sp
        TE.Forget()
    elseif sp then TE.sp = sp end
    local dur
    if tok and UnitCastingDuration then local ok, v = pcall(UnitCastingDuration, tok) if ok and type(v) ~= "nil" then dur = v end end
    local c = TE.cast
    if c and c.stop and (dur or now - c.stop > TE.FLYMAX) then TE.Land() c = nil end      -- (the next one, or it hit nobody)
    if dur then
        if c then c.dur = dur else c = TE.Begin(tok, dur, now) end
        c.sp = sp
    elseif c and not c.stop then c.stop = now end
    if c and c.sp and TE.Hits(c.kind) then
        if TE.Face(c.sp, c.tok) and TE.face.scaled ~= c then
            TE.face.scaled = c
            pcall(TE.face.run.SetMinMaxValues, TE.face.run, -c.fly, c.secs)
        end
    else TE.Unface() end
end
local function secsLeft(d) return d:GetRemainingDuration() end
--- Every frame, a fight only: the seconds left, straight into the bars.
function TE.Paint(now)
    local c, b = TE.cast, TE.stands and TE.bar
    if c then
        local ok, left
        if c.stop then ok, left = true, c.stop - now else ok, left = pcall(secsLeft, c.dur) end
        if not ok or type(left) == "nil" then return end
        if b then pcall(b.cover.SetValue, b.cover, left) end
        if TE.face and TE.face.sp then pcall(TE.face.run.SetValue, TE.face.run, left) end
        return
    end
    if not b then return end
    local gap, gone = TE.gap, TE.last and now - TE.last
    if not (gap and gone) or gone > 2 * gap then
        if TE.swinging ~= false then TE.swinging = false TE.Idle() end
        return
    end
    if TE.swinging ~= TE.last then
        TE.swinging = TE.last
        b.cover:SetMinMaxValues(0, gap)
        TE.Dress(TE.sure and "Next hit" or "Listening", gap, TE.sure and TE.Mark(gap, TE.heal) or nil, TE.sure)
    end
    b.cover:SetValue(math.max(0, gap - gone))
end
--- Somebody of ours was hit, or was not: only the one it is on counts.
function TE.Heard(unit, action, school, now)
    if hidden(unit) or hidden(action) or hidden(school) or type(school) ~= "number" or action == "HEAL" then return false end
    local c = TE.cast
    if school > 1 then
        if c and c.stop and c.sp and unit == c.sp.unit then TE.Land(now) return "landed" end
        return false
    end
    if unit ~= TE.who then return false end
    TE.melee[unit] = now
    TE.Blow(now)
    return "blow"
end

local drive = CreateFrame("Frame")
TE.drive = drive
drive:Hide()
drive.acc = 0
drive:SetScript("OnUpdate", function(self, dt)                 -- cost: a fight in a dungeon or a raid only
    local now = GetTime()
    self.acc = self.acc + (dt or 0)
    if self.acc >= TE.LOOK then self.acc = 0 TE.Look(now) end
    TE.Paint(now)
end)
local ev = CreateFrame("Frame")
TE.ev = ev
function TE.Go()
    if drive:IsShown() or not TE.Here() then return false end
    TE.Forget(true)
    TE.cast, TE.who, TE.sp, TE.tok, TE.walked, TE.healAt, TE.swinging, TE.melee, TE.now = nil, nil, nil, nil, nil, nil, nil, {}, nil
    pcall(ev.RegisterEvent, ev, "UNIT_COMBAT")
    drive.acc = TE.LOOK
    drive:Show()
    return true
end
function TE.Stop()
    pcall(ev.UnregisterEvent, ev, "UNIT_COMBAT")
    drive:Hide()
    TE.cast = nil
    TE.Unface()
    if TE.stands then TE.Idle() end
end
--- The line wants its room: the deck lays itself out again when the place or the switches say otherwise (after the fight).
function TE.Arm()
    if not TE.Here() then if drive:IsShown() then TE.Stop() end elseif fight() then TE.Go() end
    local want = TE.Here() and RD.Sw("tempo") and not (WH and WH.Here() and RD.Sw("foetop")) and true or false
    if want ~= (TE.stands or false) and WH then WH.Again() end
    return want
end
ev:SetScript("OnEvent", function(_, e, unit, action, _, _, school)
    if e == "UNIT_COMBAT" then TE.Heard(unit, action, school, GetTime())
    elseif e == "PLAYER_REGEN_DISABLED" then TE.Go()
    elseif e == "PLAYER_REGEN_ENABLED" then TE.Stop()
    elseif e == "ENCOUNTER_START" then TE.boss = num(unit) TE.Go()
    elseif e == "ENCOUNTER_END" then TE.boss = nil
    else TE.boss = nil TE.Arm() end
end)
for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do pcall(ev.RegisterEvent, ev, e) end
local look = RD.Apply
function RD.Apply(...) local r = look(...) TE.Arm() return r end
local apply = RD.SwApply
function RD.SwApply(...) local r = apply(...) TE.Arm() return r end
