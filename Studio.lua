--[[
  BiSHealing :: Studio.lua - THE STUDIO'S SHOT LIST (12 Dec 2026).

  Arn: "a level 1 character that always has only our addons on and I click a button and either we do all or only the
  ones that changed" - and, about this addon: "go find a mob that poisons so we can see if this button lights up".
  BiS Studio (a private addon in _bisdev/studio, never published) runs the list; this file only says WHAT to shoot and
  how to set each window up. Asked through BiSHealingAPI.StudioShots() (version 6) - the contract is
  _bisdev/studio/README.md.

  A STAGE IS PRETEND, AND ONLY FOR THE EYES. The studio is a level 1 character, alone - no party, no raid, no target.
  So each stage SWAPS WHAT THE WINDOWS READ, never what is saved:
    * who is there     RD.Roster / FG.Roster (and FG.ByGroup for a raid's columns) answer a made-up party or raid
    * who they are     RD.BoxName / FG.ShortName / RD.Role answer made-up names (never a real player's) and roles
    * the look         FG.Look answers "radar" (the deck) or "classic"; RD.Sw answers the switches a shot wants on
    * what they show   the painters (EN.Paint, EN.HeadMana, RD.PaintOutline, FG.Paint...) run as always, then the
                       pretend health, mana and words go into the SAME bars and labels - plain made-up numbers handed to
                       the drawing code only. Forever's health is secret: nothing here ever reads anyone's.
    * the kicks        FG.KickSpell / KickCast / KickIcon answer Earth Shock (a level 1 knows no interrupt), KG.Protected
                       answers the staged casts, RD.Look and RD.CastStrip run as always and then light the staged kicks
    * the bolt         RD.BounceDraw draws a real Chain Heal path over pretend boxes; its fade is stopped, held bright
    * the shaman       the arms run as always, then the totem / trinket / mana buttons are dressed (fields + icons, no
                       click written); the totem boxes' and trinket chips' painters, the Calls and the trinket list pretend
  The saved tables are never written. A real event mid-run still lands where it always does (the painters run first).
  Clear() puts every swapped function back, lights out, the pretend words hidden, the deck and the grid laid out again
  for the real group - safe twice, and after a Stage that failed half way. A stage proves how a window LOOKS, never that
  a real debuff or a real boss warning triggers it (that still needs the real fight, once).

  Each shot: { id, title, caption (PUBLIC - plain words, "deck" and "classic" only), files (what draws it - the PC's
  "did this change?" check), wait (seconds), Stage() -> the frame to crop to (or nil, why), Clear() }.
]]
local ADDON, NS = ...
NS = NS or {}

local ST = {}
NS.Studio = ST

ST.WAIT = 2                    -- seconds: the deck lays out at once; the aura containers and fonts settle in a frame or two

--[[ THE PRETEND PEOPLE. Made-up names only (never a guild's or a real player's). hp / power are percents, inc the heal on
  its way (a percent of their health), status a word across the bar, word a debuff cue (DebuffCues' own key), maxhp only
  for the classic cells' "what they still need" number. The first five are the party (you first). ]]
ST.PEOPLE = {
    { name = "Wenna", class = "SHAMAN",  role = "heal",   hp = 92,  power = 64, maxhp = 3900 },
    { name = "Thalgrim",    class = "WARRIOR", role = "tank",   hp = 58,  power = 40, maxhp = 8200, inc = 22 },
    { name = "Oswin",       class = "PALADIN", role = "heal",   hp = 81,  power = 47, maxhp = 4600, word = "cure" },
    { name = "Vexa",        class = "ROGUE",   role = "damage", hp = 21,  power = 70, maxhp = 4100 },
    { name = "Kestra",      class = "MAGE",    role = "damage", hp = 100, power = 88, maxhp = 3500 },
    -- the raid's other fifteen
    { name = "Dornal",      class = "DRUID",   role = "heal",   hp = 74,  power = 55, maxhp = 4300 },
    { name = "Grukk",       class = "WARRIOR", role = "tank",   hp = 43,  power = 65, maxhp = 7900, inc = 30 },
    { name = "Mirelle",     class = "PRIEST",  role = "heal",   hp = 100, power = 72, maxhp = 3600 },
    { name = "Selwyn",      class = "HUNTER",  role = "damage", hp = 88,  power = 60, maxhp = 4400 },
    { name = "Ysolde",      class = "WARLOCK", role = "damage", hp = 66,  power = 31, maxhp = 4500 },
    { name = "Brannoc",     class = "PALADIN", role = "damage", hp = 0,   power = 0,  maxhp = 5200, status = "DEAD" },
    { name = "Tamsin",      class = "MAGE",    role = "damage", hp = 95,  power = 42, maxhp = 3400 },
    { name = "Corvin",      class = "ROGUE",   role = "damage", hp = 33,  power = 80, maxhp = 4000 },
    { name = "Halla",       class = "SHAMAN",  role = "heal",   hp = 100, power = 77, maxhp = 4100 },
    { name = "Edric",       class = "WARRIOR", role = "damage", hp = 79,  power = 20, maxhp = 5600 },
    { name = "Nyssa",       class = "DRUID",   role = "damage", hp = 52,  power = 61, maxhp = 4200, word = "cure" },
    { name = "Fennick",     class = "HUNTER",  role = "damage", hp = 100, power = 90, maxhp = 4500 },
    { name = "Ilse",        class = "PRIEST",  role = "heal",   hp = 61,  power = 38, maxhp = 3700 },
    { name = "Rhoswen",     class = "WARLOCK", role = "damage", hp = 85,  power = 58, maxhp = 4600 },
    { name = "Garrick",     class = "ROGUE",   role = "damage", hp = 100, power = 45, maxhp = 4100 },
}
ST.FOE = { name = "Ragnaros", hp = 64, foe = true }       -- your target: a boss (an NPC's name)
ST.WARN_ICON = 135808                                      -- the boss warning's icon (the one /bish bosswarn test uses)
ST.WARN_HOLD = 60                                          -- seconds the stage's light would last (frozen bright)

-- the switches a staged deck wants on (the rest: whatever the character has); nothing here is written
ST.SW = { names = true, head = true, headmana = true, edges = true, kicks = true, cures = true, pets = false }
ST.SW_RAID = { gtag = true }

local function fight()
    local RD = NS.RD
    return (InCombatLockdown and InCombatLockdown()) or (RD and RD.inFight) or false
end

-- ------------------------------------------------------------------ who is there (made fresh each stage)

--- The pretend group: `units` in roster order and `by[unit]` = the person. "party" = you + four; "raid" = 20 in four
--- groups (you first). The target and its target are pretend too: a boss on the tank.
function ST.Cast(kind)
    local units, by = {}, {}
    local n = (kind == "raid") and 20 or 5
    for i = 1, n do
        local u = (i == 1) and "player" or ((kind == "raid") and ("raid" .. i) or ("party" .. (i - 1)))
        units[i] = u
        local p = {}
        for k, v in pairs((ST.people or ST.PEOPLE)[i]) do p[k] = v end
        by[u] = p
    end
    by.target = { name = ST.FOE.name, hp = ST.FOE.hp, foe = true }
    local tank = by[units[2]]
    by.targettarget = { name = tank.name, class = tank.class, role = tank.role, hp = tank.hp, power = tank.power, maxhp = tank.maxhp }
    by[units[2] .. "target"], by[units[2] .. "targettarget"] = by.target, by.targettarget      -- (the pyramid: the main tank's own pair)
    return units, by
end

--- The person a unit token stands for while a stage is up, else nil.
function ST.Who(unit)
    local by = ST.by
    return (by and type(unit) == "string") and by[unit] or nil
end

-- ------------------------------------------------------------------ the swaps (what the windows READ)

--- Swap one function for the stage; the first real one is kept once, whatever is swapped after it.
local function swap(tbl, key, fn)
    if not tbl then return end
    ST.real = ST.real or {}
    for _, r in ipairs(ST.real) do
        if r.t == tbl and r.k == key then tbl[key] = fn return end
    end
    ST.real[#ST.real + 1] = { t = tbl, k = key, f = tbl[key] }
    tbl[key] = fn
end
--- Every swapped function back, last first.
local function unswap()
    local real = ST.real
    ST.real = nil
    if not real then return 0 end
    for i = #real, 1, -1 do real[i].t[real[i].k] = real[i].f end
    return #real
end
--- The real function behind a swap (or the one there now).
local function realOf(tbl, key)
    for _, r in ipairs(ST.real or {}) do if r.t == tbl and r.k == key then return r.f end end
    return tbl[key]
end
ST.RealOf, ST.Swap = realOf, swap

local function upperFirst(name)
    return ((name:match("^(%S+)")) or name):upper()
end
local function healthColour(hp, cockpit)
    local RD, FG = NS.RD, NS.FG
    if hp <= 35 then return (RD and RD.COL.red) or { 1, 0.23, 0.3 } end
    if hp < 70 then return (RD and RD.COL.amber) or { 1, 0.7, 0.25 } end
    return (cockpit and FG and FG.COCKPIT.green) or (RD and RD.COL.green) or { 0.22, 1, 0.53 }
end

--- A box's mana header, pretend (EN.HeadMana's own road: the class's power, its colour, the % only with room).
function ST.HeadMana(sp, p)
    local EN, RD = NS.EN, NS.RD
    local e = sp and sp.en
    local hm = e and e.hm
    if not (hm and EN) then return false end
    local cls = p.class or ""
    local ptype = EN.HPOWER_CLASS[cls] or (EN.MANA_CLASSES[cls] and 0) or nil
    sp.hmPower = ptype and EN.HPOWER[ptype] or nil
    if EN.HasFoot(sp) then                                   -- the resource bar under the health
        hm:Hide()
        if p.foe or p.status == "DEAD" then ptype = nil end
        if not EN.FootDress(sp, ptype, cls) then return false end
        sp.foot:SetValue(p.power or 0)
        if sp.foot.words then sp.foot.pct:SetText(("%d%%"):format(p.power or 0)) end
        return true
    end
    if not (EN.HeadManaOn() and (e.headH or 0) > 0 and ptype and not p.foe and p.status ~= "DEAD") then
        hm:Hide()
        return false
    end
    local c = EN.PowerColor(ptype, cls)
    hm:SetStatusBarColor(c[1], c[2], c[3], c[4])
    hm:SetMinMaxValues(0, 100)
    hm:SetValue(p.power or 0)
    local room = not (RD and RD.BoxHas) or RD.BoxHas(sp, "tags")
    local t = sp.deckTag
    local corner = (t and t.group and t.group.IsShown and t.group:IsShown() and RD and RD.CornerW(true)) or 0
    if room and not EN.PctFits(sp, sp.deckW, corner) then room = false end
    hm.pct:ClearAllPoints()
    hm.pct:SetPoint("RIGHT", hm, "RIGHT", -2, 0)
    if room then
        hm.pct:SetText(("%d%%"):format(p.power or 0))
        hm.pct:Show()
    else
        hm.pct:SetText("")
        hm.pct:Hide()
    end
    hm:Show()
    return true
end

--- A debuff sign on a deck box (Signs.lua's own dress, a made-up picture and seconds).
function ST.Word(sp, key)
    local SG = NS.SG
    if not (SG and sp and sp.deckPlate) then return nil end
    local w = SG.Sample(sp, key)
    if w then
        ST.words = ST.words or {}
        ST.words[sp] = w
    end
    return w
end

--- Your number beside the name (Yours.lua), pretend: without it the names stood cut for an empty place.
function ST.Number(sp, p)
    local t, n = sp.deckTag, NS.YO and NS.YO.Get("num")
    if not (n and t and t.num and t.numOn) then return nil end
    local hp, says = p.hp or 100, ""
    if p.status == "DEAD" or p.foe and n == "lost" then says = ""
    elseif n == "pct" then says = ("%d%%"):format(hp)
    else
        local lost = math.floor((p.maxhp or 4000) * math.max(0, 100 - hp - (p.inc or 0)) / 100)
        if lost >= 1000 then says = ("%.1fK"):format(lost / 1000) elseif lost > 0 then says = tostring(lost) end
    end
    t.num:SetText(says)
    return says
end

--- A deck box, pretend: after EN.Paint has drawn its token, the made-up health, heal on its way, colour and words.
function ST.PaintBox(sp, p)
    local e, FG, EN = sp and sp.en, NS.FG, NS.EN
    if not (e and e.bar and FG and EN) then return false end
    local hp = p.hp or 100
    e.bar:SetMinMaxValues(0, 100)
    e.bar:SetValue(hp)
    e.inc:SetMinMaxValues(0, 100)
    e.inc:SetValue(p.inc or 0)
    e.over:SetMinMaxValues(0, 100)
    e.over:SetValue(p.inc or 0)
    local c = (p.foe and FG.HOSTILE) or (p.status == "DEAD" and FG.DEAD_COLOR) or FG.CLASS_COLOR[p.class or ""] or EN.FALLBACK
    e.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
    e.box:SetAlpha(1)
    e.box:Show()
    ST.Number(sp, p)
    if p.word and sp.unit ~= "target" then ST.Word(sp, p.word) end
    return true
end

--- A classic cell, pretend: after FG.Paint has drawn its token.
function ST.PaintCell(f, p)
    local FG = NS.FG
    if not (f and f.bar and FG) then return false end
    local hp = p.hp or 100
    f.bar:SetMinMaxValues(0, 100)
    f.bar:SetValue(hp)
    for _, b in ipairs({ f.incoming, f.overheal }) do b:SetMinMaxValues(0, 100) b:SetValue(p.inc or 0) end
    for _, b in ipairs({ f.absorb, f.healAbsorb }) do if b then b:SetMinMaxValues(0, 100) b:SetValue(0) end end
    local cockpit = f.__look == "cockpit"
    local d = NS.DB and NS.DB()
    local byHealth = cockpit or (type(d) == "table" and d.color == "health")
    local cc = FG.CLASS_COLOR[p.class or ""] or { 0.2, 0.7, 0.3 }
    local c = cc
    if p.foe then c = FG.HOSTILE
    elseif p.status == "DEAD" then c = FG.DEAD_COLOR
    elseif byHealth then c = healthColour(hp, cockpit) end
    f.bar:SetStatusBarColor(c[1], c[2], c[3])
    if f.name and f.name.SetTextColor then
        local n = cockpit and FG.COCKPIT.name or (byHealth and cc) or { 1, 1, 1 }
        f.name:SetTextColor(n[1], n[2], n[3])
    end
    if f.lamp then
        if cockpit then f.lamp:SetColorTexture(cc[1], cc[2], cc[3], 1) f.lamp:Show() else f.lamp:Hide() end
    end
    -- the bottom line: the word, else what they still need (blank at full) or the percent
    if f.htext and not p.status then
        local mode = FG.TextMode()
        local need = math.floor((p.maxhp or 4000) * (100 - hp) / 100 + 0.5)
        if mode == "percent" then f.htext:SetText(("%d%%"):format(hp))
        elseif mode == "missing" and need > 0 then
            f.htext:SetText((AbbreviateNumbers and AbbreviateNumbers(need)) or tostring(need))
        else f.htext:SetText("") end
    end
    f:SetAlpha(1)
    return true
end

--- The swaps every staged group shares: who is there, who they are, and the painters.
local function pretendGroup(kind, look, extra, own)
    local FG, RD, EN = NS.FG, NS.RD, NS.EN
    local units, by = ST.Cast(kind)
    ST.units, ST.by, ST.kind = units, by, kind
    local sw = {}
    for k, v in pairs(own and {} or ST.SW) do sw[k] = v end          -- (`own` = First.lua: the switches and the order it reads now)
    if kind == "raid" and not own then for k, v in pairs(ST.SW_RAID) do sw[k] = v end end
    for k, v in pairs(extra or {}) do sw[k] = v end              -- one shot's own switches (the kicks' cast bars, the bolt)
    ST.sw = sw
    swap(FG, "Look", function() return look end)
    if not own then swap(RD, "DeckSort", function() return ST.sort or "tanks" end) end      -- the tanks on top, whatever this character sorts by
    local realSw = realOf(RD, "Sw")
    swap(RD, "Sw", function(key) if sw[key] ~= nil then return sw[key] end return realSw(key) end)
    swap(RD, "Roster", function()
        local out = {}
        for i, u in ipairs(units) do out[i] = u end
        return out, kind == "raid", 1
    end)
    swap(FG, "Roster", function()
        local out = {}
        for i, u in ipairs(units) do out[i] = u end
        return out
    end)
    local realGroup = realOf(FG, "ByGroup")
    swap(FG, "ByGroup", function(roster)
        if kind ~= "raid" then return realGroup(roster) end
        local out, place, cols = {}, {}, 0
        for i, u in ipairs(roster) do
            local col = math.ceil(i / 5)
            out[i], place[i] = u, { col = col, row = (i - 1) % 5 + 1 }
            if col > cols then cols = col end
        end
        return out, place, cols
    end)
    local realBoxName, realShort, realRole = realOf(RD, "BoxName"), realOf(FG, "ShortName"), realOf(RD, "Role")
    swap(RD, "BoxName", function(unit, asIs)
        local p = ST.Who(unit)
        if p then return asIs and p.name or upperFirst(p.name) end
        return realBoxName(unit, asIs)
    end)
    swap(FG, "ShortName", function(unit)
        local p = ST.Who(unit)
        if p then return (p.name:match("^(%S+)")) or p.name end
        return realShort(unit)
    end)
    swap(RD, "Role", function(unit)
        local p = ST.Who(unit)
        if p and not p.foe then return p.role or "damage" end
        return realRole(unit)
    end)
    local realStatus, realWord = realOf(EN, "StatusOf"), realOf(FG, "StatusWord")
    swap(EN, "StatusOf", function(unit) local p = ST.Who(unit) if p then return p.status end return realStatus(unit) end)
    swap(FG, "StatusWord", function(unit) local p = ST.Who(unit) if p then return p.status end return realWord(unit) end)
    -- the painters: the real one first (a real event lands as always), then the pretend values into the same bars
    local realPaint = realOf(EN, "Paint")
    swap(EN, "Paint", function(sp, ...)
        local r = realPaint(sp, ...)
        local p = sp and ST.Who(sp.unit)
        -- (a target box with nobody really in it answers false, but stands: the pretend boss goes in)
        if p and (r or (sp.pair and sp.en and sp.en.box:IsShown())) then
            ST.PaintBox(sp, p)
            if NS.asClass and NS.DH then NS.DH.Arm(sp) end                -- (nobody real in it: its row was put out)
        end
        return r
    end)
    local realHead = realOf(EN, "HeadMana")
    swap(EN, "HeadMana", function(sp, ...)
        local p = sp and ST.Who(sp.unit)
        if p then return ST.HeadMana(sp, p) end
        return realHead(sp, ...)
    end)
    local realOutline = realOf(RD, "PaintOutline")
    swap(RD, "PaintOutline", function(sp, ...)
        local p = sp and ST.Who(sp.unit)
        local plate = sp and sp.deckPlate
        if not (p and plate and plate.edges and plate:IsShown()) then return realOutline(sp, ...) end
        local col = RD.DIM
        if not p.foe and p.status ~= "DEAD" and RD.Sw("edges") then
            local f = (p.hp or 100) / 100
            if f <= RD.RED then col = RD.COL.red elseif f <= (sp.amber or RD.AMBER) then col = RD.COL.amber end
        end
        for _, e in ipairs(plate.edges) do e:SetVertexColor(col[1], col[2], col[3], col[4] or 1) end
        if plate.edgeHold then plate.edgeHold:SetAlpha((sp.ru and col == RD.DIM) and 0 or 1) end   -- (the ruler's deck: no edge at rest)
        return col ~= RD.DIM
    end)
    local realRangeEN, realRangeFG = realOf(EN, "PaintRange"), realOf(FG, "PaintRange")
    swap(EN, "PaintRange", function(sp, unit, ...)
        local box = sp and sp.en and sp.en.box
        if box and ST.Who(unit or sp.unit) then
            -- the row under it too: whoever stood there before, out of range, left it dark (the probe's pictures, 30 Dec 2026)
            box:SetAlpha(1)
            if sp.foot then sp.foot:SetAlpha(1) end
            return 1
        end
        return realRangeEN(sp, unit, ...)
    end)
    swap(FG, "PaintRange", function(f, unit, ...)
        if f and ST.Who(unit) then f:SetAlpha(1) return 1, "studio" end
        return realRangeFG(f, unit, ...)
    end)
    local realCell = realOf(FG, "Paint")
    swap(FG, "Paint", function(f, ...)
        local r = realCell(f, ...)
        local p = f and ST.Who(f.unit)
        if p then ST.PaintCell(f, p) end
        return r
    end)
    -- the client's unit watch hides a cell whose unit is nobody (party3 when you are alone): the pretend ones stay up
    local realLayout = realOf(FG, "Layout")
    swap(FG, "Layout", function(...)
        local a, b = realLayout(...)
        ST.Unwatch()
        return a, b
    end)
end

--- The grid's pretend cells off the client's unit watch and shown (they hold units that are nobody here).
function ST.Unwatch()
    local FG = NS.FG
    if not (FG and FG.frames and ST.by) or fight() then return 0 end
    local n = 0
    for _, f in ipairs(FG.frames) do
        if f.unit and f.unit ~= "player" and ST.Who(f.unit) and not (FG.Hidden and FG.Hidden()) then
            if FG.Unwatch then FG.Unwatch(f) end
            f:Show()
            n = n + 1
        end
    end
    return n
end

-- ------------------------------------------------------------------ the stages

--- What was up before the first stage, so Clear can put it back.
local function remember()
    if ST.was then return end
    local RD, FG = NS.RD, NS.FG
    ST.was = { deck = (RD and RD.Active and RD.Active()) or false, look = FG and FG.Look and FG.Look() }
end

--- The deck on screen with a pretend group. Answers the frame to crop to (the deck's whole outline). `extra` = switches
--- this one shot wants read on or off besides ST.SW (read, never written).
function ST.Deck(kind, extra, own)
    local RD, FG = NS.RD, NS.FG
    if not (RD and RD.Build and RD.Arm and FG and (own or FG.anchor)) then return nil, "the deck is not built yet" end
    if fight() then return nil, "in a fight" end
    remember()
    pretendGroup(kind, "radar", extra, own)
    RD.Build()
    RD.shownFor = true
    RD.Place()
    RD.frame:Show()
    if not RD.Arm() then return nil, "the deck would not lay out" end
    if FG.Layout then pcall(FG.Layout) end         -- the grid gives way (FG.Hidden asks RD.Active)
    local f = RD.edgeFrame or RD.frame
    if not (f and f:IsShown()) then return nil, "the deck is not on screen" end
    return f
end

--- The box a pretend person sits in.
function ST.BoxOf(unit)
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        if sp.unit == unit and sp.deckPlate and sp.deckPlate:IsShown() then return sp end
    end
    return nil
end

-- ------------------------------------------------------------------ the kicks (your interrupt, lit on the boxes)

--[[ THE KICKS. A level 1 character knows no interrupt, so the stage pretends one: FG.KickSpell / KickCast / KickIcon answer
  a shaman's Earth Shock BEFORE the deck lays out, so the layout arms the kick buttons with it and dresses them in its icon
  (RD.DeckKick) - out of a fight only, and Clear lays the deck out again with the real answers (the secure ones too).
  Who casts: the deck's own look (RD.Look, every tick) runs as always - nobody really casts, so it puts every kick out -
  then the staged ones are lit again the way the look lights a real one: RD.BogeyAlpha, the shield (KG.Paint, reading
  KG.Protected - swapped for the staged target tokens only), the mini cast bar (RD.CastStrip: the real one first, then a
  plain made-up fill in the same bar - the real one wants the cast's own duration, which nobody here has). Nothing pulses
  (the size pulse is off), so the picture is the lit look. ]]
ST.KICK_SPELL = "Earth Shock"
ST.KICK_ICON = "Interface\\Icons\\Spell_Nature_EarthShock"
-- whose target casts: `who` = the place in ST.units (2 the tank, 3 the paladin, 4 the rogue); `fill` how far the cast is;
-- `shield` = a cast that cannot be stopped
ST.KICKS = { { who = 2, fill = 0.65 }, { who = 4, fill = 0.35 }, { who = 3, fill = 0.8, shield = true } }

--- The target token a unit's kick aims at (the layout's own rule: you -> "target", partyN -> "partyNtarget").
local function kickTok(u) return (u == "player") and "target" or (u .. "target") end

--- The staged cast on a target token, or nil.
function ST.KickOf(tok)
    local units = ST.units
    if not (ST.kicking and units and type(tok) == "string") then return nil end
    for _, k in ipairs(ST.mineKicks or ST.KICKS) do
        local u = units[k.who]
        if u and kickTok(u) == tok then return k end
    end
    return nil
end

--- Swap the interrupt and the casts for the stage. Called BEFORE ST.Deck, so its layout arms with them.
function ST.PretendKicks(own)                                  -- (own: your real interrupt, one cast)
    local FG, RD, KG = NS.FG, NS.RD, NS.KG
    if not (FG and RD) then return false end
    ST.kicking = true
    ST.mineKicks = own and { ST.KICKS[1] } or nil
    if not own then
        swap(FG, "KickSpell", function() return ST.KICK_SPELL end)
        swap(FG, "KickCast", function() return ST.KICK_SPELL end)
        swap(FG, "KickIcon", function() return ST.KICK_ICON end)
    end
    swap(RD, "KickCooldown", function() return false end)      -- no sweep: the character does not own the spell
    if KG then
        local realP = realOf(KG, "Protected")
        swap(KG, "Protected", function(tok, ...)
            local k = ST.KickOf(tok)
            if k then return k.shield == true end
            return realP(tok, ...)
        end)
    end
    local realStrip = realOf(RD, "CastStrip")
    swap(RD, "CastStrip", function(sp, lit, ...)
        local r = realStrip(sp, lit, ...)
        local k = sp and ST.KickOf(sp.tok)
        local b = sp and sp.castStrip
        if not (k and lit and b and RD.Sw("cast") and RD.Deck()) then return r end
        local c = k.shield and RD.CAST_SHIELDED or RD.CAST_COL
        b:SetMinMaxValues(0, 1)
        b:SetValue(k.fill or 0.5)
        b:SetStatusBarColor(c[1], c[2], c[3])
        b:SetAlpha(k.shield and sp.ru and 0 or 1)                  -- (the new deck: one nobody can stop leaves the resource bar)
        return true
    end)
    local realLook = realOf(RD, "Look")
    swap(RD, "Look", function(...)
        local a, b = realLook(...)                                -- the real look first: a real cast lands as always
        ST.LightKicks()
        return a, b
    end)
    return true
end

--- The staged kicks lit (after every look). Answers how many.
function ST.LightKicks()
    local RD, KG = NS.RD, NS.KG
    if not (ST.kicking and ST.units and RD and RD.BogeyAlpha) then return 0 end
    local n = 0
    ST.litKicks = ST.litKicks or {}
    for _, k in ipairs(ST.mineKicks or ST.KICKS) do
        local sp = ST.BoxOf(ST.units[k.who])
        local b = sp and sp.bogey
        if b and b.face and sp.kick and sp.tok == kickTok(sp.unit) and RD.Sw("kicks") and b:IsShown() then
            RD.BogeyAlpha(b, 1, RD.COL.bogey)
            if KG and KG.Paint then pcall(KG.Paint, b.face, sp.tok, b.px or b.GetWidth and b:GetWidth()) end
            pcall(RD.CastStrip, sp, true)
            ST.litKicks[sp] = true
            n = n + 1
        end
    end
    return n
end

--- The staged kicks out (Clear, after the real functions are back): the face, the shield, the cast bar.
function ST.UnlightKicks()
    local RD = NS.RD
    local n = 0
    for sp in pairs(ST.litKicks or {}) do
        local b = sp.bogey
        if b and b.face and RD and RD.BogeyAlpha then
            RD.BogeyAlpha(b, 0)
            if b.face.guard then b.face.guard:SetAlpha(0) end
        end
        if sp.castStrip then sp.castStrip:SetAlpha(0) end
        n = n + 1
    end
    ST.litKicks = nil
    return n
end

-- ------------------------------------------------------------------ the Chain Heal path (held bright)

--[[ THE BOLT. The real drawing code (RD.BounceDraw) across three pretend boxes, the crits starred; it fades by itself over
  RD.BOUNCE_HOLD (1.5 s, shorter than the studio's wait), so the stage stops its fade and holds it at full. The sounds are
  switched off for the stage (`bsound`, read only). Clear hides it. ]]
ST.BOLT = { 2, 4, 3 }                    -- the tank, the low rogue, the paladin (places in ST.units): three boxes, gold
ST.BOLT_CRIT = { [2] = true, [4] = true }
ST.STAR_PX = 24

--- Draw the path and hold it. Answers the bolt's layer, or nil, why.
function ST.Bolt()
    local RD = NS.RD
    if not (RD and RD.BounceDraw and ST.units) then return nil, "no Chain Heal path to draw" end
    local path, crit = {}, {}
    for _, i in ipairs(ST.BOLT) do
        local sp = ST.BoxOf(ST.units[i])
        if not sp then return nil, "a box on the path is missing" end
        path[#path + 1] = sp
        if ST.BOLT_CRIT[i] then crit[sp] = true end
    end
    ST.bolt = true                                     -- (Clear hides it, even after a draw that failed half way)
    local okD, n = pcall(RD.BounceDraw, path, crit)
    local fx = RD.bounceFx
    if not (okD and fx and n == #path) then return nil, "the path would not draw" end
    fx:SetScript("OnUpdate", nil)                      -- held at full for the picture (it would fade before the shot)
    fx:SetAlpha(1)
    fx:Show()
    for i = 1, fx.nStars or 0 do
        local s = fx.stars[i]
        if s then s:SetSize(ST.STAR_PX, ST.STAR_PX) end
    end
    return fx
end

-- ------------------------------------------------------------------ the shaman's deck (totems, trinkets, mana tools)

--[[ THE SHAMAN. The studio is a level 1 druid: no totems, no trinkets, no Mana Tide. The deck's shaman parts are armed by
  RD.ArmTools / RD.ArmTotems / RD.ArmTrinkets (out of a fight, at every layout) and painted from the game's totem slots and
  trinket cooldowns. The stage lets each ARM run as always (its secure clicks written for the real character), then
  DRESSES the same buttons for the picture - the fields the layout and the painters read (`macro`, `spell`, `absent`,
  `wordText`), the game's own icons, `Show` - and never writes a click: a pretend button clicks as the real one would
  (nothing, on a druid). The totem boxes' painters (RD.LearnTimers - which would write the save - and RD.PaintTimer) and the
  trinket chips' (RD.PaintTrinkets) are swapped whole: the game has nothing of the character's to show there, and a pretend
  countdown goes into the client's own Cooldown frames. Clear puts the functions back and lays the deck out again, so every
  arm runs for the real character (out of a fight; in one it waits, RD.pending); the pretend countdowns are cleared first.
  Icons: the game's own, asked by spell id (Forever's ids, read off Arn's saved totem bar) with the icon's path behind it. ]]
ST.SPELL = { ["Call of the Elements"] = 66842, ["Call of the Ancestors"] = 66843, ["Call of the Spirits"] = 66844,
             ["Totemic Call"] = 437009, ["Totemic Recall"] = 36936, ["Mana Spring Totem"] = 10496,
             ["Mana Tide Totem"] = 17359, ["Healing Stream Totem"] = 6377, ["Windfury Totem"] = 10613,
             ["Grace of Air Totem"] = 8835, ["Flametongue Totem"] = 8249 }
ST.ICON = {
    ["Mana Spring Totem"] = "Interface\\Icons\\Spell_Nature_ManaRegenTotem",
    ["Mana Tide Totem"] = "Interface\\Icons\\Spell_Frost_SummonWaterElemental",
    ["Healing Stream Totem"] = "Interface\\Icons\\INV_Spear_04",
    ["Windfury Totem"] = "Interface\\Icons\\Spell_Nature_Windfury",
    ["Grace of Air Totem"] = "Interface\\Icons\\Spell_Nature_InvisibilityTotem",
    ["Grounding Totem"] = "Interface\\Icons\\Spell_Nature_GroundingTotem",
    ["Strength of Earth Totem"] = "Interface\\Icons\\Spell_Nature_EarthBindTotem",
    ["Stoneskin Totem"] = "Interface\\Icons\\Spell_Nature_StoneSkinTotem",
    ["Tremor Totem"] = "Interface\\Icons\\Spell_Nature_TremorTotem",
    ["Flametongue Totem"] = "Interface\\Icons\\Spell_Nature_GuardianWard",
    ["Searing Totem"] = "Interface\\Icons\\Spell_Fire_SearingTotem",
}
-- the four totem boxes (the game's slots: 1 fire, 2 earth, 3 water, 4 air): what stands, how long it lasts, seconds left
-- (all four dropped by one Call 49 s ago)
ST.STANDING = {
    [4] = { name = "Windfury Totem", len = 120, left = 71 },
    [3] = { name = "Mana Spring Totem", len = 300, left = 251 },
    [2] = { name = "Strength of Earth Totem", len = 120, left = 71 },
    [1] = { name = "Flametongue Totem", len = 120, left = 71 },
}
-- the three Calls and what stands in each one's places (fire, earth, water, air)
ST.CALLS = {
    { name = "Call of the Elements", totems = { "Flametongue Totem", "Strength of Earth Totem", "Mana Spring Totem", "Windfury Totem" } },
    { name = "Call of the Ancestors", totems = { "Searing Totem", "Stoneskin Totem", "Healing Stream Totem", "Grace of Air Totem" } },
    { name = "Call of the Spirits", totems = { "Flametongue Totem", "Tremor Totem", "Mana Spring Totem", "Grounding Totem" } },
}
-- real game items, by id (their own icons from the client); the names here, so nothing waits on the item cache
ST.ITEMS = { [20503] = "Enamored Water Spirit", [11832] = "Burst of Knowledge", [19950] = "Zandalarian Hero Charm",
             [18820] = "Talisman of Ephemeral Power", [19395] = "Rejuvenating Gem", [17064] = "Shard of the Scale",
             [13444] = "Major Mana Potion", [8079] = "Conjured Crystal Water" }
ST.WORN = { [13] = 20503, [14] = 11832 }                -- the two trinkets on
ST.BAGS = { 19950, 18820, 19395, 17064 }                 -- the ones in the bags
ST.COOLING = { [14] = { len = 900, left = 412 } }       -- Burst of Knowledge used a while ago: its time in the word's place
ST.PRIO = { [13] = { 20503, 19395, 17064 }, [14] = { 19950, 18820, 11832 } }   -- the trinket list, best first
ST.POTION, ST.DRINK = 13444, 8079

local function secretV(v) return NS.Secret and NS.Secret(v) or false end
--- A spell's icon: the client's by id, else the icon's own path.
function ST.SpellIcon(name)
    local id, get = ST.SPELL[name], C_Spell and C_Spell.GetSpellTexture
    if id and get then
        local ok, t = pcall(get, id)
        if ok and t ~= nil and not secretV(t) then return t end
    end
    return ST.ICON[name]
end
--- An item's icon, from the client (instant, no cache needed).
function ST.ItemIcon(id)
    local get = C_Item and C_Item.GetItemIconByID
    if get then
        local ok, t = pcall(get, id)
        if ok and t ~= nil and not secretV(t) then return t end
    end
    local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if info then
        local ok, _, _, _, _, t = pcall(info, id)
        if ok and t ~= nil and not secretV(t) then return t end
    end
    return nil
end
local function clock() return (GetTime and GetTime()) or 0 end

--- A deck button dressed for the picture: what the layout and the painters read, and its icon. No click written.
local function dress(b, macro, spell, tex)
    if not b then return false end
    b.macro, b.spell = macro, spell
    if NS.RD.RealIcon then NS.RD.RealIcon(b, tex) end
    ST.dressed = ST.dressed or {}
    ST.dressed[b] = true
    return true
end

--- The trinket chips: both worn, one cooling (its time in the word's place), the client's own Cooldown frames.
function ST.PaintChips()
    local RD = NS.RD
    local n = 0
    for key, slot in pairs(RD.TRINKET_SLOTS or {}) do
        local b = RD[key]
        if b and ST.shaman and not b.absent then
            local c = ST.COOLING[slot]
            if c and b.num and b.num.SetCooldown then
                pcall(b.num.SetCooldown, b.num, clock() - (c.len - c.left), c.len)
                if RD.CenterNum then RD.CenterNum(b) end
                if b.cd and b.cd.SetCooldown then pcall(b.cd.SetCooldown, b.cd, clock() - (c.len - c.left), c.len) end
            elseif b.num and b.num.Clear then
                pcall(b.num.Clear, b.num)
            end
            if b.word then if c then b.word:Hide() else b.word:Show() end end
            b.cooling = nil                                 -- (no "back" flash for a pretend wait)
            if RD.TrinketReadyLook then RD.TrinketReadyLook(b, c and true or false) end
            b.cooling = c and true or false
            if b.food then b.food:SetVertexColor(1, 1, 1, 1) end
            n = n + 1
        end
    end
    return n
end

--- Swap the shaman's parts for the stage. Before ST.Deck, so its layout arms (and dresses) with them.
function ST.PretendShaman()
    local RD, CP, TR = NS.RD, NS.CP, NS.TR
    if not (RD and RD.ArmTools and RD.ArmTotems and RD.ArmTrinkets) then return false end
    ST.shaman = true
    local realTotems = realOf(RD, "ArmTotems")
    swap(RD, "ArmTotems", function(...)
        local a = realTotems(...)
        if fight() or not ST.shaman then return a end
        dress(RD.call, "/cast Call of the Elements", "Call of the Elements", ST.SpellIcon("Call of the Elements"))
        dress(RD.tcall, "/cast Totemic Call", "Totemic Call", ST.SpellIcon("Totemic Call"))
        dress(RD.recall, "/cast Totemic Recall", "Totemic Recall", ST.SpellIcon("Totemic Recall"))
        for _, b in ipairs({ RD.call, RD.tcall, RD.recall }) do if b then b.ringIcon = true b:Show() end end
        return a
    end)
    -- the boxes' remembered totems (the real one writes them into the save) and their countdowns (the game's slots)
    swap(RD, "LearnTimers", function()
        for _, t in ipairs(RD.timers or {}) do
            local s = ST.STANDING[t.slot]
            t.totem = s and s.name or nil
            if t.base then pcall(t.base.SetTexture, t.base, s and ST.SpellIcon(s.name) or nil) end
        end
        return true
    end)
    swap(RD, "PaintTimer", function(t)
        if not (t and t:IsShown()) then return false end
        local s = ST.STANDING[t.slot]
        pcall(t.icon.SetTexture, t.icon, s and ST.SpellIcon(s.name) or nil)
        if t.cd and s then pcall(t.cd.SetCooldown, t.cd, clock() - (s.len - s.left), s.len)
        elseif t.cd and t.cd.Clear then pcall(t.cd.Clear, t.cd) end
        return true
    end)
    local realTrinkets = realOf(RD, "ArmTrinkets")
    swap(RD, "ArmTrinkets", function(...)
        local a = realTrinkets(...)
        if fight() or not ST.shaman then return a end
        for key, slot in pairs(RD.TRINKET_SLOTS or {}) do
            local b, id = RD[key], ST.WORN[slot]
            if b and id then
                dress(b, "/use " .. slot, nil, ST.ItemIcon(id))
                b.absent, b.worn, b.item, b.mana, b.use = false, id, id, nil, nil
                b.wordText, b.wordPlain = RD.TrinketWord(ST.ITEMS[id]) or "TRINKET", RD.TrinketWord(ST.ITEMS[id], true)
                if b.word then b.word:SetText(b.wordText) end
                if b.face then b.face:SetAlpha(1) end
                if RD.SizeChip then RD.SizeChip(b) end
            end
        end
        RD.PaintTrinkets()
        return a
    end)
    swap(RD, "PaintTrinkets", function() return ST.PaintChips() end)
    local realTools = realOf(RD, "ArmTools")
    swap(RD, "ArmTools", function(...)
        local a = realTools(...)
        if fight() or not ST.shaman then return a end
        dress(RD.tide, "/cast Mana Tide Totem", "Mana Tide Totem", ST.SpellIcon("Mana Tide Totem"))
        dress(RD.reserve, "/cast Mana Spring Totem", "Mana Spring Totem", ST.SpellIcon("Mana Spring Totem"))
        dress(RD.potion, "/use item:" .. ST.POTION, nil, ST.ItemIcon(ST.POTION))
        dress(RD.fuel, "/use item:" .. ST.DRINK, nil, ST.ItemIcon(ST.DRINK))
        dress(RD.chaff, "/cast Grounding Totem", "Grounding Totem", ST.SpellIcon("Grounding Totem"))
        for _, b in ipairs({ RD.tide, RD.reserve, RD.potion, RD.fuel }) do if b then b.at = b.at or 0.5 end end
        if RD.potion then RD.potion.item = ST.POTION end
        if RD.fuel then RD.fuel.item = ST.DRINK end
        return a
    end)
    -- Mana Spring lights only when Mana Tide and the potion are spent: open for the picture
    swap(RD, "ReserveOpen", function() return true end)
    -- the Calls under CALL (CallPeek): what stands in each, from the list above; nothing chosen (no save read)
    if CP then
        swap(CP, "Sets", function()
            local out = {}
            for i, c in ipairs(ST.CALLS) do
                local set = { call = i, name = c.name, icon = ST.SpellIcon(c.name), totems = {} }
                for place, t in ipairs(c.totems) do
                    set.totems[place] = { id = ST.SPELL[t] or 0, name = (t:gsub(" Totem$", "")), icon = ST.SpellIcon(t) }
                end
                out[#out + 1] = set
            end
            return out
        end)
        swap(CP, "Chosen", function() return nil end)
    end
    -- the trinkets you carry and the list (the real list lives in the save; never read or written here)
    if TR then
        swap(TR, "Worn", function(slot) return ST.WORN[slot] end)
        swap(TR, "Owned", function()
            local out = { ST.WORN[13], ST.WORN[14] }
            for _, id in ipairs(ST.BAGS) do out[#out + 1] = id end
            return out
        end)
        swap(TR, "List", function(slot)
            local out = {}
            for i, id in ipairs(ST.PRIO[slot] or {}) do out[i] = id end
            return out
        end)
        swap(TR, "Name", function(id) return ST.ITEMS[id] end)
        local realIcon = realOf(TR, "Icon")
        swap(TR, "Icon", function(id) return ST.ItemIcon(id) or realIcon(id) end)
        -- while the pretend list is up nothing acts on it: no look puts a trinket on, no click changes the save
        for _, k in ipairs({ "Check", "Equip", "Pick", "SetIn", "Move" }) do
            swap(TR, k, function() return false end)
        end
    end
    if CP then
        swap(CP, "Choose", function() return nil, "studio" end)
        swap(CP, "Save", function() return nil, "studio" end)       -- (a held row would write the game's totem bar)
    end
    return true
end

--- The shaman's deck: a party, the totem row, the trinket chips and the mana tools, every icon bright.
ST.SW_SHAMAN = { totems = true, timers = true, smartlit = false, cbtns = false, ctimers = false, callpeek = true }
function ST.ShamanDeck()
    if fight() then return nil, "in a fight" end
    ST.PretendShaman()
    local f, why = ST.Deck("party", ST.SW_SHAMAN)
    if not f then return nil, why end
    local RD = NS.RD
    if not (RD.call and RD.call:IsShown() and RD.timers and RD.timers[1] and RD.timers[1]:IsShown()) then
        return nil, "the totem row would not lay out"
    end
    return f
end

--- A crop frame round the deck and a window hanging off it (`other`): the deck's left and right, the top and the bottom of
--- whichever reaches further (the client's own numbers; the deck's when it will not say).
function ST.CropWith(f, other)
    local c = ST.crop2
    if not c then
        c = CreateFrame("Frame", nil, UIParent)          -- draws nothing: only where the picture is cut
        ST.crop2 = c
    end
    local function num(fr, m)
        if type(fr[m]) ~= "function" then return nil end
        local ok, v = pcall(fr[m], fr)
        if ok and type(v) == "number" then return v end
        return nil
    end
    local top, bottom = f, f
    local ft = num(f, "GetTop")
    local ot = num(other, "GetTop")
    local fb = num(f, "GetBottom")
    local ob = num(other, "GetBottom")
    if ft and ot and ot > ft then top = other end
    if fb and ob and ob < fb then bottom = other end
    if not (fb and ob) then bottom = other end           -- (nothing placed yet: the window, which hangs under the deck)
    c:ClearAllPoints()
    c:SetPoint("LEFT", f, "LEFT", -4, 0)
    c:SetPoint("RIGHT", f, "RIGHT", 4, 0)
    c:SetPoint("TOP", top, "TOP", 0, 6)
    c:SetPoint("BOTTOM", bottom, "BOTTOM", 0, -6)
    c:Show()
    return c
end

--- Everything the shaman's stage put up, back (after the functions are): the countdowns cleared, the windows closed.
function ST.UnShaman()
    local RD, CP, TR = NS.RD, NS.CP, NS.TR
    for _, t in ipairs((RD and RD.timers) or {}) do
        if t.cd and t.cd.Clear then pcall(t.cd.Clear, t.cd) end
        if t.icon then pcall(t.icon.SetTexture, t.icon, nil) end
        if t.base then pcall(t.base.SetTexture, t.base, nil) end
        t.totem = nil
    end
    for key in pairs((RD and RD.TRINKET_SLOTS) or {}) do
        local b = RD[key]
        if b and ST.dressed and ST.dressed[b] then
            if b.num and b.num.Clear then pcall(b.num.Clear, b.num) end
            if b.cd and b.cd.Clear then pcall(b.cd.Clear, b.cd) end
            if b.word then b.word:Show() end
            if b.pink then b.pink:SetAlpha(1) end
            b.cooling = nil
        end
    end
    -- the dressed fields off (the re-layout's arms write the real ones back; a fight's waits for its end)
    for b in pairs(ST.dressed or {}) do b.macro, b.spell = nil, nil end
    ST.dressed = nil
    if CP and CP.Hide then pcall(CP.Hide) end
    if TR and ST.flyOpened then
        TR.flyOver = ST.flyOverWas
        if TR.CloseFly then pcall(TR.CloseFly, "studio") end
    end
    ST.flyOpened, ST.flyOverWas = nil, nil
    if ST.crop2 then ST.crop2:Hide() end
    ST.shaman = nil
end

--- The classic cells with a pretend group. Answers a crop frame round the header and the cells.
function ST.Classic(kind)
    local RD, FG = NS.RD, NS.FG
    if not (FG and FG.anchor and FG.Layout) then return nil, "the cells are not built yet" end
    if fight() then return nil, "in a fight" end
    remember()
    pretendGroup(kind, "classic")
    swap(FG, "Hidden", function() return false end)       -- shown for the picture, whatever /bish hide says (never written)
    if RD and RD.Active and RD.Active() and RD.frame then RD.shownFor = nil RD.frame:Hide() end
    if FG.RedressAll then pcall(FG.RedressAll) end
    local okL = FG.Layout()
    if not okL then return nil, "the cells would not lay out" end
    for _, f in ipairs(FG.frames or {}) do if f.unit and f:IsShown() then FG.Paint(f) end end
    if not FG.anchor:IsShown() then return nil, "the cells are hidden" end
    local c = ST.crop
    if not c then
        c = CreateFrame("Frame", nil, UIParent)          -- draws nothing: only where the picture is cut
        ST.crop = c
    end
    c:ClearAllPoints()
    local top = (FG.header and FG.header.IsShown and FG.header:IsShown()) and FG.header or FG.anchor
    c:SetPoint("TOPLEFT", top, "TOPLEFT", -4, 4)
    c:SetPoint("BOTTOMRIGHT", FG.anchor, "BOTTOMRIGHT", 4, -4)
    c:Show()
    return c
end

--- Everything back: the real functions, the lights out, the words hidden, the deck and the grid for the real group.
function ST.Clear()
    local RD, FG = NS.RD, NS.FG
    local was = ST.was
    unswap()
    ST.by, ST.units, ST.kind, ST.sw, ST.was = nil, nil, nil, nil, nil
    -- the kicks out and the bolt away (plain frames: allowed in a fight too); the kick buttons get their real spell back
    -- when the deck is laid out again below
    ST.kicking = nil
    ST.UnlightKicks()
    if ST.sparked then for _, w in ipairs(ST.sparked) do w:Hide() end ST.sparked = nil NS.SX.Calm() end
    for _, fr in ipairs(ST.likes or {}) do fr:Hide() end
    ST.said, ST.more, ST.judge, ST.wrong = nil, nil, nil, nil
    ST.UnShaman()                                  -- the shaman's countdowns cleared, the Calls and the trinkets put away
    if NS.DH and NS.DH.sample then NS.DH.sample = nil if not fight() then NS.DH.Reset() end end
    ST.UnClass()                                   -- your own class, book and settings
    if ST.bolt and RD and RD.bounceFx then
        RD.bounceFx:SetScript("OnUpdate", nil)
        RD.bounceFx:Hide()
    end
    ST.bolt = nil
    for _, w in pairs(ST.words or {}) do w:Hide() end
    if NS.BW and NS.BW.ClearAll then pcall(NS.BW.ClearAll) end
    if NS.TE then NS.TE.Unface() if NS.TE.bar and NS.TE.stands then NS.TE.Idle() end end
    if ST.crop then ST.crop:Hide() end
    if ST.cardOpened and NS.CU and NS.CU.Close then
        pcall(NS.CU.Close)
        NS.CU.tab = ST.cardTab                       -- the tab it opens on next time: the one it had
    end
    if ST.mouseOpened and NS.FM and NS.FM.win then NS.FM.win:Hide() end
    ST.cardOpened, ST.cardTab, ST.mouseOpened = nil, nil, nil
    if not was then return end
    if fight() then                                -- the deck and the grid are secure: they go back at the fight's end
        if RD then RD.pending = true end
        return
    end
    if RD and RD.frame then
        if was.deck then
            RD.shownFor = true
            RD.frame:Show()
            RD.Arm()
        else
            -- laid out again for the REAL group before it goes away (no box keeps a pretend person's token), as a deck
            -- left for classic is; then hidden
            local look = FG and FG.Look
            if FG then FG.Look = function() return "radar" end end
            RD.shownFor = true
            pcall(RD.Arm)
            if FG then FG.Look = look end
            RD.shownFor = nil
            RD.frame:Hide()
        end
    end
    if FG and FG.RedressAll then pcall(FG.RedressAll) end
    if FG and FG.Layout and FG.anchor then pcall(FG.Layout) end
end

ST.SHOTS = {
    { id = "deck-party", title = "The deck: a party",
      caption = "The deck with a party of five: health in class colours, mana in the name header, heals on their way in "
                .. "cyan, a red outline on the one about to die, and CURE across the one carrying a poison you can remove.",
      files = { "Studio.lua", "Radar.lua", "Engineer.lua", "DebuffCues.lua" }, wait = ST.WAIT,
      Stage = function() return ST.Deck("party") end },
    { id = "deck-boss-warning", title = "The deck: a boss warning",
      caption = "A boss warning on the deck: when the game's own boss warning names someone in your group, their box "
                .. "lights up - red for the big ones, with the warning's icon.",
      files = { "Studio.lua", "BossWarn.lua", "Radar.lua", "Engineer.lua" }, wait = ST.WAIT,
      Stage = function()
          local f, why = ST.Deck("party")
          if not f then return nil, why end
          local BW = NS.BW
          local sp = ST.BoxOf(ST.units[2])               -- the tank
          if not (BW and BW.Show and sp) then return nil, "no box to light" end
          if not BW.Show(sp, "red", ST.WARN_ICON, ST.WARN_HOLD) then return nil, "the light would not show" end
          BW.Tick(false)                                 -- held bright for the picture (the pulse would catch it dim)
          return f
      end },
    { id = "deck-kicks", title = "The deck: your interrupt",
      caption = "When someone's target starts casting, your interrupt lights up on their box with a red bar showing the "
                .. "cast - one click stops it. A shield and a grey bar mean that cast cannot be stopped.",
      files = { "Studio.lua", "Radar.lua", "Grid.lua", "Guard.lua", "Engineer.lua" }, wait = ST.WAIT,
      Stage = function()
          if fight() then return nil, "in a fight" end
          ST.PretendKicks()                              -- before the layout: the kick buttons arm with it
          local f, why = ST.Deck("party", { kicks = true, cast = true })
          if not f then return nil, why end
          if ST.LightKicks() < #ST.KICKS then return nil, "the kicks would not light" end
          return f
      end },
    { id = "deck-chain-heal", title = "The deck: Chain Heal's path",
      caption = "After your Chain Heal, a bolt runs across the boxes it landed on - gold when it reached all three, a star "
                .. "on each one that crit.",
      files = { "Studio.lua", "Radar.lua", "Engineer.lua" }, wait = ST.WAIT,
      Stage = function()
          local f, why = ST.Deck("party", { bounce = true, bsound = false })
          if not f then return nil, why end
          local fx, whyB = ST.Bolt()
          if not fx then return nil, whyB end
          return f
      end },
    { id = "deck-shaman", title = "The deck: a shaman's tools",
      caption = "The deck as a shaman: Call, Totemic Call and Recall in the middle with a timer for each totem standing, "
                .. "your trinkets with the time left on the one cooling, Mana Tide, your potion, Mana Spring and your drink "
                .. "in the blue box, and Grounding Totem beside them.",
      files = { "Studio.lua", "Radar.lua", "Engineer.lua", "Trinkets.lua" }, wait = ST.WAIT,
      Stage = function() return ST.ShamanDeck() end },
    { id = "deck-calls", title = "The deck: your Calls",
      caption = "Hold Shift over Call: every Call you know and the four totems set in it. Click one and Call drops that "
                .. "set from then on.",
      files = { "Studio.lua", "CallPeek.lua", "Radar.lua" }, wait = ST.WAIT,
      Stage = function()
          local f, why = ST.ShamanDeck()
          if not f then return nil, why end
          local CP = NS.CP
          if not (CP and CP.Show) then return nil, "no Calls panel" end
          swap(CP, "Over", function() return true end)  -- held open for the picture (the mouse is not on Call)
          if not CP.Show(true) or not (CP.frame and CP.frame:IsShown()) then return nil, "the Calls would not show" end
          return ST.CropWith(f, CP.frame)
      end },
    { id = "deck-trinket-swap", title = "The deck: swap a trinket",
      caption = "Hold Shift over a trinket on the deck: the others in your bags drop down - let go of Shift on one to put "
                .. "it on (in a fight, it goes on when the fight ends).",
      files = { "Studio.lua", "Trinkets.lua", "Radar.lua" }, wait = ST.WAIT,
      Stage = function()
          local f, why = ST.ShamanDeck()
          if not f then return nil, why end
          local TR, RD = NS.TR, NS.RD
          local chip = RD.trink1
          if not (TR and TR.OpenFly and chip and chip:IsShown()) then return nil, "no trinket on the deck" end
          if not ST.flyOpened then ST.flyOverWas = TR.flyOver end
          ST.flyOpened = true
          TR.flyOver = chip                              -- the column stays while the mouse is "on" the chip
          if not TR.OpenFly(chip) or not (TR.col and TR.col:IsShown()) then return nil, "the trinkets would not drop down" end
          return ST.CropWith(f, TR.col)
      end },
    { id = "trinket-list", title = "Your trinket list",
      caption = "Your trinket list: tick the trinkets for each slot and put them in order - out of a fight the deck wears "
                .. "the first one that is ready, so a trinket on its wait is swapped for the next.",
      files = { "Studio.lua", "Trinkets.lua", "Cues.lua" }, wait = ST.WAIT,
      Stage = function()
          local f, why = ST.ShamanDeck()
          if not f then return nil, why end
          local CU, TR = NS.CU, NS.TR
          if not (CU and CU.Open and CU.Card and TR) then return nil, "no trinket window" end
          local c = CU.Card()
          if not (c:IsShown() and CU.tab == "trinkets") then
              if not ST.cardOpened then ST.cardTab = CU.tab end
              CU.Open("trinkets")
              ST.cardOpened = true
          end
          if TR.Paint then TR.Paint() end
          if not c:IsShown() or CU.tab ~= "trinkets" then return nil, "the window would not open" end
          return c
      end },
    { id = "deck-raid", title = "The deck: a raid of twenty",
      caption = "The deck in a raid of twenty: a G1-G4 tag in each box's corner, the tanks on top, DEAD across a fallen "
                .. "player, and the boxes kept readable at raid size.",
      files = { "Studio.lua", "Radar.lua", "Engineer.lua" }, wait = ST.WAIT,
      Stage = function() return ST.Deck("raid") end },
    { id = "classic-raid", title = "Classic: a raid of twenty",
      caption = "The classic look: one cell per person, a column per group, health in class colours, how much each one "
                .. "still needs, and heals on their way.",
      files = { "Studio.lua", "Grid.lua" }, wait = ST.WAIT,
      Stage = function() return ST.Classic("raid") end },
    { id = "deck-switches", title = "The deck's window",
      caption = "One window for the deck: BARE, LEAN or FULL, a switch for every part, and tabs for your cues, debuffs "
                .. "and trinkets.",
      files = { "Studio.lua", "Cues.lua", "Radar.lua" }, wait = ST.WAIT,
      Stage = function()
          local f, why = ST.Deck("party")
          if not f then return nil, why end
          local CU = NS.CU
          if not (CU and CU.Open and CU.Card) then return nil, "no deck window" end
          local c = CU.Card()
          if not (c:IsShown() and CU.tab == "deck") then
              if not ST.cardOpened then ST.cardTab = CU.tab end
              CU.Open("deck")
              ST.cardOpened = true
          end
          if not c:IsShown() then return nil, "the window would not open" end
          return c
      end },
    { id = "mouse-binds", title = "Your mouse binds",
      caption = "Your mouse, your heals: drop a spell on any button - left, right, middle, two thumbs and the wheel, "
                .. "each with Shift, Ctrl or Alt - and a click on a name casts it.",
      files = { "Studio.lua", "MouseUI.lua", "Mouse.lua" }, wait = ST.WAIT,
      Stage = function()
          local FM = NS.FM
          if not (FM and FM.Window and FM.Toggle) then return nil, "no bind window" end
          if fight() then return nil, "in a fight" end
          local w = FM.Window()
          if not w:IsShown() then FM.Toggle() ST.mouseOpened = true end
          if not w:IsShown() then return nil, "the window would not open" end
          return w
      end },
}

--- The list for BiS Studio: copies of the words, the real functions (every Clear is ST.Clear).
function ST.Shots()
    local out = {}
    for _, s in ipairs(ST.SHOTS) do
        local files = {}
        for i, f in ipairs(s.files) do files[i] = f end
        out[#out + 1] = { id = s.id, title = s.title, caption = s.caption, files = files, wait = s.wait,
                          Stage = s.Stage, Clear = ST.Clear }
    end
    return out
end


-- ------------------------------------------------------------------ for the probe deck: what lights and what rolls
--[[ THE PROBES (28 Dec 2026; Arn: "do the probe for stuff like this i dont want to turn on every setting by hand"). Never in the
  gallery's list: BiSHealingAPI.StudioShots("probe"). The real layout, the real pieces, the real roll, over the pretend group; only
  the cure's light is ours (the game shows the real one, and only on a real debuff). Each says in Say() what it found. ]]
ST.TESTCURES = { none = {}, one = { { name = "Cleanse", types = { Magic = true } } },
                 two = { { name = "Cure Poison", types = { Poison = true } }, { name = "Cure Disease", types = { Disease = true } } } }

--- Interrupt (`kick`) and cures (`cures` = a key of ST.TESTCURES) lit on a pretend group.
function ST.Lit(kind, cures, kick)
    if fight() then return nil, "in a fight" end
    ST.PretendKicks()
    if not kick then
        swap(NS.FG, "KickSpell", function() return nil end)
        swap(NS.FG, "KickCast", function() return nil end)
    end
    local list = ST.TESTCURES[cures]
    swap(NS.FA, "Cures", function() return list end)
    local f, why = ST.Deck(kind, { kicks = true, cures = true, cast = true, resbar = true })
    if not f then return nil, why end
    ST.LightKicks()
    ST.likes = ST.likes or {}
    local n = 0
    for i, sp in ipairs(NS.RD.spokes) do
        local who = ST.Who(sp.unit)                                     -- (nobody cures the boss)
        for m, q in ipairs(sp.ru and sp.heal:IsShown() and not (who and who.foe) and sp.cures or {}) do
            if q.placed and q.want and (i + m) % 3 ~= 0 then
                n = n + 1
                local fr = ST.likes[n] or CreateFrame("Frame", nil, NS.RD.conLayer)
                ST.likes[n] = fr
                fr:EnableMouse(false)
                fr:SetFrameLevel(sp.heal:GetFrameLevel() + NS.RD.ROW_UP + 3)
                NS.RU.CureLike(fr, q)
                fr:Show()
            end
        end
    end
    ST.said = { ("%d cure lights, %d interrupts lit"):format(n, ST.CountLit()) }
    ST.more = ST.StripSays
    return f
end
--- A battleground (Whom.lua): made-up enemies, who is on whom, two of ours with enemies on them.
ST.FOES = { { "Vexmar", "PRIEST", 46 }, { "Skarn", "WARRIOR", 81 }, { "Dolgrin", "ROGUE", 70 }, { "Ulthas", "MAGE", 88 }, { "Brakka", "HUNTER", 59 } }
function ST.Whom(kind, spread)
    local WH = NS.WH
    if fight() then return nil, "in a fight" end
    local on, foeOf = { 1, 1, 3, 1, 2, 1, 3, 1, 4, 1, 2, 1, 5, 3, 1, 4, 0, 2, 1, 3 }, {}
    for i, k in ipairs(spread and { 1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5, 0, 1, 2 } or on) do foeOf[i] = k end
    local function of(tok)
        for i, u in ipairs(ST.units or {}) do if kickTok(u) == tok then return foeOf[(i - 1) % #foeOf + 1] end end
        return 0
    end
    swap(WH, "Here", function() return true end)
    swap(WH, "Foe", function(tok) local k = of(tok) if k == 0 then return false end return true, "foe" .. k end)
    swap(WH, "Name", function(tok) local f = ST.FOES[of(tok)] if f then return f[1], f[2] end end)
    swap(WH, "Fill", function(bar, tok) local f = ST.FOES[of(tok)] bar:SetMinMaxValues(0, 100) bar:SetValue(f and f[3] or 0) end)
    swap(WH, "Id", function(unit) return unit end)
    swap(WH, "Dead", function(unit) local p = ST.by and ST.by[unit] return p ~= nil and p.status == "DEAD" end)
    swap(WH, "Hits", function() local u = ST.units or {} return { [u[3] or 0] = 3, [u[4] or 0] = 2 } end)
    local f, why = ST.Deck(kind, { resbar = true, foerow = true, foetop = true, foejump = true, foeall = false })
    if not f then return nil, why end
    swap(WH, "on", true)
    WH.Look()
    local rows, gold, red = 0, 0, 0
    for _, sp in ipairs(NS.RD.spokes or {}) do
        if sp.foeBar and sp.foeBar:IsShown() then rows = rows + 1 if sp.foeBar.gold then gold = gold + 1 end end
        if sp.jumpTag and sp.jumpTag:IsShown() then red = red + 1 end
    end
    ST.said = { ("%d enemies in the rows, %d in gold, %d red numbers, the line says %s"):format(rows, gold, red, tostring(WH.count)) }
    return f
end

--- Who gets hit next (Tempo.lua): the first tank has the boss. "swing" = a steady beat near its end, "spell" = a cast at somebody.
ST.TEMPO = { gap = 2.4, heal = 1.5, secs = 3, fly = 0.7 }
function ST.Tempo(kind, what)
    local TE, T = NS.TE, ST.TEMPO
    if fight() then return nil, "in a fight" end
    swap(TE, "Here", function() return true end)
    swap(TE, "Heal", function() return T.heal, "Chain Heal" end)
    local f, why = ST.Deck(kind, { tempo = true, incoming = true, foetop = false, resbar = true })
    if not f then return nil, why end
    local tank, far
    for _, sp in ipairs(NS.RD.spokes or {}) do
        local p = sp.ru and not sp.pair and ST.by and ST.by[sp.unit]
        if p and p.role == "tank" then tank = tank or sp elseif p and p.status ~= "DEAD" and (p.hp or 100) > 50 then far = sp end
    end
    if not (TE.bar and TE.stands and tank and far) then return nil, "no line, or nobody to stand it on" end
    local now = GetTime()
    swap(TE, "heal", T.heal)
    swap(TE, "who", tank.unit) swap(TE, "sp", tank)
    if what == "spell" then
        local c = { at = now - 1.9, kind = "far", secs = T.secs, fly = T.fly, tok = "target", sp = far }
        swap(TE, "cast", c)
        TE.Scale(c)
        TE.Dress("Fireball", T.secs + T.fly, TE.Mark(T.secs + T.fly, T.heal, true), true)
        TE.bar.cover:SetValue(1.1)
        TE.Face(far, "player")
        if TE.face then
            TE.face.pic:SetTexture(NS.SpellPic and NS.SpellPic("Fireball") or "Interface\\Icons\\Spell_Fire_FlameBolt")
            TE.face.run:SetMinMaxValues(-T.fly, T.secs) TE.face.run:SetValue(1.1)
        end
    else
        TE.bar.cover:SetMinMaxValues(0, T.gap)
        TE.Dress(what == "listen" and "Listening" or "Next hit", T.gap, what ~= "listen" and TE.Mark(T.gap, T.heal) or nil, what ~= "listen")
        TE.bar.cover:SetValue(T.gap * 0.72)
    end
    ST.said = { ("the line %s, the green mark %s, the face %s"):format(TE.bar:IsShown() and "stands" or "is missing",
        TE.bar.mark:IsShown() and "stands" or "is off", TE.face and TE.face:IsShown() and "stands" or "is off") }
    return f
end
--- Combat text (Sparks.lua): a moment frozen, beside you and in the bars under the first four.
function ST.Sparks(kind)
    local SX = NS.SX
    if fight() then return nil, "in a fight" end
    swap(SX, "Role", function() return "heal" end)
    local f, why = ST.Deck(kind, { sparks = true, sparkrow = true, sparkdry = true, sparkstar = true, sparkschool = true, resbar = true, foerow = false })
    if not f then return nil, why end
    local n = 0
    for _, sp in ipairs(NS.RD.spokes or {}) do
        if sp.ru and not sp.pair and sp.foot and sp.foot.placed and n < 4 then
            local was = n
            if n == 0 then SX.Row(sp, "heal", true, 1240) elseif n == 1 then SX.Row(sp, "hit", false, 510)
            elseif n == 2 then SX.Row(sp, "dry", false, 3) else SX.Row(sp, "heal", false, 655) end
            n = was + 1
            if sp.spark then
                if sp.spark.short then sp.spark.short:Stop() end
                if sp.spark.long then sp.spark.long:Stop() end
                sp.spark:SetAlpha(1) sp.spark:Show()
                ST.sparked = ST.sparked or {}
                ST.sparked[#ST.sparked + 1] = sp.spark
            end
        end
    end
    SX.Pop("hit", false, 412, 4) SX.Pop("heal", true, 1240) SX.Pop("hit", true, 871, 16) SX.Pop("heal", false, 655) SX.Pop("miss", false, nil, nil, SX.MissWord("DODGE"))
    SX.Tick(0.1) SX.Tick(0.1)
    swap(SX, "Tick", function() end)                                -- (the moment stands still for the picture)
    ST.said = { ("%d numbers under people, beside you %s"):format(n, SX.f and SX.f:IsShown() and "seen" or "missing") }
    return f
end
--- What the game makes of the first lit cast bar (28 Dec, live: it was nowhere to be seen).
function ST.StripSays()
    for _, sp in ipairs(NS.RD.spokes or {}) do
        local b = ST.litKicks and ST.litKicks[sp] and not (ST.KickOf(sp.tok) or {}).shield and sp.castStrip
        if b then
            local function ask(fr, key) local ok, v = pcall(function() return fr[key](fr) end) return ok and NS.Plain(v) or nil end
            local function num(v) return type(v) == "number" and ("%.2f"):format(v) or tostring(v) end
            return ("cast bar: seen %s, alpha %s of %s, level %s over %s, %s x %s, value %s"):format(tostring(ask(b, "IsVisible")), num(ask(b, "GetAlpha")),
                num(ask(b, "GetEffectiveAlpha")), num(ask(b, "GetFrameLevel")), num(sp.foot and ask(sp.foot, "GetFrameLevel")), num(ask(b, "GetWidth")),
                num(ask(b, "GetHeight")), num(ask(b, "GetValue")))
        end
    end
    return "cast bar: none lit"
end
function ST.CountLit()
    local n = 0
    for _ in pairs(ST.litKicks or {}) do n = n + 1 end
    return n
end

--- The raid in a new order, laid out twice in a row as after a fight. `slow` = seconds a roll takes (nil = as it is).
function ST.Rolled(slow)
    local RO, RD = NS.RO, NS.RD
    local f, why = ST.Deck("raid", { roll = true })
    if not f then return nil, why end
    if slow then swap(RO, "SECS", slow) end
    swap(RO, "SAY", 30)
    local real, seen = realOf(RO, "Draw"), 0
    swap(RO, "Draw", function(...) if RO.n > 0 then seen = seen + 1 end return real(...) end)
    local at = {}                                                  -- (who is hurt least comes forward three places)
    for _, i in ipairs(RD.conOrder or {}) do
        local u = RD.spokes[i] and RD.spokes[i].unit
        local p = u and ST.by[u]
        if p and p.role ~= "tank" and not p.foe then at[#at + 1] = u end
    end
    for k = 1, #at - 3, 4 do
        local by, a, b, c, e = ST.by, at[k], at[k + 1], at[k + 2], at[k + 3]
        by[a], by[b], by[c], by[e] = by[e], by[a], by[b], by[c]
    end
    RD.Arm()
    local first = RO.n
    RD.Arm()
    ST.said = { ("boxes rolling %d, after a second layout %d, numbers %d"):format(first, RO.n, RO.nc) }
    ST.more = function() return "times drawn while rolling: " .. seen end
    return f
end

--[[ EVERY CLASS, ONE AFTER ANOTHER (29 Dec 2026; Arn: "The next probe we need to simulate all the class spells cause the Druid one
  I would have not catches that unless I play it"). The real deck, laid out by the real code, for a class this character is
  not: NS.UnitClass, the book (Mouse.lua) and the spell pictures answer for the pretend class, and the rows the game would
  fill with auras are filled by ST.Row with spells that do not exist. Looked over by itself (ST.Look). Whatever the
  deck writes while it stands (first binds, what it learned) is put back at Clear, and at logout.
  The ids: read off the game's own SpellName table, 29 Dec 2026 (first and last rank). ]]
ST.BOOKS = {
    SHAMAN = {
        ["Riptide"] = { 408521 }, ["Flame Shock"] = { 8050, 10447, 10448, 29228 }, ["Earth Shock"] = { 8042, 10414 }, ["Grounding Totem"] = { 8177 },
        ["Cure Poison"] = { 526 }, ["Cure Disease"] = { 2870 }, ["Water Shield"] = { 408510 }, ["Lightning Shield"] = { 324, 10432 }, ["Windfury Weapon"] = { 8232 },
        ["Chain Heal"] = { 1064, 10622, 10623 }, ["Healing Wave"] = { 331, 25357 }, ["Lesser Healing Wave"] = { 8004, 10468 }, ["Ancestral Spirit"] = { 2008, 20777 },
        ["Mana Tide Totem"] = { 16190 }, ["Water Walking"] = { 546 }, ["Water Breathing"] = { 131 },
    },
    PRIEST = {
        ["Renew"] = { 139, 10929, 25315 }, ["Power Word: Shield"] = { 17, 10901 }, ["Prayer of Mending"] = { 401859 }, ["Shadow Word: Pain"] = { 589, 10894 },
        ["Devouring Plague"] = { 2944, 19280 }, ["Holy Fire"] = { 14914, 15261 }, ["Silence"] = { 15487 }, ["Psychic Scream"] = { 8122, 10890 },
        ["Dispel Magic"] = { 527, 988 }, ["Abolish Disease"] = { 552 }, ["Inner Fire"] = { 588, 10952 }, ["Power Word: Fortitude"] = { 1243, 10938 },
        ["Divine Spirit"] = { 14752, 27841 }, ["Shadow Protection"] = { 976, 10958 }, ["Flash Heal"] = { 2061, 10917 }, ["Greater Heal"] = { 2060, 25314 },
        ["Resurrection"] = { 2006, 20770 }, ["Fear Ward"] = { 6346 }, ["Power Infusion"] = { 10060 }, ["Inner Focus"] = { 14751 },
    },
    DRUID = {
        ["Rejuvenation"] = { 774, 9841, 25299 }, ["Regrowth"] = { 8936, 9858 }, ["Wild Growth"] = { 408120 }, ["Moonfire"] = { 8921, 9835 },
        ["Insect Swarm"] = { 5570, 24977 }, ["Rake"] = { 1822, 9904 }, ["Rip"] = { 1079, 9896 }, ["Feral Charge (Bear)"] = { 16979 }, ["Bash"] = { 5211, 8983 },
        ["Remove Curse"] = { 2782 }, ["Abolish Poison"] = { 2893 }, ["Mark of the Wild"] = { 1126, 9885 }, ["Thorns"] = { 467, 9910 }, ["Omen of Clarity"] = { 16864 },
        ["Healing Touch"] = { 5185, 25297 }, ["Rebirth"] = { 20484, 20748 }, ["Innervate"] = { 29166 }, ["Tranquility"] = { 740, 9863 },
        ["Nature's Swiftness"] = { 17116 }, ["Barkskin"] = { 22812 }, ["Swiftmend"] = { 18562 },
    },
    PALADIN = {
        ["Light's Vigil"] = { 1310911 }, ["Oath of Light"] = { 1328548 }, ["Hammer of Justice"] = { 853, 10308 }, ["Repentance"] = { 20066 }, ["Cleanse"] = { 4987 },
        ["Purify"] = { 1152 }, ["Seal of Wisdom"] = { 20166, 20357 }, ["Seal of Light"] = { 20165, 20349 }, ["Devotion Aura"] = { 465, 10293 },
        ["Blessing of Wisdom"] = { 19742, 25290 }, ["Righteous Fury"] = { 25780 }, ["Holy Light"] = { 635, 25292 }, ["Flash of Light"] = { 19750, 19943 },
        ["Holy Shock"] = { 20473, 20930 }, ["Redemption"] = { 7328, 20773 }, ["Lay on Hands"] = { 633, 10310 }, ["Divine Favor"] = { 20216 },
        ["Divine Intervention"] = { 19752 },
    },
    MAGE = {
        ["Counterspell"] = { 2139 }, ["Polymorph"] = { 118, 12826 }, ["Remove Lesser Curse"] = { 475 }, ["Arcane Intellect"] = { 1459, 10157 },
        ["Mage Armor"] = { 6117, 22783 }, ["Frost Armor"] = { 168 },
    },
    WARLOCK = {
        ["Corruption"] = { 172, 25311 }, ["Bane of Agony"] = { 980, 11713 }, ["Immolate"] = { 348, 25309 }, ["Siphon Life"] = { 18265, 18881 },
        ["Death Coil"] = { 6789, 17926 }, ["Howl of Terror"] = { 5484, 17928 }, ["Devour Magic"] = { 19505, 19736 }, ["Demon Armor"] = { 706, 11735 },
        ["Unending Breath"] = { 5697 }, ["Spell Lock"] = { 19244, 19647 },
    },
    HUNTER = {
        ["Serpent Sting"] = { 1978, 25295 }, ["Scatter Shot"] = { 19503 }, ["Intimidation"] = { 19577 }, ["Aspect of the Hawk"] = { 13165, 25296 },
        ["Trueshot Aura"] = { 19506, 20906 },
    },
    ROGUE = {
        ["Rupture"] = { 1943, 11275 }, ["Garrote"] = { 703, 11290 }, ["Kick"] = { 1766, 1769 }, ["Gouge"] = { 1776, 11286 }, ["Kidney Shot"] = { 408, 8643 },
        ["Blind"] = { 2094 }, ["Poisons"] = { 2842 },
    },
    WARRIOR = {
        ["Rend"] = { 772, 11574 }, ["Pummel"] = { 6552, 6554 }, ["Shield Bash"] = { 72, 1672 }, ["Battle Shout"] = { 6673, 25289 }, ["Intimidating Shout"] = { 5246 },
    },
}
ST.CLASS_ORDER = { "DRUID", "PRIEST", "PALADIN", "SHAMAN", "MAGE", "WARLOCK", "HUNTER", "ROGUE", "WARRIOR" }
ST.LEFT = { 9, 3.4, 15, 1.6, 21 }                       -- seconds left on the pretend spells: calm, yellow, calm, red

--- That class's book as Mouse.lua keeps one, and its spells' ids by name.
function ST.Book(class)
    local names, ids = {}, {}
    for name, list in pairs(ST.BOOKS[class] or {}) do
        local e = { ranks = {}, seen = {}, ids = {} }
        for i, id in ipairs(list) do e.ids[i], e.ranks[i] = id, { rank = #list > 1 and "Rank " .. i or nil, index = i, spell = id } end
        names[name], ids[name] = e, list[#list]
    end
    return names, ids
end
--- What the pretend you has put on them: { { id, left, len } }. `heal` = on a friend, else on the enemy.
function ST.Auras(unit, heal)
    local DH, who = NS.DH, ST.Who(unit)
    if not (who and DH) or (heal and who.foe) or (not heal and not who.foe) or who.status == "DEAD" then return {} end
    local out, n = {}, 0
    for i, u in ipairs(ST.units or {}) do if u == unit then n = i end end
    for i, f in ipairs(heal and DH.Families() or DH.Harm()) do
        if not heal or n <= 2 or (n + i) % 3 ~= 0 then
            local id
            for x in pairs(f.ids) do if not id or x > id then id = x end end
            out[#out + 1] = { id = id, left = ST.LEFT[(n + i) % #ST.LEFT + 1], len = 24 }
        end
    end
    return out
end
local function best(auras, o)
    local fits = {}
    local want = o.candidateFilters and o.candidateFilters.includeSpellIDs
    for _, a in ipairs(auras) do if not want or want[a.id] then fits[#fits + 1] = a end end
    if o.sortMethod then table.sort(fits, function(a, b) return a.left < b.left end) end
    return fits
end
--- One pretend button: what the game's own would be told, done with one made-up aura.
local function button(row, a)
    local b = CreateFrame("Frame", nil, row)
    function b.SetIcon(_, t) pcall(function() t:SetTexture(C_Spell.GetSpellTexture(a.id)) end) end
    function b.SetDurationText(_, fs)
        fs:SetText(("%d"):format(math.ceil(a.left)))
        local DH = NS.DH
        local c = a.left <= DH.NOW and DH.RED or a.left <= DH.SOON and NS.EN.LINE_NOW or NS.RU.INK
        fs:SetTextColor(c[1], c[2], c[3], 1)
        row.texts[#row.texts + 1] = fs
    end
    function b.SetDurationBar(_, bar) bar:SetMinMaxValues(0, a.len) bar:SetValue(a.left) row.bars[#row.bars + 1] = bar end
    function b.SetDurationCooldown(_, cd) if cd.SetCooldown then cd:SetCooldown(clock() - (a.len - a.left), a.len) end end
    function b.SetApplicationCount(_, fs) pcall(fs.SetText, fs, "3") end
    row.shown[#row.shown + 1] = b
    return b
end
--- Stands where the game's row would (FA.NewRow), and answers what it is asked.
function ST.Row(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.shown, row.texts, row.bars = {}, {}, {}
    local nothing = function() end
    for _, k in ipairs({ "UpdateAllAuras", "SetFlowLayoutAxis", "SetFlowLayoutAnchorPoint", "SetFlowLayoutGrowthDirection", "SetFlowLayoutPadding" }) do row[k] = nothing end
    function row:SetUnit(u) self.of = u end
    function row:SetEnabled(on) self:SetShown(on and true or false) end
    local function auras(self, filter) return ST.Auras(self.of, not tostring(filter):find("HARMFUL")) end
    function row:AddAuraSlot(_, filter, o)
        local a = best(auras(self, filter), o)[1]
        if not a then return true end
        local b = button(self, a)
        if o.initializeFrame then o.initializeFrame(b) end
        return b
    end
    function row:AddAuraGroup(_, filter, o)
        local l = o.layout or {}
        for i, a in ipairs(best(auras(self, filter), o)) do
            if i > (o.maxFrameCount or 99) then break end
            local b = button(self, a)
            if o.initializeFrame then o.initializeFrame(b) end
            b:ClearAllPoints()
            b:SetSize(l.elementWidth or 10, l.elementHeight or 10)
            b:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", (i - 1) * ((l.elementWidth or 10) + (l.elementSpacing or 0)), 0)
        end
        return true
    end
    ST.rows[#ST.rows + 1] = row
    return row
end

-- the saved settings as they were, put back into the same tables
local function copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copy(v) end
    return out
end
local function back(t, was)
    for k in pairs(t) do if was[k] == nil then t[k] = nil end end
    for k, v in pairs(was) do
        if type(v) == "table" and type(t[k]) == "table" then back(t[k], v) else t[k] = v end
    end
end
local function forget()                                 -- what the modules keep about your class
    NS.FM.BookChanged()
    NS.RD.cueTex, NS.FG.kickSpell, NS.FG.backupSpell = {}, nil, nil
    NS.DH.Reset()
end
function ST.UnClass()
    if not NS.asClass then return false end
    NS.asClass, NS.asBook, NS.asIds, NS.FA.Pretend = nil, nil, nil, nil
    if ST.saved then back(NS.DB(), ST.saved) ST.saved = nil end
    if NS.TP then NS.TP.Swap(ST.top) ST.top = nil end
    ST.people = nil
    if not fight() then forget() end
    for _, r in ipairs(ST.rows or {}) do r:Hide() end
    ST.rows = nil
    return true
end
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:SetScript("OnEvent", function() ST.UnClass() end)
    ST.classEv = f
end

--- The deck of a class: `look` = how its spells show (DeckHots.lua), nil = the player's pick.
function ST.Class(class, look, kind)
    if fight() then return nil, "in a fight" end
    if not (NS.RU and NS.RU.On and NS.DH and ST.BOOKS[class]) then return nil, "not ready" end
    ST.UnClass()
    ST.saved = copy(NS.DB())
    ST.top = NS.TP and NS.TP.Swap() or nil
    ST.rows = {}
    NS.asClass, NS.FA.Pretend = class, ST.Row
    NS.asBook, NS.asIds = ST.Book(class)
    forget()
    local DH = NS.DH
    if look then swap(DH, "Picked", function() for _, l in ipairs(DH.LOOKS) do if l.key == look then return l end end end) end
    ST.people = {}
    for i, p in ipairs(ST.PEOPLE) do ST.people[i] = copy(p) end
    ST.people[1].class = class
    ST.people[4].word = nil
    ST.PretendKicks(true)
    local f, why = ST.Deck(kind or "party", { hotrow = true, dotrow = true, cast = true, resbar = true, timeline = true })
    if not f then ST.UnClass() return nil, why end
    ST.LightKicks()
    ST.said, ST.more, ST.wrong = { "" }, nil, nil
    ST.judge = function()                          -- (asked again when the picture is taken: the game has laid it all out by then)
        local good, bad = ST.Look()
        ST.said[1] = ("%s, %s: %s"):format(class, look or "your look", good)
        ST.wrong = #bad > 0 and bad or nil
        ST.more = function() return #bad > 0 and "WRONG: " .. table.concat(bad, "; ") or nil end
    end
    ST.judge()
    return f
end
--- Looks the staged deck over: what stands there in one line, and every fault found.
function ST.Look()
    local RD, RU, DH = NS.RD, NS.RU, NS.DH
    local M, bad, heals, harms = RU.sizes, {}, 0, 0
    local function edge(fr, k) local ok, v = pcall(fr[k], fr) v = ok and NS.Plain(v) return type(v) == "number" and v or nil end
    local function say(sp, what) bad[#bad + 1] = (tostring((ST.Who(sp.unit) or {}).name or sp.unit)) .. " " .. what end
    for _, sp in ipairs(RD.spokes or {}) do
        local on = (sp.en and sp.en.bar) or sp.heal
        for key, h in pairs({ dh = sp.dh, dd = sp.dd }) do
            local low, left, wide, scale = edge(on, "GetBottom"), edge(on, "GetLeft"), edge(on, "GetWidth"), edge(on, "GetEffectiveScale")
            for _, row in ipairs({ h.row, h.more }) do
                for i, b in ipairs(row.shown or {}) do
                    if row == h.row then if key == "dh" then heals = heals + 1 else harms = harms + 1 end end
                    local bl, br, bt = edge(b, "GetBottom"), edge(b, "GetRight"), edge(b, "GetTop")
                    if low and bl and scale then
                        local px = M.u
                        if h.look == "lines" then
                            if bt > low + px then say(sp, "a line lies on the health") end
                            if bl < low - M.brk * px - px / 2 then say(sp, "a line lies on the bar under it") end
                        else
                            if bl < low - px / 2 then say(sp, "a picture hangs over the bar under the health") end
                            if br > left + wide * RU.CLEAR + px then say(sp, "a picture stands too far right") end
                        end
                    end
                    if b.dh and b.dh.secs then
                        local w = edge(b.dh.secs, "GetStringWidth")
                        if w and w > h.plan.num * M.u then say(sp, "the seconds are wider than their ground") end
                    end
                end
            end
        end
    end
    -- the bars under it: no button on another
    local seen = {}
    if RU.Buttons then
        for _, g in ipairs(RU.Buttons() or {}) do
            for _, it in ipairs(g.items) do
                local b = it.b
                if b and b:IsShown() and not seen[b] then
                    local q = { edge(b, "GetLeft"), edge(b, "GetRight"), edge(b, "GetBottom"), edge(b, "GetTop") }
                    if q[1] and q[2] and q[3] and q[4] then
                        for _, o in pairs(seen) do
                            if q[1] < o[2] - 1 and o[1] < q[2] - 1 and q[3] < o[4] - 1 and o[3] < q[4] - 1 then bad[#bad + 1] = "two buttons on each other in the bars" end
                        end
                        seen[b] = q
                    end
                end
            end
        end
    end
    local n = 0
    for _ in pairs(seen) do n = n + 1 end
    if heals == 0 and #DH.Mine({ ru = true, unit = "player" }) > 0 then bad[#bad + 1] = "its heals over time are not there" end
    if harms == 0 and #DH.Harm() > 0 then bad[#bad + 1] = "its damage over time is not there" end
    local cures = {}
    for i, c in ipairs(NS.FA.Cures()) do cures[i] = c.name end
    return ("%d heal pictures, %d on the enemy, interrupt %s, cures %s, on top %s, %d buttons"):format(heals, harms, tostring(NS.FG.KickSpell() or "none"),
        #cures > 0 and table.concat(cures, " + ") or "none", NS.TP and NS.TP.stands and NS.TP.b.spell or "none", n), bad
end
--- Does the game put the soonest first? Your own buffs with a time, on your own box, against what they say out of a fight.
function ST.Sorted()
    if fight() then return nil, "in a fight" end
    local mine, get = {}, C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for i = 1, 40 do
        local ok, a = pcall(get or error, "player", i, "HELPFUL")
        if not ok or not a then break end
        local id, ends, icon = NS.Plain(a.spellId), NS.Plain(a.expirationTime), NS.Plain(a.icon)
        if id and ends and ends > 0 then mine[#mine + 1] = { id = id, ends = ends, icon = icon, name = NS.Plain(a.name) } end
    end
    if #mine < 2 then return nil, "it needs two buffs with a time on you: drink, eat or buff yourself, then play it again" end
    table.sort(mine, function(a, b) return a.ends < b.ends end)
    while #mine > NS.DH.KEEP do table.remove(mine) end
    local DH, list = NS.DH, {}
    for i, a in ipairs(mine) do list[#mine + 1 - i] = { key = "Mine" .. i, ids = { [a.id] = true } } end        -- (handed over the wrong way round)
    DH.Reset()
    DH.sample = list
    swap(DH, "Picked", function() return DH.LOOKS[1] end)
    local f, why = ST.Deck("party", { hotrow = true })
    if not f then DH.sample = nil return nil, why end
    ST.said, ST.wrong = { "" }, nil
    ST.judge = function()
        local sp = ST.BoxOf("player")
        local h = sp and sp.dh
        local b = h and h.slots and h.slots.Next
        local ok, got = pcall(function() return b.dcIcon:GetTexture() end)
        got = ok and NS.Plain(got) or nil
        local okT, secs = pcall(function() return b.dh.secs:GetText() end)
        ST.wrong = got and got ~= mine[1].icon and { "the game does not put the soonest first" } or nil
        ST.said[1] = ("look %s, soonest is %s (%s): the game shows %s, %s, says %s%s"):format(h and h.look or "none", tostring(mine[1].name), tostring(mine[1].icon), tostring(got),
            got == nil and "not readable" or got == mine[1].icon and "RIGHT" or "WRONG", tostring(okT and NS.Plain(secs) or "hidden"),
            DH.refused and ", refused: " .. DH.refused or "")
    end
    return f
end

ST.PROBES = {
    { id = "lit-kick", title = "Interrupt alone: the whole bar", Stage = function() return ST.Lit("party", "none", true) end },
    { id = "lit-cure", title = "One cure alone: the whole bar", Stage = function() return ST.Lit("party", "one", false) end },
    { id = "lit-half", title = "Interrupt and one cure: half and half", Stage = function() return ST.Lit("party", "one", true) end },
    { id = "lit-two", title = "Interrupt and two cures", Stage = function() return ST.Lit("party", "two", true) end },
    { id = "lit-raid", title = "The same on a raid's narrow boxes", Stage = function() return ST.Lit("raid", "two", true) end },
    { id = "whom", title = "A battleground: who everybody is on", Stage = function() return ST.Whom("raid") end },
    { id = "whom-spread", title = "The same, the team spread out", Stage = function() return ST.Whom("raid", true) end },
    { id = "whom-party", title = "The same with five", Stage = function() return ST.Whom("party") end },
    { id = "tempo-swing", title = "The boss's next hit, with a green line", Stage = function() return ST.Tempo("raid", "swing") end },
    { id = "tempo-spell", title = "A fireball on its way to somebody", Stage = function() return ST.Tempo("raid", "spell") end },
    { id = "tempo-party", title = "The same with five", Stage = function() return ST.Tempo("party", "spell") end },
    { id = "sparks", title = "Combat text, beside you and under people", Stage = function() return ST.Sparks("party") end },
    { id = "sparks-raid", title = "The same in a raid", Stage = function() return ST.Sparks("raid") end },
    { id = "roll-half", title = "A new order, halfway through the roll", wait = 1.5, Stage = function() return ST.Rolled(8) end },
    { id = "roll-said", title = "A new order, the numbers after it", wait = 1.5, Stage = function() return ST.Rolled() end },
}
--- Every class: `next` for all, the two other looks for the ones with several, a raid for the druid. { id, title, wait, Stage, Clear, Say }
function ST.Classes()
    local out = {}
    local function put(id, title, stage)
        out[#out + 1] = { id = id, title = title, wait = 1, Stage = stage, Clear = ST.Clear, Wrong = function() return ST.wrong end,
                          Say = function() if ST.judge then ST.judge() end return ST.said and ST.said[1], ST.more and ST.more() end }
    end
    for _, c in ipairs(ST.CLASS_ORDER) do put(c:lower(), c .. ": its spells on the deck", function() return ST.Class(c, "next") end) end
    for _, c in ipairs({ "DRUID", "PRIEST" }) do
        put(c:lower() .. "-pics", c .. ": every spell a picture", function() return ST.Class(c, "pics") end)
        put(c:lower() .. "-lines", c .. ": every spell a line", function() return ST.Class(c, "lines") end)
    end
    put("druid-raid", "DRUID in a raid", function() return ST.Class("DRUID", "next", "raid") end)
    put("sorted", "The soonest first, by the game", ST.Sorted)
    return out
end
--- The page of sounds, for the probe (2 Jan 2027): every clip tried on the game (let go of at once: a tick, no noise), every name read, then the page
--- with pretend picks. Nothing of yours is touched: HR.DB and the handing over are swapped while it stands.
function ST.Sounds()
    local HR, SP, TB = NS.HR, NS.SP, NS.TB
    local out, was = {}, { SP.sel, SP.tab, SP.shelf, SP.q, TB.page }
    local function put(id, title, wait, stage, say)
        out[#out + 1] = { id = id, title = title, wait = wait, Say = say, Stage = stage,
            Clear = function()
                if ST.tries then ST.tries:SetScript("OnUpdate", nil) end
                TB.Close() unswap()
                SP.sel, SP.tab, SP.shelf, SP.q, TB.page = was[1], was[2], was[3], was[4], was[5]
            end }
    end
    local function page(sel, tab, shelf, q)
        if fight() then return nil, "in a fight" end
        local db = { v = 1, folded = 1, order = {}, by = {} }
        swap(HR, "DB", function() return db end) swap(HR, "Arm", function() return 0 end) swap(HR, "Listen", function() end)
        for i, id in ipairs({ 1949, 139, 12294, 8936 }) do
            local e = HR.Spell(id)
            if e then db.order[#db.order + 1] = e.name db.by[e.name] = { id = id, ids = e.ids, kind = e.kind, when = "on", who = "all", words = i == 2 and { "name", "spell" } or { "name" }, clip = i > 1 and 569222 or nil } end
        end
        db.order[#db.order + 1] = "#gone" db.by["#gone"] = { moment = "gone", when = "on", who = "all", words = {} }
        SP.sel, SP.tab, SP.shelf, SP.q = sel == "#gone" and sel or sel and (HR.Spell(sel) or {}).name, tab, shelf or "Popular", q or ""
        if not TB.Show("sound") then return nil, "no glass in the game" end
        return TB.f
    end
    local function cut() local ok, c = pcall(TB.Cut, TB.f) return ok and (#c > 0 and "cut: " .. table.concat(c, " | ") or "no word cut") or "could not look" end
    local n, no = 0, {}
    put("clips", "Every clip tried on the game", 4, function()
        local all = HR.Clips()
        n, no = 0, {}
        ST.tries = ST.tries or CreateFrame("Frame", nil, UIParent)
        ST.tries:SetScript("OnUpdate", function(f)
            for _ = 1, 8 do
                n = n + 1
                local c = all[n]
                if not c then n = #all f:SetScript("OnUpdate", nil) return end
                local ok, plays, h = pcall(PlaySoundFile, c[3], "Master")
                if not (ok and plays) then no[#no + 1] = c[2] .. " " .. c[3] elseif h and StopSound then pcall(StopSound, h) end
            end
        end)
        return ST.tries
    end, function() return ("%d clips tried, %d the game does not play"):format(n, #no), #no > 0 and table.concat(no, ", ", 1, math.min(#no, 30)) or nil end)
    local ms, short
    put("names", "Every name of a buff or debuff", 0.3, function()
        HR.by, HR.list, HR.at, HR.full = nil, nil, nil, nil
        local t = debugprofilestop and debugprofilestop()
        HR.Fill(true)
        ms = t and debugprofilestop() - t or nil short = 0
        for _, id in ipairs(HR.nums) do local a = HR.Short(id) if not a then short = short + 1 end end
        return UIParent
    end, function() return ("%d numbers, %d names, %d without one, %.0f ms in one go"):format(#HR.nums, #HR.list, short or 0, ms or 0) end)
    for _, z in ipairs({ { "page", "The page: a clip and words", 139, "sounds" }, { "page-buffs", "What stands on you", 1949, "buffs" }, { "page-typed", "Typed: shield", 12294, "buffs", nil, "shield" }, { "page-moments", "The moments", "#gone", "moments" },
                         { "page-bags", "Your bags", 139, "bags" }, { "page-shelf", "Another shelf", 139, "sounds", "Creatures" }, { "page-new", "Nothing on it yet", nil, "buffs" } }) do
        put(z[1], z[2], 1, function() return page(z[3], z[4], z[5], z[6]) end, function() return cut() end)
    end
    return out
end
--- The probe deck's list: like ST.Shots, with Say() = the lines to note down.
function ST.Probes()
    local out = {}
    for _, s in ipairs(ST.PROBES) do
        out[#out + 1] = { id = s.id, title = s.title, wait = s.wait or 1, Stage = s.Stage, Clear = ST.Clear,
                          Say = function() return ST.said and ST.said[1], ST.more and ST.more() end }
    end
    return out
end
