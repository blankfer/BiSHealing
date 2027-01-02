--[[ GIVE IT TO EVERYBODY NEARBY (28 Dec 2026, Arn: "it'll be like a fidget spinner ... they could just spam click it. It'll try
  targeting the closest friendly player without it ... if they already have it, it'll skip to someone that doesn't have it"): Water
  Walking, Unending Breath, Water Breathing as one button of the mini action bars each. Press and press again:
    your target needs it      cast on them, and the game's own "nearest friendly player" picks the next in the same press
    you or your group         cast on whoever is missing it
    nobody known needs it     only the next nearest player is picked: no cast, no wait - so somebody who has it costs nothing
  An addon may not pick a target; the player's press may (/targetnearestfriendplayer), which is why nothing here goes by itself. While
  the last cast still blocks the next one a press does nothing, so nobody is walked past. Never in a fight: every line says so
  ([nocombat]), a healer's target is their own then. Left out: somebody flagged for PvP while you are not (it would flag you), and a
  stranger in a fight (it would pull you in).
  YOUR CLASS'S OWN BUFFS WALK TOO (the same night: "as I run around in my druid, I can just keep spamming that button and it'll try
  and buff people with Mark of the Wild ... the highest rank possible for their level"): GF.Walk, asked by the class button once
  your group has it. Out in the world only: inside a dungeon, a raid or a battleground a press never changes your target. ]]
local _, NS = ...
local GF, RD, FU, CR, RU = {}, NS.RD, NS.FU, NS.CR, NS.RU
NS.GF = GF

-- one rank each, ten minutes long; `needs`, `item` = what one cast uses up
GF.LIST = {
    { key = "walk", name = "Water Walking", ids = { 546 }, learn = { 28 }, dur = 600, who = "all", needs = "Fish Oil", item = 17058 },
    { key = "breath", name = "Unending Breath", ids = { 5697 }, learn = { 16 }, dur = 600, who = "all" },
    { key = "air", name = "Water Breathing", ids = { 131 }, learn = { 22 }, dur = 600, who = "all", needs = "Shiny Fish Scales", item = 17057 },
}
GF.LEFT = 60                                          -- under a minute left counts as not having it
GF.WAIT = 2                                           -- a change heard: looked at once this much later
GF.PLATES = 12                                        -- so many name plates are asked at most
GF.LOOK = "/targetnearestfriendplayer [nocombat]"

local at
for i, s in ipairs(RD.SW) do if s.key == "ctimers" then at = i end end
table.insert(RD.SW, (at or #RD.SW) + 1, { key = "handout", group = "CLASS ROW", name = "Give to people nearby", off = true, layout = true,
    tip = "Your buff buttons (Mark of the Wild, Fortitude...) go on to strangers once your group has the buff, and Water Walking, Unending Breath, Water Breathing get a button. Keep pressing: each press is the next player near you without it. Out in the world, never in a fight." })
RD.SW_OFF.handout = true
local forMe = RD.SwForMe
function RD.SwForMe(s)
    if s and s.key == "handout" then return RU.On() and (#GF.Known() > 0 or GF.HasBuffs()) end
    return forMe(s)
end

local function combat() return InCombatLockdown and InCombatLockdown() and true or false end
local function yes(f, ...)
    if type(f) ~= "function" then return false end
    local ok, v = pcall(f, ...)
    return ok and NS.Plain(v) == true
end

--- A buff of your class that may go to anybody (Buffs.lua's families; the ones for tanks only stay home)?
function GF.HasBuffs()
    for _, d in ipairs(CR.Buttons()) do if d.kind == "buff" and d.fam.who ~= "tank" then return true end end
    return false
end
--- Out in the world: only there may a press pick another target.
function GF.Outside()
    if not IsInInstance then return true end
    local ok, inside = pcall(IsInInstance)
    return ok and NS.Plain(inside) == false
end
local function inGroup(u)
    return yes(UnitIsUnit, u, "player") or yes(UnitInParty, u) or yes(UnitInRaid and function(x) return UnitInRaid(x) ~= nil end, u)
end
--- A stranger you had better leave alone just now?
function GF.Leave(unit)
    return (yes(UnitIsPVP, unit) and not yes(UnitIsPVP, "player")) or (yes(UnitAffectingCombat, unit) and not inGroup(unit))
end

function GF.Known()
    local out = {}
    for _, f in ipairs(GF.LIST) do if FU.Knows(f) then out[#out + 1] = f end end
    return out
end
--- The bars' buttons: { { kind = "give", key, fam }, ... }
function GF.Buttons()
    local out = {}
    if not RD.Sw("handout") then return out end
    for _, f in ipairs(GF.Known()) do out[#out + 1] = { kind = "give", key = f.key, fam = f } end
    return out
end

--- Could this person use it now? What the game does not say is a no. `seen` = a player whose name plate shows: there, online.
function GF.Needs(unit, fam, seen)
    if not seen and not yes(UnitExists, unit) then return false end
    if unit ~= "player" then
        if not seen and not (yes(UnitIsPlayer, unit) and yes(UnitIsConnected, unit)) then return false end
        if not yes(UnitCanAssist, "player", unit) or yes(UnitIsDeadOrGhost, unit) then return false end
        if GF.Leave(unit) then return false end
        local ok, near = pcall(C_Spell and C_Spell.IsSpellInRange or IsSpellInRange, fam.name, unit)
        near = ok and NS.Plain(near)
        if near ~= true and near ~= 1 then return false end
    end
    local left = FU.Left(unit, fam)
    return left ~= nil and left < GF.LEFT
end

--- Who gets the next press: your target, then you and your group; nil = nobody we know of.
function GF.Next(fam)
    if combat() then return nil end
    if not yes(UnitIsUnit, "target", "player") and GF.Needs("target", fam) then return "target" end
    for _, u in ipairs(FU.People()) do if GF.Needs(u, fam) then return u end end
    return nil
end

--- How many near you could use it: you, your group, and everybody whose name plate shows.
function GF.Count(fam)
    if combat() then return 0 end
    local n, plates, group = 0, 0, FU.People()
    local raid = group[1] and group[1]:find("^raid") or (group[2] and group[2]:find("^raid"))
    local function mine(u)
        if yes(UnitIsUnit, u, "player") then return true end
        if raid then return yes(UnitInRaid and function(x) return UnitInRaid(x) ~= nil end, u) end
        return #group > 1 and yes(UnitInParty, u)
    end
    for _, u in ipairs(group) do if GF.Needs(u, fam) then n = n + 1 end end
    local ok, list = pcall(C_NamePlate and C_NamePlate.GetNamePlates or function() end)
    for i, p in ipairs(ok and type(list) == "table" and list or {}) do
        if i > GF.PLATES then break end
        local okU, u = pcall(function() return p.unitToken or p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit) end)
        u = okU and NS.Plain(u) or nil
        if type(u) == "string" and yes(UnitIsPlayer, u) and not mine(u) then
            plates = plates + 1
            FU.Forget(u)                                  -- (a plate's token goes to somebody else)
            if GF.Needs(u, fam, true) then n = n + 1 end
        end
    end
    if plates == 0 and not mine("target") and GF.Needs("target", fam) then n = n + 1 end
    return n
end

--- Is the last cast still in the way?
function GF.Busy(fam)
    local get = C_Spell and C_Spell.GetSpellCooldown
    local ok, a, b = pcall(get or GetSpellCooldown or function() end, fam.name)
    if not ok then return false end
    if type(a) == "table" then a, b = a.startTime, a.duration end
    a, b = NS.Plain(a), NS.Plain(b)
    return type(a) == "number" and type(b) == "number" and a > 0 and a + b > ((GetTime and GetTime()) or 0)
end
--- Mana and reagent there? Only a plain no is a no.
function GF.Can(fam)
    local ok, can = pcall(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell or function() return true end, fam.name)
    return not (ok and NS.Plain(can) == false)
end

--- What it uses up, in your bags: a number, nil = it uses nothing or the game does not say. THIS is the number on its button (29 Dec 2026,
--- Arn: "says i have 20 on both i have 0" - it was how many people could use it; every other number on the bars is what you carry).
GF.RED = { 1, 0.251, 0.220 }                          -- art
function GF.Stock(fam)
    local get = C_Item and C_Item.GetItemCount or GetItemCount
    if not (fam.item and get) then return nil end
    local ok, n = pcall(get, fam.item)
    n = ok and NS.Plain(n)
    return type(n) == "number" and n or nil
end

--- The next press, as a macro: "" = it does nothing. Second answer: who.
function GF.Macro(fam)
    local unit = GF.Next(fam)
    local look = GF.Outside() and GF.LOOK or nil
    if not unit then return look or "", nil end
    if GF.Busy(fam) or not GF.Can(fam) then return "", unit end
    return "/cast [@" .. unit .. ",nocombat] " .. fam.name .. (unit == "target" and look and "\n" .. look or ""), unit
end

--- A class button's press (ClassRow.lua aims it: `unit` = who it picked, `m` = its macro): the same, going on to strangers.
function GF.Walk(fam, unit, rank, m)
    if fam.who == "tank" or not RD.Sw("handout") or not GF.Outside() then return m end
    if unit == nil then return GF.LOOK end
    if unit ~= "target" then return m end                 -- your own group first, as ever
    if GF.Leave("target") then return GF.LOOK end
    if GF.Busy(fam) or not GF.Can(fam) then return nil end
    return "/cast [@target,nocombat] " .. (NS.FM.Cast and NS.FM.Cast(fam.name, rank) or fam.name) .. "\n" .. GF.LOOK
end

--- Aim one button (out of a fight only): at every press, and when something changed.
function GF.Aim(b, press)
    local fam = b and b.def and b.def.fam
    if not fam or combat() then return false end
    local m, unit = GF.Macro(fam)
    if m ~= b.m1 then
        b:SetAttribute("*type1", "macro")
        b:SetAttribute("*macrotext1", m)
        b.m1 = m
    end
    b.unit = unit
    if not b.picTex then
        local ok, t = pcall(NS.SpellPic, fam.name)
        b.picTex = ok and NS.Plain(t) or nil
        b.pic:SetTexture(b.picTex)
    end
    if press then return true end                         -- (a press asks no more than it must)
    b.many = GF.Count(fam)
    b.face:SetAlpha((unit or b.many > 0) and GF.Can(fam) and 1 or (RD.Faded and RD.Faded() or 0.2))
    local says = GF.Stock(fam)
    if says == nil and not fam.item and b.many > 0 then says = b.many end        -- (it uses nothing up: how many could use it)
    says = says or ""
    if says ~= b.manyWas then
        b.manyWas = says
        if b.manyText then
            local c = says == 0 and GF.RED or RU.INK
            b.manyText:SetTextColor(c[1], c[2], c[3], 1)
            b.manyText:SetText(says)
            b.manyBack:SetShown(says ~= "")
        end
    end
    return true
end

--- Its dress on the bars: the number bottom right, on solid ground.
function GF.Dress(b, M)
    if not b.manyText then
        b.manyBack = b.face:CreateTexture(nil, "OVERLAY", nil, 1)
        RU.Fill(b.manyBack, RU.GROUND)
        b.manyText = b.face:CreateFontString(nil, "OVERLAY", nil, 2)
        b.manyText:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -M.u, 0)
        b.manyBack:SetPoint("TOPLEFT", b.manyText, "TOPLEFT", -M.u, 0)
        b.manyBack:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    end
    RU.Letters(b.manyText, M, RU.LEAST)
    b.manyWas = nil
    GF.live = true
    GF.Aim(b)
end

function GF.Tip(b)
    local fam = b.def.fam
    NS.RD.TipAt(b, "ANCHOR_TOP")
    GameTooltip:AddLine(fam.name:upper())
    if combat() then GameTooltip:AddLine("Not in a fight.", 1, 1, 1, true)
    elseif GF.Stock(fam) == 0 then GameTooltip:AddLine("You have no " .. fam.needs .. ". Each cast uses one.", 1, 1, 1, true)
    elseif not GF.Can(fam) then GameTooltip:AddLine("You cannot cast it right now.", 1, 1, 1, true)
    else GameTooltip:AddLine("Keep pressing: each press goes to the next player near you who does not have it.", 1, 1, 1, true) end
    if fam.item and (b.many or 0) > 0 and not combat() then GameTooltip:AddLine(b.many .. " near you could use it.", 0.8, 0.8, 0.8, true) end
    GameTooltip:Show()
end

local function shown(fn)
    local any
    for _, f in ipairs(GF.LIST) do
        local b = CR.btn[f.key]
        if b and b:IsShown() then any = true fn(b) end
    end
    return any or false
end
function GF.AimAll()
    if not GF.live or combat() then return false end
    GF.live = shown(GF.Aim)
    return GF.live
end
--- Something changed: looked at once, a moment later. Nothing while no such button stands.
function GF.Soon()
    if not GF.live or GF.armed or combat() or not (C_Timer and C_Timer.After) then return false end
    GF.armed = true
    C_Timer.After(GF.WAIT, function() GF.armed = nil GF.AimAll() end)
    return true
end
local change, target = FU.OnChange, FU.OnTarget
function FU.OnChange(...) if change then change(...) end GF.Soon() end
function FU.OnTarget(...)                             -- another target: aimed at once, so the next press sees them
    if target then target(...) end
    if GF.live and not combat() then shown(function(b) GF.Aim(b, true) end) end
end
GF.events = CreateFrame("Frame")
GF.events:RegisterEvent("PLAYER_REGEN_DISABLED")
GF.events:RegisterEvent("BAG_UPDATE_DELAYED")          -- (bought or used up: the number says so)
GF.events:SetScript("OnEvent", function(_, e)
    if e == "BAG_UPDATE_DELAYED" then GF.Soon() return end
    if GF.live then shown(function(b) b.face:SetAlpha(RD.Faded and RD.Faded() or 0.2) end) end
end)
