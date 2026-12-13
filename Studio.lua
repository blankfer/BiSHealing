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
    { name = "Brightwater", class = "SHAMAN",  role = "heal",   hp = 92,  power = 64, maxhp = 3900 },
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
        for k, v in pairs(ST.PEOPLE[i]) do p[k] = v end
        by[u] = p
    end
    by.target = { name = ST.FOE.name, hp = ST.FOE.hp, foe = true }
    local tank = by[units[2]]
    by.targettarget = { name = tank.name, class = tank.class, role = tank.role, hp = tank.hp, power = tank.power, maxhp = tank.maxhp }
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
ST.RealOf = realOf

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
    if not (EN.HeadManaOn() and (e.headH or 0) > 0 and ptype and not p.foe and p.status ~= "DEAD") then
        hm:Hide()
        return false
    end
    local c = (ptype == 1 and EN.HRAGE_COL) or (ptype == 3 and (cls == "ROGUE" and EN.HENERGY_ALT or EN.HENERGY_COL))
        or (EN.HMANA_TINT[cls] and EN.HMANA_ALT) or EN.HMANA_COL
    hm:SetStatusBarColor(c[1], c[2], c[3], c[4])
    hm:SetMinMaxValues(0, 100)
    hm:SetValue(p.power or 0)
    local room = not (RD and RD.BoxHas) or RD.BoxHas(sp, "tags")
    local t = sp.deckTag
    local corner = (t and t.group and t.group.IsShown and t.group:IsShown() and RD and RD.CORNER_W) or 0
    if room and not EN.PctFits(sp, sp.deckW, corner) then room = false end
    hm.pct:ClearAllPoints()
    hm.pct:SetPoint("RIGHT", hm, "RIGHT", -2 - corner, 0)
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

--- A deck box's word across the bar (DebuffCues' own DC.Word - the plate and the word the client shows on a real debuff).
function ST.Word(sp, key)
    local DC = NS.DC
    if not (DC and DC.Word and sp and sp.deckPlate) then return nil end
    local def
    for _, w in ipairs(DC.WORDS or {}) do if w.key == key then def = w end end
    if not def then return nil end
    ST.words = ST.words or {}
    local bar = DC.Bar(sp)
    local bw = bar and bar.GetWidth and bar:GetWidth() or 0
    local w = ST.words[sp]
    if w and w.bw ~= bw then w:Hide() w = nil end
    if not w then
        w = DC.Word(sp.deckPlate, sp, def.word, def.col, def.rank)
        w.bw = bw
        ST.words[sp] = w
    end
    w.text:SetText(def.word)
    w:Show()
    return w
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
local function pretendGroup(kind, look, extra)
    local FG, RD, EN = NS.FG, NS.RD, NS.EN
    local units, by = ST.Cast(kind)
    ST.units, ST.by, ST.kind = units, by, kind
    local sw = {}
    for k, v in pairs(ST.SW) do sw[k] = v end
    if kind == "raid" then for k, v in pairs(ST.SW_RAID) do sw[k] = v end end
    for k, v in pairs(extra or {}) do sw[k] = v end              -- one shot's own switches (the kicks' cast bars, the bolt)
    ST.sw = sw
    swap(FG, "Look", function() return look end)
    swap(RD, "DeckSort", function() return "tanks" end)      -- the tanks on top, whatever this character sorts by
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
    swap(RD, "BoxName", function(unit)
        local p = ST.Who(unit)
        if p then return upperFirst(p.name) end
        return realBoxName(unit)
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
        if r and p then ST.PaintBox(sp, p) end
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
        if plate.edgeHold then plate.edgeHold:SetAlpha(1) end
        return col ~= RD.DIM
    end)
    local realRangeEN, realRangeFG = realOf(EN, "PaintRange"), realOf(FG, "PaintRange")
    swap(EN, "PaintRange", function(sp, unit, ...)
        local box = sp and sp.en and sp.en.box
        if box and ST.Who(unit or sp.unit) then box:SetAlpha(1) return 1 end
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
function ST.Deck(kind, extra)
    local RD, FG = NS.RD, NS.FG
    if not (RD and RD.Build and RD.Arm and FG and FG.anchor) then return nil, "the deck is not built yet" end
    if fight() then return nil, "in a fight" end
    remember()
    pretendGroup(kind, "radar", extra)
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
    for _, k in ipairs(ST.KICKS) do
        local u = units[k.who]
        if u and kickTok(u) == tok then return k end
    end
    return nil
end

--- Swap the interrupt and the casts for the stage. Called BEFORE ST.Deck, so its layout arms with them.
function ST.PretendKicks()
    local FG, RD, KG = NS.FG, NS.RD, NS.KG
    if not (FG and RD) then return false end
    ST.kicking = true
    swap(FG, "KickSpell", function() return ST.KICK_SPELL end)
    swap(FG, "KickCast", function() return ST.KICK_SPELL end)
    swap(FG, "KickIcon", function() return ST.KICK_ICON end)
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
        b:SetAlpha(1)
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
    for _, k in ipairs(ST.KICKS) do
        local sp = ST.BoxOf(ST.units[k.who])
        local b = sp and sp.bogey
        if b and b.face and sp.kick and sp.tok == kickTok(sp.unit) and RD.Sw("kicks") and b:IsShown() then
            RD.BogeyAlpha(b, 1, RD.COL.bogey)
            if KG and KG.Paint then pcall(KG.Paint, b.face, sp.tok, b.GetWidth and b:GetWidth()) end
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
    if ST.bolt and RD and RD.bounceFx then
        RD.bounceFx:SetScript("OnUpdate", nil)
        RD.bounceFx:Hide()
    end
    ST.bolt = nil
    for _, w in pairs(ST.words or {}) do w:Hide() end
    if NS.BW and NS.BW.ClearAll then pcall(NS.BW.ClearAll) end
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
