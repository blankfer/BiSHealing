--[[ BiSHealing / ClassRow.lua (NS.CR) - THE CLASS ROW: the totem row's twin for druids, priests and paladins (6 Dec 2026).

  Arn, 6 Dec: "the same way that the shaman gets a totem row lets do a row for the druids and the other classes with they
  spells that a healer will need" - "stuff like tranquility etc" - "and barkskin and natures swiftness too" - paladin
  blessings stay with Pally Power, "seals can stay" - "shift click like the totems drop down menu". He picked A of
  https://claude.ai/artifact/RN2HUnbHM3cse9xUKc6xer : the buttons you hand out in the middle, your big cooldowns in long
  boxes either side with the game's own countdown.

  THE SPELLBOOK DECIDES, NEVER THE CLASS (Buffs.lua's rule): a spell you have not learned is not on the row. So a druid gets
  Mark of the Wild + Thorns and Innervate / Tranquility / Nature's Swiftness | Barkskin / Rebirth; a priest Fortitude, Divine
  Spirit, Shadow Protection and Fear Ward / Power Infusion | Inner Focus; a paladin his Seal + Oath of Light and Lay on Hands /
  Divine Favor | Divine Intervention. A shaman has none of these: no row (the totem row is his).

  THE BUTTONS (middle). A buff button (Buffs.lua's families) casts on the best person - FU.Target: missing first, then least
  time left; Thorns the tank, then you, then the rest. Its OUTLINE (FU.Judge): amber at 10% of the buff left, red at 1% or
  missing (Thorns: on the tank or you). Shift + click = the raid version (Gift of the Wild ...), when you have it.
  The SEAL casts the seal you chose. OATH OF LIGHT goes on the tank.
  YOUR OWN BUFFS WITHOUT CHARGES (1 Jan 2027, Arn, of a warlock whose armor was gone without a word: "we can put them in the
  bottom like the mark of the wild for the druid"): an armor, an aspect, an aura, Omen of Clarity ... whatever of them is
  ticked in "Buffs to watch" (RollIn.lua knows each class's). On you only; red edge when it is gone, amber at 10%.
  ON YOUR WEAPON (1 Jan 2027, "what we did for the warlock lets do for the other classes"): a shaman's weapon spell, and a rogue's
  poison out of the bags, one button a hand. Without a poison in the bags there is no button: it could do nothing.
  SHIFT HELD OVER A BUTTON (like Shift over CALL, CallPeek.lua): a plain panel drops under it - a buff's single and raid
  versions (with your reagent count), who it is for with their time left; the seals you know. Out of a fight a click on a
  choice makes it the button's left-click (saved per character, db().radar.classPick). Nothing in the panel is secure.

  THE TIMERS (sides): one long box per cooldown, a secure button casting it (on your target where that makes sense). OUR
  CLOCK, NOT THE CLIENT'S OBJECT: the game's cooldown answer carries the GCD (Arn, 11 Nov: "shows up whenever i click
  anything"), so your own cast (UNIT_SPELLCAST_SUCCEEDED, through RD.OnCast) starts the box's clock, seeded out of a fight
  from the plain C_Spell.GetSpellCooldown (a cooldown spent before a /reload still counts). The number is the client's - a
  Cooldown frame handed the start and length - so it runs in a fight. Ready: bright, green edge, the three-letter word.

  IN A FIGHT: the buttons' aim and colours stay as they were (auras are secret, secure buttons frozen); the boxes count.
  SWITCHES: "Class buttons" (cbtns) and "Class timers" (ctimers), OFF until ticked (new extras start off).
  COST: nothing registered or ticking while both are off; on, one look a FU beat (3 s) out of a fight, off kept answers. ]]
local _, NS = ...
local RD, FU = NS.RD, NS.FU
if not (RD and FU) then return end
local CR = {}
NS.CR = CR

-- the cooldowns: `side` L / R of the buttons, `word` the deck's three letters, `cd` the length when the client has not said,
-- `aim` self (a plain cast) / friend (your friendly target, else you) / tank (the tank, else your friendly target, else you)
-- / dead (your dead friendly target) / other (your friendly target, never you)
CR.TIMERS = {
    { name = "Innervate", word = "INN", side = "L", cd = 360, aim = "friend" },
    { name = "Tranquility", word = "TRQ", side = "L", cd = 300 },
    { name = "Nature's Swiftness", word = "NSW", side = "L", cd = 180 },
    { name = "Barkskin", word = "BRK", side = "R", cd = 60 },
    { name = "Rebirth", word = "REB", side = "R", cd = 1800, aim = "dead" },
    { name = "Fear Ward", word = "FWD", side = "L", cd = 180, aim = "tank" },
    { name = "Power Infusion", word = "INF", side = "L", cd = 180, aim = "friend" },
    { name = "Inner Focus", word = "FOC", side = "R", cd = 180 },
    { name = "Lay on Hands", word = "LOH", side = "L", cd = 1200, aim = "friend" },
    { name = "Divine Favor", word = "DFV", side = "L", cd = 120 },
    { name = "Divine Intervention", word = "DIV", side = "R", cd = 3600, aim = "other" },
}
CR.BUFFS = { "mark", "thorns", "fort", "spirit", "shadow", "int" }         -- Buffs.lua's families, in the row's order
CR.SEALS = { "Seal of Wisdom", "Seal of Light", "Seal of Righteousness", "Seal of the Crusader", "Seal of Justice",
             "Seal of Command", "Seal of Fury" }
-- a rogue's poisons: the name, then { item, the level it needs }, the best first (Wowhead's Forever item pages, 1 Jan 2027)
CR.POISONS = {
    { "Instant Poison", { 8928, 60 }, { 8927, 52 }, { 8926, 44 }, { 6950, 36 }, { 6949, 28 }, { 6947, 20 } },
    { "Deadly Poison", { 20844, 60 }, { 8985, 54 }, { 8984, 46 }, { 2893, 38 }, { 2892, 30 } },
    { "Wound Poison", { 10922, 56 }, { 10921, 48 }, { 10920, 40 }, { 10918, 32 } },
    { "Crippling Poison", { 3776, 50 }, { 3775, 20 } },
    { "Mind-numbing Poison", { 9186, 52 }, { 6951, 38 }, { 5237, 24 } },
}
-- Oath of Light (a Forever Holy talent): one tank at a time. Read by the cast's own id and whatever the book gives
-- (UNVERIFIED: the buff's id may differ from the cast's). Its length from the aura, else an hour (Wowhead's Forever page, 2 Jan 2027).
CR.OATH = { key = "oath", word = "Oath", name = "Oath of Light", who = "tank", ids = { 1328548 }, learn = { 1 }, dur = 3600 }
CR.BOX_MIN = 48                                     -- a timer box narrower than this: the row stacks (icon + "28:20")
CR.SIDE_GAP = 4
CR.MENU_W, CR.MENU_ROW, CR.MENU_PAD = 236, 22, 4
CR.FONT = "Fonts\\ARIALN.TTF"
CR.LOOK = 0.1                                       -- seconds between two looks at the mouse while the menu shows
CR.WAIT = 0.5                                       -- a change heard: looked at once this much later
CR.TIMER_FULL = 3601                                -- the client writes m:ss under this (Divine Intervention is an hour)

-- the two switches, in a group of their own, off until ticked; listed only when the row has something for you
local at                                            -- after the druid's switches and the class effects that follow them
for i, s in ipairs(RD.SW) do
    if s.key == "swift" or s.group == "CLASS EFFECTS" then at = i end
end
at = (at or #RD.SW) + 1
table.insert(RD.SW, at, { key = "cbtns", group = "CLASS ROW", name = "Class buttons", off = true,
    tip = "Under the totems' place: your buffs to hand out (Mark of the Wild, Thorns, Fortitude, Spirit, your Seal, Oath of Light). A click casts on the best person; amber at 10% left, red at 1% or missing. Shift over one: its menu. Shift + click: the group version." })
table.insert(RD.SW, at + 1, { key = "ctimers", group = "CLASS ROW", name = "Class timers", off = true,
    tip = "Your big cooldowns in long boxes either side of the class buttons, with the game's countdown: Innervate, Tranquility, Nature's Swiftness, Barkskin, Rebirth, Fear Ward, Power Infusion, Inner Focus, Lay on Hands, Divine Favor, Divine Intervention. Click one to cast it." })
table.insert(RD.SW, at + 2, { key = "selfrow", group = "CLASS ROW", name = "Your own buffs too", layout = true,
    tip = "Beside the buffs you give: your own that have no charges (an armor, an aspect, an aura, what you put on your weapon). Red edge when it is gone, a click casts it. Which ones: Buffs to watch." })
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.cbtns, RD.SW_OFF.ctimers = true, true
local forMe = RD.SwForMe
function RD.SwForMe(s)
    if s and s.key == "selfrow" then return #CR.Self() > 0 end
    if s and (s.key == "cbtns" or s.key == "ctimers") then return CR.HasAny() end
    return forMe(s)
end

local function plain(v) if NS.Plain then return NS.Plain(v) end return v end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return plain(a), plain(b) end
end
local function combat() return InCombatLockdown and InCombatLockdown() and true or false end
local function knows(spell) local FM = NS.FM return spell and FM and FM.Ranks and #FM.Ranks(spell) > 0 or false end
local function tex(spell) return spell and C_Spell and ask(NS.SpellPic, spell) or nil end
local function colour(name)
    local T = _G.BiSTheme
    if T and T.rgb then return T.rgb(name) end
    return 1, 1, 1
end
local function now() return (GetTime and GetTime()) or 0 end
local function edges(f, r, g, b, a, w)
    local out = {}
    for k, p in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(1, 1, 1, 1)
        t:SetVertexColor(r, g, b, a or 1)
        t:SetPoint(p[1]) t:SetPoint(p[2])
        if k <= 2 then t:SetHeight(w or 1.5) else t:SetWidth(w or 1.5) end
        out[k] = t
    end
    return out
end
local function tint(list, r, g, b, a) for _, t in ipairs(list or {}) do t:SetVertexColor(r, g, b, a or 1) end end
local function nameOf(unit)
    local ok, n = pcall(GetUnitName, unit, false)
    n = ok and plain(n) or nil
    return type(n) == "string" and n or unit
end
--- "4:59", "0:07", "1:02:00" - a time as the deck writes it.
function CR.Clock(s)
    s = math.max(0, math.floor((tonumber(s) or 0) + 0.5))
    if s >= 3600 then return ("%d:%02d:%02d"):format(s / 3600, (s % 3600) / 60, s % 60) end
    return ("%d:%02d"):format(s / 60, s % 60)
end

-- WHAT YOU HAVE ---------------------------------------------------------------------------------------------------------------

--- The buttons this character gets: { { kind = "buff" | "seal" | "oath", key, fam } ... }, in the row's order.
function CR.Buttons()
    local out = {}
    for _, key in ipairs(CR.BUFFS) do
        local fam = FU.Family(key)
        if fam and FU.Knows(fam) and FU.FamilyOn(fam) then out[#out + 1] = { kind = "buff", key = key, fam = fam } end
    end
    if RD.Sw("selfrow") and RD.Sw("buffwatch") then for _, def in ipairs(CR.Self()) do out[#out + 1] = def end end
    if CR.Seals()[1] then out[#out + 1] = { kind = "seal", key = "seal" } end
    if knows(CR.OATH.name) then out[#out + 1] = { kind = "oath", key = "oath", fam = CR.OATH } end
    return out
end
--- Your own buffs on that list that get a button here: { { kind = "self", key, fam, list = the spells of it you know, entry }, ... }. Not one with charges (on top of the
--- deck: TopRow.lua), one you also give (it has its button; switched off there, it gets one here), a seal (the same) or a passive (nothing to cast).
--- A poison: `list` = the kinds you carry, `items` = the bottle of each.
function CR.Self()
    local RI, out = NS.RI, {}
    if not (RI and RI.Plan) then return out end
    for _, e in ipairs(RI.Plan()) do
        local given = e.fam and FU.Family(e.fam)
        if not (e.charges or e.key == "seal" or given and FU.FamilyOn(given)) then
            local list, items = {}, nil
            if e.items then list, items = CR.Carried(e)
            else for _, n in ipairs(given and { given.name } or e.any or {}) do if NS.FS.Knows(n) then list[#list + 1] = n end end end
            if list[1] then
                local key = "self_" .. e.key:gsub("%W", "")
                local ids = {}
                for id in pairs(RI.Ids(e)) do ids[#ids + 1] = id end
                local def = { kind = "self", key = key, entry = e, list = list, items = items }
                def.fam = { key = key, word = RI.Word(e), who = "self", ids = ids, learn = {}, name = CR.PickOf(key, list) }
                def.icon = items and CR.Bottle(items[def.fam.name]) or nil
                out[#out + 1] = def
            end
        end
    end
    return out
end
--- Has this spell a button here already? (the mini action bars ask for the one buff they watch: never two buttons for it)
function CR.Holds(name)
    for _, def in ipairs(name and CR.Buttons() or {}) do
        local f = def.fam
        for _, n in ipairs(def.list or def.kind == "seal" and CR.Seals() or { f.name, f.groupName }) do if n == name then return true end end
    end
    return false
end
function CR.Bottle(id) return ask(C_Item and C_Item.GetItemIconByID or GetItemIcon, id) end
function CR.Count(id) return ask(C_Item and C_Item.GetItemCount or GetItemCount, id) or 0 end
--- The poisons in your bags you can use at your level, that hand's first one first: { name, ... }, { [name] = item }.
function CR.Carried(e)
    local list, items, lvl = {}, {}, ask(UnitLevel, "player") or 60
    for _, p in ipairs(CR.POISONS) do
        for i = 2, #p do
            if not items[p[1]] and p[i][2] <= lvl and CR.Count(p[i][1]) > 0 then
                items[p[1]] = p[i][1]
                table.insert(list, p[1] == e.first and 1 or #list + 1, p[1])
            end
        end
    end
    return list, items
end
--- The poisons that have a button here, by the hand they go on, in the consumes row's words (Eats.lua leaves them out): { weapon = { [item] = true }, offhand = ... }.
function CR.Poisons()
    local out = {}
    if not (RD.Sw("cbtns") and RD.Sw("selfrow") and RD.Sw("buffwatch")) then return out end
    for _, def in ipairs(CR.Self()) do
        if def.items then
            local ids = {}
            for _, p in ipairs(CR.POISONS) do for i = 2, #p do ids[p[i][1]] = true end end
            out[def.entry.hand == 1 and "offhand" or "weapon"] = ids
        end
    end
    return out
end
--- What is on that weapon: seconds left and the whole length; 0 = nothing; nil = the game does not say. It names three kinds: for good (an enchant), for a while (an oil, a stone)
--- and an imbue (a shaman's own; a poison goes on beside a stone, so most likely too - UNVERIFIED). So with only an oil or a stone there we do not know,
--- until an imbue was seen once.
function CR.OnWeapon(e)
    local get, K = C_Item and C_Item.GetWeaponEnchantInfo, Enum and Enum.ItemEnchantType or {}
    if not get or ask(GetInventoryItemID, "player", 16 + e.hand) == nil then return nil end
    local ok, left = pcall(function()
        local list, other = get(e.hand), nil
        if NS.Secret(list) or type(list) ~= "table" then return nil end
        for _, x in pairs(list) do
            local has, kind, ms = plain(x.hasEnchant), plain(x.enchantType), plain(x.timeLeft)
            if has == nil then return nil end
            if has then
                if type(kind) ~= "number" or type(ms) ~= "number" then return nil end
                if kind == (K.Imbue or 3) then
                    CR.imbued = true
                    return ms > 0 and ms / 1000 or math.huge
                elseif kind ~= (K.Permanent or 1) then other = true end
            end
        end
        if other and not CR.imbued then return nil end
        return 0
    end)
    if not ok or left == nil then return nil end
    return left, e.len
end
--- One of yours: seconds left, the whole length; nil = the game does not say.
function CR.Left(def)
    if def.entry.hand then return CR.OnWeapon(def.entry) end
    return FU.Left("player", def.fam)
end
--- The seals you know, in CR.SEALS's order.
function CR.Seals()
    local out = {}
    for _, s in ipairs(CR.SEALS) do if knows(s) then out[#out + 1] = s end end
    return out
end
--- The cooldowns you know, by side: left, right.
function CR.Timers()
    local L, R = {}, {}
    for _, t in ipairs(CR.TIMERS) do
        if knows(t.name) then if t.side == "R" then R[#R + 1] = t else L[#L + 1] = t end end
    end
    return L, R
end
--- Anything on the row for you at all (the switches show only then).
function CR.HasAny()
    local L, R = CR.Timers()
    return #L + #R > 0 or #CR.Buttons() > 0
end

-- THE CHOICES (Shift menu) -----------------------------------------------------------------------------------------------------

local function picks()
    local d = NS.DB and NS.DB()
    if type(d) ~= "table" then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    d.radar.classPick = type(d.radar.classPick) == "table" and d.radar.classPick or {}
    return d.radar.classPick
end
--- Which of several (an armor, an aspect): yours if you still know it, else the one you named with /bish buff, else the best.
function CR.PickOf(key, list)
    local p, own = picks()[key], NS.DB().selfBuffs
    for _, s in ipairs(list) do if s == p then return s end end
    for _, n in ipairs(type(own) == "table" and not own.none and own or {}) do for _, s in ipairs(list) do if s == n then return s end end end
    return list[1]
end
--- A buff's left-click: "single" (the default) or "group"; the seal's: its name (default the first you know).
function CR.Pick(key)
    local p = picks()[key]
    if key == "seal" then
        for _, s in ipairs(CR.Seals()) do if s == p then return s end end
        return CR.Seals()[1]
    end
    return p == "group" and "group" or "single"
end
--- Choose. Out of a fight only (a button's spell cannot change in one). Answers true, or nil + why.
function CR.SetPick(key, value)
    if combat() then return nil, "in a fight" end
    picks()[key] = value
    CR.Aim()
    return true
end

-- THE BUTTONS -----------------------------------------------------------------------------------------------------------------

CR.btn = {}
function CR.Button(key)
    local b = CR.btn[key]
    if b then return b end
    b = CreateFrame("Button", "BiSHealingClass_" .. key, RD.conLayer, "SecureActionButtonTemplate")
    b:SetSize(RD.SYS_PX, RD.SYS_PX)
    if b.RegisterForClicks then b:RegisterForClicks("AnyDown") end
    b.face = CreateFrame("Frame", nil, b)
    b.face:SetAllPoints(b)
    b.pic = b.face:CreateTexture(nil, "ARTWORK")
    b.pic:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.pic:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    if b.pic.SetTexCoord then b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    b.crKey = key
    b:HookScript("PreClick", function(self) CR.AimButton(self) end)       -- fresh at the click (out of a fight)
    b:HookScript("OnEnter", function(self) CR.Tip(self) CR.MenuEnter(self) end)
    b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:Hide()
    CR.btn[key] = b
    return b
end

--- The spell a buff button's left-click casts and the one Shift + click casts (nil = none): by the choice, and only what you
--- have - the raid version needs the book and a reagent in your bags.
function CR.Spells(def)
    local fam = def.fam
    if def.kind == "seal" then return CR.Pick("seal"), nil end
    if def.kind == "oath" or not fam.groupName then return fam.name, nil end
    local _, count = FU.Reagent(fam)
    local group = FU.KnowsGroup(fam) and (count == nil or count > 0) and fam.groupName or nil
    if CR.Pick(def.key) == "group" and group then return group, fam.name end
    return fam.name, group
end

--- A button's picture. On the mini action bars a dark one lies under it (Bars.lua), all you see while the button rests: both change.
local function face(b, t)
    if t == b.picTex then return end
    b.pic:SetTexture(t)
    b.picTex = t
    if b.ruBase then b.ruBase:SetTexture(t) end
end
--- Aim one button: who, which spell, which rank; its icon, light and outline. Out of a fight only.
function CR.AimButton(b)
    local def = b and b.def
    if not def or combat() then return false end
    if def.kind == "give" then return NS.GF.Aim(b, true) end
    if def.kind == "self" then return CR.AimSelf(b) end
    local left, shift = CR.Spells(def)
    local unit, rank
    if def.kind ~= "seal" then unit, rank = FU.Target(def.fam) end
    local FM = NS.FM
    local function cast(spell)
        if not spell then return nil end
        local s =(def.fam and spell == def.fam.name and FM and FM.Cast) and FM.Cast(spell, rank) or spell
        if def.kind == "seal" then return "/cast " .. s end
        return unit and ("/cast [@" .. unit .. "] " .. s) or nil
    end
    local m1, m2 = cast(left), cast(shift)
    if def.kind == "buff" and NS.GF then m1 = NS.GF.Walk(def.fam, unit, rank, m1) end      -- on to strangers (Gifts.lua)
    if m1 ~= b.m1 then
        b:SetAttribute("*type1", m1 and "macro" or nil)
        b:SetAttribute("*macrotext1", m1)
        b.m1 = m1
    end
    if m2 ~= b.m2 then
        b:SetAttribute("shift-type1", m2 and "macro" or nil)
        b:SetAttribute("shift-macrotext1", m2)
        b.m2 = m2
    end
    b.unit, b.rank, b.left, b.shift = unit, rank, left, shift
    face(b, tex(left))
    -- the light: a buff someone needs, or an outline, is bright; otherwise dim. A seal is always bright.
    local judge = (def.kind ~= "seal") and FU.Judge(def.fam) or nil
    b.judge = judge
    local lit = def.kind == "seal" or judge ~= nil or unit ~= nil
    b.face:SetAlpha(lit and 1 or (RD.Faded and RD.Faded() or 0.2))
    if RD.AttnSet then RD.AttnSet(b, judge) end
    return true
end
--- Nothing to put it on right now, so nothing to warn about: Soul Link without a pet, a weapon's buff while you hold a fishing pole.
function CR.Rests(def)
    local e = def.entry
    if e.key == "link" then return not ask(UnitExists, "pet") or ask(UnitIsDeadOrGhost, "pet") == true end
    if not e.hand then return false end
    local id, get = ask(GetInventoryItemID, "player", 16 + e.hand), C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local ok, _, _, _, _, _, kind, sub = pcall(get or error, id)
    return ok and plain(kind) == 2 and plain(sub) == CR.POLE
end
CR.POLE = 20                                        -- (Enum.ItemWeaponSubclass.Fishingpole)
--- Yours: always on you, so it is the same press in a fight. "!" = an aspect, an aura or a form that is on stays on (a second press would take it off).
function CR.AimSelf(b)
    local def = b.def
    local name = CR.PickOf(def.key, def.list)
    def.fam.name = name
    local hand, item = def.entry.hand, def.items and def.items[name]
    local m = item and "/use item:" .. item .. "\n/use " .. 16 + hand or hand and "/cast " .. name
              or "/cast [@player] " .. ((def.entry.stays or def.entry.key:find("^spell:")) and "!" or "") .. name
    if m ~= b.m1 then
        b:SetAttribute("*type1", "macro")
        b:SetAttribute("*macrotext1", m)
        b.m1 = m
    end
    if b.m2 then b:SetAttribute("shift-type1", nil) b:SetAttribute("shift-macrotext1", nil) b.m2 = nil end
    local left, len = CR.Left(def)                           -- (nil = the game would not say: never "gone")
    if CR.Rests(def) then left = nil end
    local judge
    if left and left < math.huge and not def.entry.calm then
        local share = type(len) == "number" and len > 0 and left / len or left <= 0 and 0 or 1
        judge = (left <= 0 or share <= FU.RED_LEFT) and "red" or share <= FU.AMBER_LEFT and "amber" or nil
    end
    b.unit, b.rank, b.left, b.shift, b.judge = left and left <= 0 and "player" or nil, nil, name, nil, judge
    face(b, item and CR.Bottle(item) or tex(name))
    b.face:SetAlpha((judge or b.unit) and 1 or (RD.Faded and RD.Faded() or 0.2))
    if RD.AttnSet then RD.AttnSet(b, judge) end
    return true
end
--- Aim every shown button (a buff changed, a choice made, a fight ended).
function CR.Aim()
    if combat() then return false end
    for _, b in pairs(CR.btn) do if b:IsShown() then CR.AimButton(b) end end
    return true
end

function CR.Tip(b)
    if not (GameTooltip and b.def) then return end
    local def = b.def
    if def.kind == "give" then return NS.GF.Tip(b) end
    NS.RD.TipAt(b, "ANCHOR_TOP")
    GameTooltip:AddLine((b.left or (def.fam and def.fam.name) or "SEAL"):upper())
    if def.kind == "seal" then
        GameTooltip:AddLine("Click: cast it.  Hold Shift: choose another seal.", 1, 1, 1, true)
        GameTooltip:Show()
        return
    end
    if def.kind == "self" then
        local left = not combat() and CR.Left(def) or nil
        if not combat() and CR.Rests(def) then
            GameTooltip:AddLine(def.entry.hand and "You hold a fishing pole: nothing to put it on." or "It needs your demon, and none is out.", 1, 1, 1, true)
            if def.list[2] then GameTooltip:AddLine("Hold Shift: choose another one.", 0.6, 0.6, 0.6, true) end
            GameTooltip:Show()
            return
        end
        if def.entry.hand then
            local where = def.entry.hand == 1 and "your off hand weapon" or "your weapon"
            GameTooltip:AddLine((combat() and "For " .. where .. ". In a fight this does not say if it is on." or left == nil and "For " .. where .. ". The game does not say if it is on." or left <= 0 and "Nothing is on " .. where .. "."
                or left == math.huge and "It is on " .. where .. "." or CR.Clock(left) .. " left on " .. where .. ".") .. "  Click: put it on.", 1, 1, 1, true)
            if def.items then GameTooltip:AddLine(("You carry %d."):format(CR.Count(def.items[b.left])), 1, 1, 1, true) end
            if def.list[2] then GameTooltip:AddLine("Hold Shift: choose another one.", 0.6, 0.6, 0.6, true) end
            GameTooltip:Show()
            return
        end
        GameTooltip:AddLine((left == nil and "On you. In a fight the game hides if it is up." or left <= 0 and "It is gone." or left == math.huge and "It is on you." or CR.Clock(left) .. " left.") .. "  Click: cast it.", 1, 1, 1, true)
        if def.list[2] then GameTooltip:AddLine("Hold Shift: choose another one.", 0.6, 0.6, 0.6, true) end
        GameTooltip:Show()
        return
    end
    if combat() then
        GameTooltip:AddLine("In a fight the game hides buff times: it still goes to " .. (b.unit and nameOf(b.unit) or "nobody") .. ".", 1, 1, 1, true)
    elseif b.unit then
        local left = FU.Left(b.unit, def.fam)
        GameTooltip:AddLine("Next: " .. nameOf(b.unit) .. (left and left > 0 and ("  (" .. CR.Clock(left) .. " left)") or "  (missing)"), 1, 1, 1, true)
    else
        GameTooltip:AddLine(b.m1 == (NS.GF and NS.GF.LOOK) and "Your group has it. Keep pressing: each press goes to the next player near you without it." or "Nobody in reach needs it.", 1, 1, 1, true)
    end
    if b.shift then
        local id, n = FU.Reagent(def.fam)
        local item = id and C_Item and ask(C_Item.GetItemNameByID, id)
        GameTooltip:AddLine("Shift + click: " .. b.shift .. ((b.shift == def.fam.groupName and n) and ("  -  " .. (type(item) == "string" and item or "reagent") .. ": " .. n) or ""), 0.8, 0.8, 0.8, true)
    end
    GameTooltip:AddLine("Hold Shift: the menu.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

-- THE TIMERS ------------------------------------------------------------------------------------------------------------------

CR.box = {}
CR.readyAt, CR.coolStart, CR.len = {}, {}, {}
function CR.Box(spec)
    local t = CR.box[spec.name]
    if t then return t end
    t = CreateFrame("Button", nil, RD.conLayer, "SecureActionButtonTemplate")
    if t.RegisterForClicks then t:RegisterForClicks("AnyDown") end
    t.bg = t:CreateTexture(nil, "BACKGROUND")
    t.bg:SetAllPoints(t)
    t.bg:SetColorTexture(0, 0, 0, 0.4)
    t.edges = edges(t, 0.5, 0.5, 0.5, 1)
    t.pic = t:CreateTexture(nil, "ARTWORK")
    t.pic:SetPoint("TOPLEFT", t, "TOPLEFT", 2, -2)
    t.pic:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 2, 2)
    t.pic:SetWidth(RD.SYS_PX - 4)
    if t.pic.SetTexCoord then t.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    t.pic:SetTexture(tex(spec.name))
    t.word = t:CreateFontString(nil, "OVERLAY")
    t.word:SetFont(CR.FONT, 11, "OUTLINE")
    t.word:SetPoint("LEFT", t.pic, "RIGHT", 4, 0)
    t.word:SetText(spec.word)
    local okCd, cd = pcall(CreateFrame, "Cooldown", nil, t, "CooldownFrameTemplate")
    if okCd and cd then
        cd:SetPoint("TOPLEFT", t.pic, "TOPRIGHT", 2, 0)
        cd:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -2, 2)
        if cd.SetDrawSwipe then cd:SetDrawSwipe(false) end
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetDrawBling then cd:SetDrawBling(false) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
        if cd.SetCountdownAbbrevThreshold then pcall(cd.SetCountdownAbbrevThreshold, cd, CR.TIMER_FULL) end
        if cd.HookScript then cd:HookScript("OnCooldownDone", function()
            CR.PaintTimers()
            if NS.RO then NS.RO.Ready(t, tex(spec.name)) end
        end) end
        t.cd = cd
    end
    t.spec = spec
    t:HookScript("OnEnter", function(self)
        if not GameTooltip then return end
        NS.RD.TipAt(self, "ANCHOR_TOP")
        GameTooltip:AddLine(spec.name:upper())
        local left = (CR.readyAt[spec.name] or 0) - now()
        GameTooltip:AddLine((left > 0 and ("Ready in " .. CR.Clock(left) .. ".  ") or "Ready.  ") .. CR.AimWords(spec), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    t:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    t:Hide()
    CR.box[spec.name] = t
    return t
end
function CR.AimWords(spec)
    local a = spec.aim
    if a == "friend" then return "Click: on your friendly target, else on you."
    elseif a == "tank" then return "Click: on the tank (else your friendly target, else you)."
    elseif a == "dead" then return "Click: on your dead friendly target."
    elseif a == "other" then return "Click: on your friendly target." end
    return "Click: cast it."
end
--- The box's click (out of a fight). The tank is the one BiS> now / the game names, read now.
function CR.Macro(spec)
    local a, n = spec.aim, spec.name
    if a == "friend" then return "/cast [@target,help,nodead][@player] " .. n
    elseif a == "dead" then return "/cast [@target,help,dead] " .. n
    elseif a == "other" then return "/cast [@target,help,nodead] " .. n
    elseif a == "tank" then
        for _, u in ipairs(FU.People()) do
            if u ~= "player" and FU.IsTank(u) then return "/cast [@" .. u .. "] " .. n end
        end
        return "/cast [@target,help,nodead][@player] " .. n
    end
    return "/cast " .. n
end
function CR.ArmBox(t)
    if combat() then return false end
    local m = CR.Macro(t.spec)
    if m ~= t.macro then
        t:SetAttribute("*type1", "macro")
        t:SetAttribute("*macrotext1", m)
        t.macro = m
    end
    return true
end

--- What the client says about a cooldown, out of a fight: seeds our clock. Plain numbers only.
function CR.Seed()
    if combat() then return false end
    local get = C_Spell and C_Spell.GetSpellCooldown
    local L, R = CR.Timers()
    local t0 = now()
    for _, list in ipairs({ L, R }) do
        for _, spec in ipairs(list) do
            local info = get and ask(get, spec.name)
            local s, d
            if type(info) == "table" then s, d = plain(info.startTime), plain(info.duration) end
            if type(s) == "number" and type(d) == "number" then
                if d > 1.5 and s > 0 then                          -- (1.5 or less = the GCD, never the spell's own)
                    CR.readyAt[spec.name], CR.coolStart[spec.name] = s + d, s
                    if d > (CR.len[spec.name] or 0) then CR.len[spec.name] = d end
                elseif d == 0 and (CR.readyAt[spec.name] or 0) > t0 then
                    CR.readyAt[spec.name] = nil                    -- the client says ready (a talent cut it short)
                end
            end
        end
    end
    return true
end
--- Your own cast (RD.OnCast): a box's spell starts its clock - in a fight too, the name is plain for your own casts.
function CR.OnCast(name, t)
    if type(name) ~= "string" then return false end
    for _, spec in ipairs(CR.TIMERS) do
        if spec.name == name then
            t = t or now()
            CR.readyAt[name], CR.coolStart[name] = t + (CR.len[name] or spec.cd), t
            CR.PaintTimers()
            return true
        end
    end
    return false
end
function CR.PaintTimer(t)
    if not (t and t:IsShown()) then return false end
    local name, t0 = t.spec.name, now()
    local ready = (CR.readyAt[name] or 0) <= t0
    if ready then
        if t.cd and t.cd.Clear then t.cd:Clear() end
        t.pic:SetAlpha(1)
        t.word:Show()
        local r, g, b = colour("good")
        tint(t.edges, r, g, b, 1)
    else
        local s = CR.coolStart[name] or t0
        if t.cd and t.cd.SetCooldown then t.cd:SetCooldown(s, (CR.readyAt[name] or t0) - s) end
        t.pic:SetAlpha(RD.Faded and RD.Faded() or 0.2)
        t.word:Hide()
        local r, g, b = colour("line2")
        tint(t.edges, r, g, b, 1)
    end
    return ready
end
function CR.PaintTimers()
    for _, t in pairs(CR.box) do CR.PaintTimer(t) end
end

-- THE ROW ON THE DECK ---------------------------------------------------------------------------------------------------------

function CR.HideAll()
    CR.Hide()
    if combat() then return false end                  -- (secure buttons: shown and hidden out of a fight only)
    for _, b in pairs(CR.btn) do b:Hide() if b.attn then b.attn:Hide() end end
    for _, t in pairs(CR.box) do t:Hide() end
    CR.Hide()
end
local function place(fr, x, y)
    fr:ClearAllPoints()
    fr:SetPoint("CENTER", RD.frame, "TOPLEFT", x, -y)
end
local function placeBox(t, l, top, w)
    t:SetSize(w, RD.SYS_PX)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", RD.frame, "TOPLEFT", l, -top)
    t:Show()
end

--- The deck's class row at `top`, `W` wide: the buttons centred, the left timers stretched over the left half, the right ones
--- over the right half. Too narrow (a box under CR.BOX_MIN): the buttons on a line, then the timers two a line. Answers the
--- height taken with the gap under it (0 = nothing). Out of a fight only (the deck lays out only then).
function RD.DeckClassRow(W, top)
    CR.HideAll()
    if combat() or not RD.conLayer then return 0 end
    local wantB, wantT = RD.Sw("cbtns"), RD.Sw("ctimers")
    if not (wantB or wantT) then CR.Listen() return 0 end
    local defs = wantB and CR.Buttons() or {}
    local L, R = {}, {}
    if wantT then L, R = CR.Timers() end
    if #defs + #L + #R == 0 then CR.Listen() return 0 end
    local C, gap, S = RD.CON, RD.CON.toolGap, RD.SYS_PX
    local bw = #defs * S + math.max(0, #defs - 1) * gap
    local bl = (W - bw) / 2
    local sideGap = #defs > 0 and CR.SIDE_GAP or gap / 2
    local function sideW(n, room) return n > 0 and math.floor((room - (n - 1) * gap) / n) or math.huge end
    local leftRoom = bl - sideGap - C.pad
    local lw, rw = sideW(#L, leftRoom), sideW(#R, leftRoom)
    local buttons = {}
    for i, def in ipairs(defs) do
        local b = CR.Button(def.key)
        b.def = def
        buttons[i] = b
    end
    local y = top
    if math.min(lw, rw) >= CR.BOX_MIN then
        for i, b in ipairs(buttons) do place(b, bl + S / 2 + (i - 1) * (S + gap), y + S / 2) b:Show() end
        for i, spec in ipairs(L) do placeBox(CR.Box(spec), C.pad + (i - 1) * (lw + gap), y, lw) end
        local r0 = bl + bw + sideGap
        for i, spec in ipairs(R) do placeBox(CR.Box(spec), r0 + (i - 1) * (rw + gap), y, rw) end
        y = y + S + C.gap
    else
        if #buttons > 0 then
            for i, b in ipairs(buttons) do place(b, bl + S / 2 + (i - 1) * (S + gap), y + S / 2) b:Show() end
            y = y + S + C.gap
        end
        local all = {}
        for _, s in ipairs(L) do all[#all + 1] = s end
        for _, s in ipairs(R) do all[#all + 1] = s end
        local inner = W - 2 * C.pad
        local tw = math.floor((inner - gap) / 2)
        for i, spec in ipairs(all) do
            local col = (i - 1) % 2
            local w = (i == #all and col == 0) and inner or (col == 0 and tw or inner - tw - gap)
            placeBox(CR.Box(spec), C.pad + col * (tw + gap), y + math.floor((i - 1) / 2) * (S + C.gap), w)
        end
        y = y + math.ceil(#all / 2) * (S + C.gap)
    end
    for _, t in pairs(CR.box) do if t:IsShown() then CR.ArmBox(t) end end
    CR.Seed()
    CR.Aim()
    CR.PaintTimers()
    CR.Listen()
    return y - top
end

-- THE SHIFT MENU (plain) ------------------------------------------------------------------------------------------------------

function CR.BuildMenu()
    if CR.menu then return CR.menu end
    local f = CreateFrame("Frame", "BiSHealingClassMenu", UIParent)
    CR.menu = f
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(false)
    f:Hide()
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    local r, g, b = colour("sunken")
    bg:SetColorTexture(r * 0.5, g * 0.5, b * 0.5, 0.96)
    local top = f:CreateTexture(nil, "BORDER")
    top:SetPoint("TOPLEFT") top:SetPoint("TOPRIGHT") top:SetHeight(1)
    top:SetColorTexture(colour("accent"))
    f.rows = {}
    f.code = f:CreateFontString(nil, "ARTWORK")
    f.code:SetFont(CR.FONT, 8, "")
    f.code:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 2)
    f.code:SetAlpha(0.45)
    f:SetScript("OnUpdate", function(self, dt)
        self.t = (self.t or 0) + (dt or 0)
        if self.t < CR.LOOK then return end
        self.t = 0
        if not CR.Over() then CR.Hide() end
    end)
    return f
end
function CR.MenuRow(i)
    local f = CR.menu
    local row = f.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, f)
    row:SetSize(CR.MENU_W - 4, CR.MENU_ROW)
    row:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -CR.MENU_PAD - (i - 1) * (CR.MENU_ROW + 2))
    row:RegisterForClicks("LeftButtonUp")
    local r, g, b = colour("accent")
    row.wash = row:CreateTexture(nil, "HIGHLIGHT")
    row.wash:SetAllPoints(row)
    row.wash:SetColorTexture(r, g, b, 0.22)
    row.bar = row:CreateTexture(nil, "OVERLAY")
    row.bar:SetPoint("TOPLEFT") row.bar:SetPoint("BOTTOMLEFT") row.bar:SetWidth(2)
    row.pic = row:CreateTexture(nil, "ARTWORK")
    row.pic:SetSize(CR.MENU_ROW - 4, CR.MENU_ROW - 4)
    row.pic:SetPoint("LEFT", row, "LEFT", 4, 0)
    if row.pic.SetTexCoord then row.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    row.name = row:CreateFontString(nil, "ARTWORK")
    row.name:SetFont(CR.FONT, 12, "")
    row.name:SetJustifyH("LEFT")
    row.name:SetPoint("LEFT", row.pic, "RIGHT", 6, 0)
    row.right = row:CreateFontString(nil, "ARTWORK")
    row.right:SetFont(CR.FONT, 11, "")
    row.right:SetJustifyH("RIGHT")
    row.right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row:SetScript("OnClick", function(self)
        if combat() or not self.pick then return end
        CR.SetPick(self.pick[1], self.pick[2])
        CR.Show(CR.menuFor, true)
    end)
    f.rows[i] = row
    return row
end

--- The menu's rows for one button: { { icon, name, right, pick = { key, value } | nil, on } ... }.
function CR.MenuLines(b)
    local def = b and b.def
    if not def then return {} end
    local out = {}
    if def.kind == "seal" then
        local now = CR.Pick("seal")
        for _, s in ipairs(CR.Seals()) do
            out[#out + 1] = { tex(s), s, s == now and "chosen" or "", pick = { "seal", s }, on = s == now }
        end
        return out
    end
    if def.kind == "self" then
        if not def.list[2] then return out end               -- (one spell: nothing to choose)
        local now = CR.PickOf(def.key, def.list)
        for _, s in ipairs(def.list) do out[#out + 1] = { def.items and CR.Bottle(def.items[s]) or tex(s), s, s == now and "chosen" or "", pick = { def.key, s }, on = s == now } end
        return out
    end
    local fam = def.fam
    if def.kind == "buff" and fam.groupName then
        local pick = CR.Pick(def.key)
        out[#out + 1] = { tex(fam.name), fam.name, "one person", pick = { def.key, "single" }, on = pick ~= "group" }
        if FU.KnowsGroup(fam) then
            local id, n = FU.Reagent(fam)
            local item = id and C_Item and ask(C_Item.GetItemNameByID, id)
            out[#out + 1] = { tex(fam.groupName), fam.groupName, (type(item) == "string" and item or "reagent") .. ": " .. (n or "?"),
                              pick = { def.key, "group" }, on = pick == "group" }
        else
            out[#out + 1] = { tex(fam.groupName), fam.groupName, "not learned (a book)" }
        end
    end
    -- who it is for: the tank(s), you, then least time left (Thorns: exactly its order)
    for _, w in ipairs(FU.Who(fam, 5)) do
        local who = w.unit == "player" and "You" or (nameOf(w.unit) .. (w.tank and " (tank)" or (w.outside and " (target)" or "")))
        out[#out + 1] = { tex(fam.name), who, w.left <= 0 and "missing" or (w.left == math.huge and "" or CR.Clock(w.left)) }
    end
    if combat() then out[#out + 1] = { nil, "In a fight: times are hidden", "" } end
    return out
end

local function over(f) return f and f:IsVisible() and f.IsMouseOver and ask(f.IsMouseOver, f) == true or false end
function CR.Over()
    local b = CR.menuFor
    if b and over(b) and ask(IsShiftKeyDown) then return true end
    return not combat() and over(CR.menu)
end
function CR.Show(b, stay)
    if b and b.def and b.def.kind == "give" then return end
    if not (b and b.def and b:IsVisible()) then return false end
    if not stay and not (over(b) and ask(IsShiftKeyDown)) then return false end
    local lines = CR.MenuLines(b)
    if #lines == 0 then return false end
    local f = CR.BuildMenu()
    CR.menuFor = b
    local k = b:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local left, bottom = b:GetLeft(), b:GetBottom()
    if not (type(left) == "number" and type(bottom) == "number") then return false end
    f:SetScale(k)
    f:SetSize(CR.MENU_W, 2 * CR.MENU_PAD + #lines * (CR.MENU_ROW + 2) + 8)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + (b:GetWidth() or 0) / 2 - CR.MENU_W / 2, bottom + 1)
    for i, l in ipairs(lines) do
        local row = CR.MenuRow(i)
        row.pic:SetTexture(l[1])
        row.name:SetText(l[2])
        row.name:SetTextColor(colour(l.on and "gold" or "ink"))
        row.right:SetText(l[3] or "")
        row.right:SetTextColor(colour("dim"))
        local r, g, bl = colour("gold")
        row.bar:SetColorTexture(r, g, bl, l.on and 1 or 0)
        row.pick = l.pick
        row:EnableMouse(l.pick ~= nil and not combat())
        row:Show()
    end
    for i = #lines + 1, #f.rows do f.rows[i]:Hide() end
    f.code:SetText((NS.VERSION or "?") .. " class " .. b.crKey .. (combat() and " f" or ""))
    f:EnableMouse(not combat())
    f.t = 0
    f:Show()
    if GameTooltip then GameTooltip:Hide() end
    return true
end
function CR.Hide() if CR.menu then CR.menu:Hide() end end
function CR.MenuEnter(b) pcall(CR.Show, b) end

-- LISTENING (only while a switch is on) ---------------------------------------------------------------------------------------

CR.events = CreateFrame("Frame")
CR.EVENTS = { "MODIFIER_STATE_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }
function CR.On() return RD.Sw("cbtns") or RD.Sw("ctimers") end
--- What is on your weapon says so itself; a poison also hangs on your bags. Heard only while one of them is ticked and has its place here.
function CR.Hands()
    local hand, bag = false, false
    if RD.Sw("cbtns") and RD.Sw("selfrow") and RD.Sw("buffwatch") and NS.RI then
        for _, e in ipairs(NS.RI.Plan()) do if e.hand then hand, bag = true, bag or e.items end end
    end
    return hand, bag
end
function CR.Listen()
    local hand, bag = CR.Hands()
    CR.hands = hand
    NS.Hear(CR.events, "WEAPON_ENCHANT_CHANGED", hand)
    NS.Hear(CR.events, "WEAPON_SLOT_CHANGED", hand)
    NS.Hear(CR.events, "BAG_UPDATE_DELAYED", bag)
    local on = CR.On() and true or false
    if on == CR.listening then return on end
    CR.listening = on
    for _, e in ipairs(CR.EVENTS) do
        if on then pcall(CR.events.RegisterEvent, CR.events, e) else pcall(CR.events.UnregisterEvent, CR.events, e) end
    end
    return on
end
CR.events:SetScript("OnEvent", function(_, e, key, down)
    if e == "MODIFIER_STATE_CHANGED" then
        if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
        local shown = CR.menu and CR.menu:IsShown()
        if down == 1 and not shown then
            for _, b in pairs(CR.btn) do if b:IsVisible() and over(b) then pcall(CR.Show, b) break end end
        elseif down == 0 and shown and not CR.Over() then CR.Hide() end
    elseif e == "PLAYER_REGEN_DISABLED" then
        CR.Hide()
    elseif e == "PLAYER_REGEN_ENABLED" then
        CR.Seed()
        CR.Aim()
        CR.PaintTimers()
        if CR.hands then CR.Again() end
    elseif e == "WEAPON_ENCHANT_CHANGED" or e == "WEAPON_SLOT_CHANGED" or e == "BAG_UPDATE_DELAYED" then CR.Again() end
end)
--- Your weapon or your bags changed: one look, a moment later. A first poison (or the last one gone) lays the deck out again.
function CR.Again()
    if CR.soon or combat() then return false end
    CR.soon = true
    local function go()
        CR.soon = nil
        if combat() or not RD.Sw("cbtns") then return end
        local RU = NS.RU
        if RU and RU.On() then if RU.BarsCheck() ~= "waits" then CR.Aim() end return end      -- (the mini action bars know which buttons they laid out)
        local want, shown, same = CR.Buttons(), 0, true
        for _, def in ipairs(want) do local b = CR.btn[def.key] if b and b:IsShown() then b.def = def else same = false end end
        for _, b in pairs(CR.btn) do if b:IsShown() and b.def and b.def.kind ~= "give" then shown = shown + 1 end end
        if same and shown == #want then CR.Aim() elseif RD.Active and RD.Active() then RD.Arm() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(CR.WAIT, go) else go() end
    return true
end

--- A buff may have changed (Buffs.lua's events and beat): the buttons looked at once, a moment later. Out of a fight, and
--- only while a button shows.
function CR.Soon()
    if CR.armed or combat() or not RD.Sw("cbtns") then return false end
    local any = false
    for _, b in pairs(CR.btn) do if b:IsShown() then any = true break end end
    if not any then return false end
    CR.armed = true
    local function go() CR.armed = nil if not combat() then CR.Aim() end end
    if C_Timer and C_Timer.After then C_Timer.After(CR.WAIT, go) else go() end
    return true
end
FU.OnChange = CR.Soon
--- Your target changed (Buffs.lua): aimed at once, so a quick click goes to someone you just targeted outside the group.
FU.OnTarget = function() if RD.Sw("cbtns") and not combat() then CR.Aim() end end

--- You cast one of your own again: its red goes at once, in a fight too, where the game hides if it is on (the edge is a plain frame).
--- A buff you can give somebody (a blessing, Shadow Protection) only when the game said it went to you. A poison is a bottle, not a cast: after the fight.
function CR.Back(name)
    if type(name) ~= "string" then return false end
    for _, b in pairs(CR.btn) do
        local def = b:IsShown() and b.def
        if def and def.kind == "self" and not def.items then
            local e, mine = def.entry, true
            if e.fam or e.one == "blessing" then mine = RD.sentAt and now() - RD.sentAt <= RD.RIP_CLICK and RD.BoxIsNamed("player", RD.sentTarget) end
            for _, n in ipairs(mine and def.list or {}) do if n == name then RD.AttnSet(b, nil) return true end end
        end
    end
    return false
end
local onCast = RD.OnCast
function RD.OnCast(unit, spellID, ...)
    local r = onCast(unit, spellID, ...)
    if CR.listening and (NS.IsPlayer and NS.IsPlayer(unit)) == true then
        local id = plain(spellID)
        local n = type(id) == "number" and C_Spell and C_Spell.GetSpellName and ask(C_Spell.GetSpellName, id)
        CR.OnCast(n)
        CR.Back(n)
    end
    return r
end
local clear = RD.DeckClear
function RD.DeckClear(...)
    CR.HideAll()
    return clear(...)
end
