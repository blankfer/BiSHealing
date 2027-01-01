--[[ SPARKS (30 Dec 2026, NS.SX): what just hit you and what just healed, in numbers that land.
  Arn, 27 Dec: "I don't want to do a new add-on just for the scrolling combat text"; "I want to know what they do tell us, what the
  firehose says, and how we can sparkle it up". His picks of https://claude.ai/artifact/SkpuqtTxFFWp44XqneB2so: beside YOU each number
  lands hard, sprays its sparks and is gone ("pops"); on the frames the number stands for a second in the bar under that person ("row").

  THE ONE SOURCE is UNIT_COMBAT(unit, action, flag, amount, school): who, what and which school are plain, also in a raid fight; only the
  amount is hidden, and it is only ever handed on to a label (SetFormattedText) or a bar. Never compared, never added up.
  A STAR ON THE BIG ONES without knowing the number: a bar that is empty under your line and full over it, the star hangs on its end,
  and a window cuts it off while the bar is empty (Overheal.lua's way). A crit is said plainly.
  WHOSE HEAL IT WAS nobody tells. With five people every number shows. With more only yours: the cast that landed (PS.Landed,
  Chain Heal's path) names the person, the heal of that same moment is taken for it.
  NOBODY HEALED YET is counted, not read: hits since the last heal, both plain.

  LEAN: one event, a table look for whom it is about; somebody without a box costs nothing. The row fades by the client's own animation.
  The one OnUpdate runs only while a number stands beside you. Nothing takes a click. ]]
local _, NS = ...
local SX, RD, RU, PS = {}, NS.RD, NS.RU, NS.PS
NS.SX = SX

local function hidden(v) return NS.Secret and NS.Secret(v) or false end
local function plain(v) if v == nil or hidden(v) then return nil end return v end
local function fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function clock() return GetTime and GetTime() or 0 end

-- ------------------------------------------------------------------ the switches

-- THE FOUR THAT SHOW SOMETHING START OFF (1 Jan 2027, Arn: "turn sparks off by default", a player had them without asking). The rest only
-- says how they look, once they are on.
local at
for i, s in ipairs(RD.SW) do if s.key == "bump" then at = i end end
SX.SWITCHES = {
    { key = "sparks", off = true, name = "Numbers beside you", tip = "What hits you lands on your left, what heals you on your right." },
    { key = "sparkrow", off = true, name = "Numbers under each person", tip = "The heal or the hit stands for a second in the bar under them. In a raid only your own heals." },
    { key = "sparkdry", off = true, name = "Hit, and no heal yet", tip = "Somebody took three hits in a row and nobody healed them: the bar under them says so. In a raid five." },
    { key = "sparkpack", name = "Small ones on one line", tip = "The same thing again and again is one number with a count: +120 x4." },
    { key = "sparkstar", name = "A star on the big ones", tip = "Every crit, and everything over the size you pick." },
    { key = "sparkschool", name = "Each school its own sparks", tip = "Fire rises, frost splinters, shadow smokes, holy glows." },
    { key = "sparkrole", name = "Only what your role needs", tip = "A tank sees dodges and parries, a healer sees heals. Everybody sees what hits them." },
    { key = "sparklit", off = true, name = "A spell is ready, big", tip = "When the game says you can use something right now (Overpower, Execute), its name lights up over you." },
}
SX.MINE = {}
RD.SW_OFF = RD.SW_OFF or {}
for i, s in ipairs(SX.SWITCHES) do
    s.group, s.layout = "LOOK", true
    SX.MINE[s.key] = true
    if s.off then RD.SW_OFF[s.key] = true end
    table.insert(RD.SW, (at or #RD.SW) + i, s)
end
local listed = RD.SwInList
function RD.SwInList(s) if SX.MINE[s.key] and RU.old then return false end return listed(s) end              -- (the new deck's)

SX.CHOICES = {
    size = { { "small", "Small", 0.8 }, { "mid", "Normal", 1 }, { "big", "Big", 1.3 } },
    far = { { "near", "Close to you", 60 }, { "mid", "A bit away", 110 }, { "wide", "Far to the sides", 220 } },
    big = { { "crit", "Only crits" }, { "quarter", "A quarter of your health", 0.25 }, { "half", "Half of your health", 0.5 } },
    who = { { "auto", "All in a party, mine in a raid" }, { "all", "Everybody's" }, { "mine", "Only my heals" } },
}
SX.USUAL = { size = "mid", far = "near", big = "quarter", who = "auto" }
local function saved()
    local d = NS.DB and NS.DB()
    d = type(d) == "table" and type(d.radar) == "table" and d.radar or nil
    return d, d and type(d.spark) == "table" and d.spark or nil
end
--- A choice's key and its number.
function SX.Pick(what)
    local _, t = saved()
    local v = t and t[what]
    local usual
    for _, c in ipairs(SX.CHOICES[what] or {}) do
        if c[1] == v then return c[1], c[3] end
        if c[1] == SX.USUAL[what] then usual = c end
    end
    return usual and usual[1], usual and usual[3]
end
function SX.SetPick(what, v)
    local d = saved()
    if not (d and SX.CHOICES[what]) then return false end
    d.spark = type(d.spark) == "table" and d.spark or {}
    d.spark[what] = v ~= SX.USUAL[what] and v or nil
    SX.Arm()
    return true
end

-- ------------------------------------------------------------------ who you are, how big is big

SX.TREES = { WARRIOR = { [3] = "tank" }, PALADIN = { "heal", "tank" }, DRUID = { [2] = "tank", [3] = "heal" }, SHAMAN = { [3] = "heal" }, PRIEST = { "heal", "heal" } }
SX.ROLES = { TANK = "tank", HEALER = "heal", DAMAGER = "damage" }
--- "tank", "heal" or "damage". Asked out of a fight, kept through it.
function SX.Role()
    if SX.role and fight() then return SX.role end
    local ok, r = pcall(function() return UnitGroupRolesAssigned("player") end)
    r = ok and SX.ROLES[plain(r) or ""] or nil
    if not r then
        local class, tree = nil, nil
        if NS.MySpec then class, tree = NS.MySpec() end
        r = class and SX.TREES[class] and SX.TREES[class][tree or 0] or "damage"
    end
    SX.role = r
    return r
end
--- May this kind be shown? "heal", "hit", "miss".
function SX.Wants(kind)
    if kind == "hit" or not RD.Sw("sparkrole") then return true end
    return SX.Role() == (kind == "heal" and "heal" or "tank")
end
--- The size that earns a star, a plain number; nil = only crits.
function SX.Big()
    if not RD.Sw("sparkstar") then return nil end
    local _, share = SX.Pick("big")
    if not share then return nil end
    if not fight() then
        local ok, v = pcall(function() return UnitHealthMax("player") end)
        v = ok and plain(v) or nil
        if type(v) == "number" and v > 1 then SX.life = v end
    end
    return SX.life and math.max(2, math.floor(SX.life * share)) or nil
end
--- "all" or "mine".
function SX.Who()
    local who = SX.Pick("who")
    if who ~= "auto" then return who end
    local ok, n = pcall(function() return GetNumGroupMembers() end)
    n = ok and plain(n) or 0
    return type(n) == "number" and n > 5 and "mine" or "all"
end

-- ------------------------------------------------------------------ the star that knows without being told

SX.STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
SX.SPAN = 4000
--- A star `px` big on `host`, seen only when the last amount was over the line.
function SX.Meter(host, px)
    local win = CreateFrame("Frame", nil, host)
    win:SetClipsChildren(true)
    win:SetSize(px, px)
    local bar = CreateFrame("StatusBar", nil, host)
    bar:SetSize(SX.SPAN, 1)
    bar:SetPoint("RIGHT", win, "LEFT", 0, 0)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetAlpha(0)                                                 -- (never seen: it only measures)
    local star = win:CreateTexture(nil, "OVERLAY")
    star:SetTexture(SX.STAR)
    star:SetSize(px, px)
    star:SetPoint("LEFT", bar:GetStatusBarTexture(), "RIGHT", 0, 0)
    return { win = win, bar = bar, star = star }
end
--- Hand it an amount. A crit always has its star.
function SX.Judge(m, crit, amount)
    local line = SX.Big()
    local on = RD.Sw("sparkstar") and (crit or line ~= nil and amount ~= nil)
    m.win:SetShown(on and true or false)
    if not on then return false end
    line = line or 2
    pcall(m.bar.SetMinMaxValues, m.bar, line - 1, line)
    if not pcall(m.bar.SetValue, m.bar, crit and line or amount) then m.win:Hide() return false end
    return true
end
--- The number itself, painted and never read. Answers whether the game took it.
function SX.Write(fs, sign, amount, n)
    local ok
    if amount == nil then ok = pcall(fs.SetText, fs, sign)
    elseif n and n > 1 then ok = pcall(fs.SetFormattedText, fs, sign .. "%d  x%d", amount, n)
    else ok = pcall(fs.SetFormattedText, fs, sign .. "%d", amount) end
    return ok
end

-- ------------------------------------------------------------------ in the bar under each person

SX.ROW = { secs = 1.1, out = 0.35, dry = 2.6 }
SX.INKS = {                                                         -- art (his sketch: light words on a deep ground of their own)
    heal = { { 0.725, 1.000, 0.808 }, { 0.110, 0.353, 0.208 } },      -- art
    hit = { { 1.000, 0.816, 0.792 }, { 0.416, 0.141, 0.125 } },      -- art
    dry = { { 1.000, 0.850, 0.560 }, { 0.420, 0.270, 0.050 } },      -- art
}
local function fader(f, hold, out)
    if not f.CreateAnimationGroup then return nil end
    local ok, g = pcall(f.CreateAnimationGroup, f)
    if not (ok and g) then return nil end
    local a = g:CreateAnimation("Alpha")
    a:SetFromAlpha(1) a:SetToAlpha(0) a:SetDuration(out)
    if a.SetStartDelay then a:SetStartDelay(hold) end
    if g.SetToFinalAlpha then g:SetToFinalAlpha(true) end
    if g.SetScript then g:SetScript("OnFinished", function() f:Hide() end) end
    return g
end
--- One person's number, made the first time it is needed (a plain frame on the bar: a fight allows it).
function SX.RowBuild(sp)
    local M, foot = RU.sizes, sp.foot
    local w = sp.spark
    if not w then
        w = CreateFrame("Frame", nil, foot)
        if w.EnableMouse then w:EnableMouse(false) end
        w:SetAllPoints(foot)
        w.bg = w:CreateTexture(nil, "BACKGROUND")
        w.bg:SetAllPoints(w)
        w.text = w:CreateFontString(nil, "OVERLAY")
        w.meter = SX.Meter(w, 10)
        w.short, w.long = fader(w, SX.ROW.secs - SX.ROW.out, SX.ROW.out), fader(w, SX.ROW.dry - SX.ROW.out, SX.ROW.out)
        w:Hide()
        sp.spark = w
    end
    if w.laid ~= M then
        w.laid = M
        RU.Letters(w.text, M, math.min(M.name, M.foot - 2))
        w.text:ClearAllPoints()
        w.text:SetPoint("LEFT", w, "LEFT", 5 * M.u, 0)
        local px = math.max(6, M.foot - 4) * M.u
        w.meter.win:SetSize(px, px)
        w.meter.star:SetSize(px, px)
        w.meter.win:ClearAllPoints()
        w.meter.win:SetPoint("LEFT", w.text, "RIGHT", 3 * M.u, 0)
    end
    local lvl = foot.GetFrameLevel and foot:GetFrameLevel()
    if type(lvl) == "number" then w:SetFrameLevel(lvl + 3) end       -- (over the mana and an enemy's name; every sign, cast and cure lies over it)
    return w
end
--- Put it on the bar: kind = "heal" | "hit" | "dry". For "dry" the amount is our own count.
function SX.Row(sp, kind, crit, amount)
    if not (sp and sp.ru and sp.foot and sp.foot.placed and RU.sizes) then return false end
    local w, ink = SX.RowBuild(sp), SX.INKS[kind]
    if w.short then w.short:Stop() end
    if w.long then w.long:Stop() end
    w:SetAlpha(1)
    if w.kind ~= kind then
        w.kind = kind
        w.text:SetTextColor(ink[1][1], ink[1][2], ink[1][3], 1)
        w.bg:SetColorTexture(ink[2][1], ink[2][2], ink[2][3], 1)
    end
    if kind == "dry" then
        w.text:SetText(SX.DryWord(sp, amount))
        w.meter.win:Hide()
    else
        if not SX.Write(w.text, kind == "heal" and "+" or "-", amount) then w:Hide() return false end
        SX.Judge(w.meter, crit, amount)
    end
    w:Show()
    local g = kind == "dry" and w.long or w.short
    if g then g:Play()
    elseif C_Timer and C_Timer.After then
        w.turn = (w.turn or 0) + 1
        local mine = w.turn
        C_Timer.After(kind == "dry" and SX.ROW.dry or SX.ROW.secs, function() if w.turn == mine then w:Hide() end end)
    end
    return true
end
--- "3 hits, no heal", or as much of it as the bar has room for.
function SX.DryWord(sp, n)
    local M, c = RU.sizes, sp.ru
    local wide = (sp.rowCut and sp.rowCut / M.u or c.w) - 10
    local px = math.min(M.name, M.foot - 2) * 0.5
    local word = n .. " hits, no heal"
    if #word * px <= wide then return word end
    return #"no heal" * px <= wide and "no heal" or n .. "!"
end

-- ------------------------------------------------------------------ beside you

SX.POP = { secs = 1.3, land = 0.12, out = 0.35, pack = 1.1, px = 24, step = 46, up = -10, crit = 1.45, from = 1.6 }
SX.TONES = {                                                        -- art (a school's colour is its meaning)
    heal = { 0.373, 0.878, 0.541 }, phys = { 1.000, 0.357, 0.302 }, holy = { 1.000, 0.886, 0.541 }, fire = { 1.000, 0.541, 0.239 },      -- art
    nature = { 0.560, 0.860, 0.330 }, frost = { 0.498, 0.831, 1.000 }, shadow = { 0.725, 0.549, 1.000 }, arcane = { 1.000, 0.560, 0.900 },      -- art
    miss = { 0.800, 0.840, 0.870 },      -- art
}
SX.SCHOOL = { [1] = "phys", [2] = "holy", [4] = "fire", [8] = "nature", [16] = "frost", [32] = "shadow", [64] = "arcane" }
--- How each school's sparks fly: speed, lift (up is plus), pull (down is minus), size, length of life, how long and thin.
SX.FLY = {
    heal = { 46, 26, 0, 4, 0.75, 1 }, phys = { 120, 20, -320, 4, 0.50, 1 }, holy = { 34, 10, 0, 7, 0.90, 1 }, fire = { 50, 60, 130, 4, 0.75, 1 },
    nature = { 80, 30, -140, 4, 0.60, 1 }, frost = { 170, 0, -60, 3, 0.42, 4 }, shadow = { 26, 22, 20, 10, 1.00, 1 }, arcane = { 95, 0, 0, 5, 0.55, 1 },
}
SX.DOTS, SX.PER, SX.PER_CRIT = 40, 7, 14
--- What did not hit: the game's own word for it.
SX.MISS = { DODGE = "DODGE", PARRY = "PARRY", BLOCK = "BLOCK", MISS = "MISS", RESIST = "RESIST", IMMUNE = "IMMUNE", ABSORB = "ABSORB", DEFLECT = "DEFLECT", REFLECT = "REFLECT", EVADE = "EVADE" }
function SX.MissWord(key)
    local w = plain(rawget(_G, key))
    return type(w) == "string" and w ~= "" and w or key:sub(1, 1) .. key:sub(2):lower()
end
function SX.Tone(kind, school)
    if kind ~= "hit" then return kind end
    return RD.Sw("sparkschool") and SX.SCHOOL[plain(school) or 1] or "phys"
end

function SX.Build()
    if SX.f then return SX.f end
    local f = CreateFrame("Frame", "BiSHealingSparks", UIParent)
    f:SetFrameStrata("LOW")
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetSize(2, 2)
    if f.EnableMouse then f:EnableMouse(false) end
    f:Hide()
    f.slots, f.dots, f.turn = { L = {}, R = {} }, {}, { L = 0, R = 0 }
    for side, list in pairs(f.slots) do
        for i = 1, 3 do
            local s = CreateFrame("Frame", nil, f)
            s:SetSize(2, 2)
            s.text = s:CreateFontString(nil, "OVERLAY")
            s.text:SetFont(RU.FONT, SX.POP.px, "OUTLINE")
            s.text:SetPoint(side == "L" and "RIGHT" or "LEFT", s, "CENTER", 0, 0)
            s.meter = SX.Meter(s, SX.POP.px * 0.8)
            if side == "L" then s.meter.win:SetPoint("RIGHT", s.text, "LEFT", -4, 0) else s.meter.win:SetPoint("LEFT", s.text, "RIGHT", 4, 0) end
            s:Hide()
            s.side, s.row = side, i
            list[i] = s
        end
    end
    for i = 1, SX.DOTS do
        local t = f:CreateTexture(nil, "ARTWORK")
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:Hide()
        f.dots[i] = { t = t }
    end
    f:SetScript("OnUpdate", function(_, dt) SX.Tick(dt) end)        -- cost: only while a number or a spark is in the air
    SX.f = f
    return f
end
--- Everything beside you away at once.
function SX.Calm()
    local f = SX.f
    if not f then return end
    for _, list in pairs(f.slots) do for _, s in ipairs(list) do s:Hide() end end
    for _, p in ipairs(f.dots) do p.left = nil p.t:Hide() end
    f:Hide()
end
--- Where a slot stands, from the middle of the screen.
function SX.Spot(side, row)
    local _, far = SX.Pick("far")
    local _, k = SX.Pick("size")
    return (side == "L" and -1 or 1) * far, SX.POP.up + (row - 2) * SX.POP.step * k
end
function SX.Burst(x, y, tone, n)
    local f, fly, c = SX.f, SX.FLY[tone] or SX.FLY.phys, SX.TONES[tone]
    for _ = 1, n do
        SX.dotAt = (SX.dotAt or 0) % SX.DOTS + 1
        local p = f.dots[SX.dotAt]
        local a, v = math.random() * 2 * math.pi, fly[1] * (0.5 + math.random())
        p.x, p.y, p.vx, p.vy, p.pull = x + (math.random() - 0.5) * 40, y, math.cos(a) * v, math.sin(a) * v + fly[2], fly[3]
        p.left, p.life = fly[5], fly[5]
        p.t:SetSize(fly[4], fly[4] * fly[6])
        p.t:SetColorTexture(c[1], c[2], c[3], 1)
        p.t:Show()
    end
end
--- One more number beside you. `word` instead of an amount for what missed.
function SX.Pop(kind, crit, amount, school, word)
    local f, now = SX.Build(), clock()
    local tone, side = SX.Tone(kind, school), kind == "heal" and "R" or "L"
    local key = word or tone
    local list, s = f.slots[side], nil
    if RD.Sw("sparkpack") and not crit then
        for _, o in ipairs(list) do if o:IsShown() and o.key == key and not o.crit and now - o.last <= SX.POP.pack then s = o end end
    end
    local again = s ~= nil
    if not s then
        f.turn[side] = f.turn[side] % 3 + 1
        s = list[f.turn[side]]
        s.n = 0
    end
    s.n, s.key, s.crit, s.last, s.t = s.n + 1, key, crit or nil, now, again and SX.POP.land or 0
    local wrote
    if word then
        wrote = pcall(s.text.SetText, s.text, s.n > 1 and word .. "  x" .. s.n or word)
        s.meter.win:Hide()
    else
        wrote = SX.Write(s.text, kind == "heal" and "+" or "-", amount, s.n)
        SX.Judge(s.meter, crit, amount)
    end
    if not wrote then s:Hide() return false end
    local c = SX.TONES[tone]
    s.text:SetTextColor(c[1], c[2], c[3], 1)
    local _, k = SX.Pick("size")
    s.k = k * (crit and SX.POP.crit or 1)
    s:SetAlpha(1)
    SX.Place(s, again and 1 or SX.POP.from)
    s:Show()
    if kind ~= "miss" and not again then
        local x, y = SX.Spot(side, s.row)
        SX.Burst(x + (side == "L" and -30 or 30), y, tone, crit and SX.PER_CRIT or SX.PER)
    end
    f:Show()
    return s
end
function SX.Place(s, k)
    local x, y = SX.Spot(s.side, s.row)
    k = s.k * k
    s:SetScale(k)
    s:ClearAllPoints()
    s:SetPoint("CENTER", SX.f, "CENTER", x / k, y / k)               -- (a frame's own scale stretches its offset too)
end
function SX.Tick(dt)
    local f, P, busy = SX.f, SX.POP, false
    dt = math.min(dt or 0, 0.1)
    for _, list in pairs(f.slots) do
        for _, s in ipairs(list) do
            if s:IsShown() then
                local was = s.t
                s.t = was + dt
                if s.t >= P.secs then s:Hide()
                else
                    busy = true
                    if was < P.land then
                        local p = 1 - math.min(1, s.t / P.land)
                        SX.Place(s, 1 + (P.from - 1) * p * p)
                    elseif s.t > P.secs - P.out then s:SetAlpha((P.secs - s.t) / P.out) end
                end
            end
        end
    end
    for _, p in ipairs(f.dots) do
        if p.left then
            p.left = p.left - dt
            if p.left <= 0 then p.left = nil p.t:Hide()
            else
                busy = true
                p.vy = p.vy + p.pull * dt
                p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
                p.t:SetPoint("CENTER", f, "CENTER", p.x, p.y)
                p.t:SetAlpha(p.left / p.life)
            end
        end
    end
    if not busy then f:Hide() end
    return busy
end

-- ------------------------------------------------------------------ a spell is ready, big

SX.LIT = { secs = 1.8, out = 0.5, px = 30, up = 150 }
function SX.Lit(name)
    if type(name) == "nil" then return false end
    local f = SX.lit
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f:SetFrameStrata("LOW")
        f:SetSize(2, 2)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, SX.LIT.up)
        f.text = f:CreateFontString(nil, "OVERLAY")
        f.text:SetFont(RU.FONT, SX.LIT.px, "OUTLINE")
        f.text:SetPoint("CENTER", f, "CENTER", 0, 0)
        local c = SX.TONES.holy
        f.text:SetTextColor(c[1], c[2], c[3], 1)
        f.fade = fader(f, SX.LIT.secs - SX.LIT.out, SX.LIT.out)
        SX.lit = f
    end
    if f.fade then f.fade:Stop() end
    f:SetAlpha(1)
    if not pcall(f.text.SetText, f.text, name) then f:Hide() return false end
    f:Show()
    if f.fade then f.fade:Play() elseif C_Timer and C_Timer.After then C_Timer.After(SX.LIT.secs, function() f:Hide() end) end
    return true
end
--- COMBAT_TEXT_UPDATE: its kind is plain, the spell's name may be hidden and is only painted.
function SX.Text(kind)
    if hidden(kind) or kind ~= "SPELL_ACTIVE" then return false end
    local ask = C_CombatText and C_CombatText.GetCurrentEventInfo or rawget(_G, "GetCurrentCombatTextEventInfo")
    if not ask then return false end
    local ok, name = pcall(ask)
    return ok and SX.Lit(name) or false
end

-- ------------------------------------------------------------------ what it hears

SX.PATH = 0.3                                                       -- how far back Chain Heal's path may look
SX.SAME, SX.BEFORE, SX.AFTER = 0.02, 0.12, 0.25                     -- one frame; a heal may come a moment before or after your cast's own event
SX.HITS, SX.HITS_RAID, SX.FORGET = 3, 5, 6                          -- hits in a row before it says so; forgotten when nothing hit them for so long
SX.GROUP = { ["Prayer of Healing"] = true, ["Holy Nova"] = true, ["Circle of Healing"] = true, ["Wild Growth"] = true }
SX.map, SX.ring = {}, {}
--- The box a unit word means, remembered until the deck is laid out again. false = nobody of ours.
function SX.Box(unit)
    local b = SX.map[unit]
    if b == nil then
        b = RD.BounceGroupToken(unit) and RD.BounceSpoke(unit) or false
        SX.map[unit] = b
    end
    return b
end
--- A heal in a raid: yours when it belongs to the cast that just landed, else kept a moment in case that cast is still to be said.
local function yours(sp, crit, amount, now)
    local w = SX.wait
    if w and now <= w.till and (w.all or w.sp == sp) then
        if not w.all then SX.wait = nil end                         -- (one cast, one heal: the next one on them may be anybody's)
        return SX.Row(sp, "heal", crit, amount)
    end
    local ring = SX.ring
    if #ring >= 24 then table.remove(ring, 1) end
    ring[#ring + 1] = { at = now, sp = sp, crit = crit, amount = amount }
    return false
end
--- Your heal landed on this person now (`all` = a group heal). `back` = how far back to look, for Chain Heal's path, told a moment later:
--- then nothing more is waited for.
function SX.Landed(sp, all, now, back)
    if not RD.Sw("sparkrow") or SX.Who() ~= "mine" then return 0 end
    now = now or clock()
    local n = 0
    for i = #SX.ring, 1, -1 do
        local r = SX.ring[i]
        if now - r.at > (back or SX.BEFORE) then break end
        if all or r.sp == sp then
            table.remove(SX.ring, i)
            if SX.Row(r.sp, "heal", r.crit, r.amount) then n = n + 1 end
            if not all then break end
        end
    end
    if not back and (all or n == 0) then SX.wait = { sp = sp, all = all, till = now + SX.AFTER } end
    return n
end
--- Everything that happens to somebody of ours. Answers what it did.
function SX.Heard(unit, action, flag, amount, school, now)
    if hidden(unit) or hidden(action) or type(unit) ~= "string" then return false end
    local me, sp = unit == "player", SX.Box(unit)
    if not (me or sp) then return false end
    flag = plain(flag)
    local crit, miss, kind = flag == "CRITICAL", nil, nil
    if action == "HEAL" then kind = "heal"
    elseif action == "WOUND" then
        -- blocked or absorbed, all of it or a part? only the number knows: a plain nought is a miss, a hidden one is shown as it is
        if plain(amount) == 0 then miss, kind = SX.MISS[flag or ""] or "MISS", "miss" else kind = "hit" end
    else
        miss = SX.MISS[action]
        if not miss then return false end
        kind = "miss"
    end
    if me and RD.Sw("sparks") and SX.Wants(kind) then SX.Pop(kind, crit, amount, school, miss and SX.MissWord(miss) or nil) end
    if not sp or kind == "miss" then return kind end
    -- the same blow is told once for every word that means this person (player, party2, raid7)
    if sp.sparkAt and now - sp.sparkAt < SX.SAME and sp.sparkBy ~= unit then return "twice" end
    sp.sparkAt, sp.sparkBy = now, unit
    local mine = SX.Who() == "mine"
    if kind == "heal" then
        sp.sparkDry = nil
        if not (RD.Sw("sparkrow") and SX.Wants("heal")) then return kind end
        if mine then return yours(sp, crit, amount, now) and "row" or "kept" end
        return SX.Row(sp, "heal", crit, amount) and "row" or kind
    end
    local d = sp.sparkDry
    if not d or now - d.at > SX.FORGET or d.unit ~= sp.unit then d = { n = 0, unit = sp.unit } sp.sparkDry = d end
    d.n, d.at = d.n + 1, now
    if RD.Sw("sparkdry") and SX.Wants("heal") and d.n >= (mine and SX.HITS_RAID or SX.HITS) then
        return SX.Row(sp, "dry", false, d.n) and "dry" or kind
    end
    if mine or not (RD.Sw("sparkrow") and SX.Wants("heal")) then return kind end
    return SX.Row(sp, "hit", crit, amount) and "row" or kind
end

local ev = CreateFrame("Frame")
SX.ev = ev
local function hear(event, on)
    if (ev[event] or false) == on then return end
    ev[event] = on
    pcall(on and ev.RegisterEvent or ev.UnregisterEvent, ev, event)
end
--- Listen to what the switches ask for, nothing else.
function SX.Arm()
    local on = RU.On() and RD.On and RD.On() and true or false
    SX.map = {}
    hear("UNIT_COMBAT", on and (RD.Sw("sparks") or RD.Sw("sparkrow") or RD.Sw("sparkdry")) and true or false)
    local group = on and RD.Sw("sparkrow") and true or false
    if ev.RegisterUnitEvent and (ev.casts or false) ~= group then
        ev.casts = group
        if group then pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player") else pcall(ev.UnregisterEvent, ev, "UNIT_SPELLCAST_SUCCEEDED") end
    end
    hear("COMBAT_TEXT_UPDATE", on and RD.Sw("sparklit") and true or false)
    if not fight() then
        SX.role = nil
        SX.Role() SX.Big()
        if on and RD.BounceMap then RD.BounceMap() end              -- (who party1 is in a raid: groups were moved since)
    end
    if not on then SX.Calm() end
    return on
end
ev:SetScript("OnEvent", function(_, e, a, b, c, d, s)
    if e == "UNIT_COMBAT" then SX.Heard(a, b, c, d, s, clock())
    elseif e == "UNIT_SPELLCAST_SUCCEEDED" then SX.Cast(c)
    elseif e == "COMBAT_TEXT_UPDATE" then SX.Text(a)
    else SX.map = {} if e == "PLAYER_REGEN_DISABLED" or not fight() then SX.Role() end end
end)
for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
local apply, look, arm = RD.SwApply, RD.Apply, RD.Arm
function RD.SwApply(...) local r = apply(...) SX.Arm() return r end
function RD.Apply(...) local r = look(...) SX.Arm() return r end
function RD.Arm(...) local r = arm(...) SX.Arm() return r end

-- whose cast it was: the frames that press in when your heal lands already know (Press.lua)
local landed, path = PS.Landed, PS.Path
function PS.Landed(guid)
    local g = plain(guid)
    local a = type(g) == "string" and PS.aims[g] or nil
    local r = landed(guid)
    if a and a.sp.unit == a.unit then SX.first = SX.Landed(a.sp) > 0 and a.sp or nil end      -- (their number is shown: the path's look back must not take another healer's for it)
    return r
end
--- A heal for the whole group has nobody it was sent to (Press.lua leaves it out): its name is enough.
function SX.Cast(id)
    id = plain(id)
    if type(id) ~= "number" or not (C_Spell and C_Spell.GetSpellName) then return false end
    local ok, name = pcall(C_Spell.GetSpellName, id)
    if not (ok and SX.GROUP[plain(name) or ""]) then return false end
    return SX.Landed(nil, true)
end
function PS.Path(list)
    if type(list) == "table" then local first = SX.first SX.first = nil for _, sp in ipairs(list) do if sp ~= first then SX.Landed(sp, nil, nil, SX.PATH) end end end
    return path(list)
end

--- A made-up stretch of a fight, for the settings' "Show me" and the studio: nothing is heard, everything is seen.
SX.SHOW = {
    { 0.0, "hit", 412, 4 }, { 0.5, "heal", 655 }, { 0.9, "hit", 398, 4 }, { 1.3, "hit", 510, 32 }, { 1.8, "heal", 1240, nil, true }, { 2.2, "hit", 871, 16, true },
    { 2.7, "miss", nil, nil, nil, "DODGE" }, { 3.1, "heal", 120 }, { 3.5, "heal", 120 }, { 3.9, "heal", 120 }, { 4.4, "hit", 765, 1 },
}
function SX.Show()
    if not (C_Timer and C_Timer.After) or fight() then return false end
    for _, e in ipairs(SX.SHOW) do
        C_Timer.After(e[1], function() SX.Pop(e[2], e[5], e[3], e[4], e[6] and SX.MissWord(e[6]) or nil) end)
    end
    local n = 0
    for _, sp in ipairs(RD.spokes or {}) do
        if sp.ru and sp.foot and sp.foot.placed and n < 3 then
            n = n + 1
            local i = n
            C_Timer.After(0.4 + n * 0.7, function() if i == 3 then SX.Row(sp, "dry", false, 3) else SX.Row(sp, i == 1 and "heal" or "hit", i == 1, i == 1 and 1240 or 510) end end)
        end
    end
    return true
end
