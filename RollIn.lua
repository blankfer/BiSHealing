--[[ BiSHealing :: RollIn.lua (NS.RI) - A BUFF OF YOURS IS GONE, AND IT ROLLS IN (28 Dec 2026).

  Arn: "i need a big thing to remind me the water shield is missing, something big and flashy and that rolls in like numbers";
  of the sketch (https://claude.ai/artifact/SsE5MkiJe9dQLw5fbzo5JX): "make all these options we can turn on"; then "thats just
  for shammy need engine for all the other classes and what buffs they want to roll in there, make a plan when there is more
  than one".

  WHICH BUFFS. Your spellbook decides. RI.FAM names what each class keeps on itself, best first; one line may be "any of these"
  (a seal, an aspect, an armor) or a weapon's own buff (poison, imbue). Whatever else of yours is on you while the page is
  open can be ticked as well. You tick and order them; until you do, it is the one buff the addon already watched for you.

  HOW IT KNOWS. It does not. Your buffs are hidden in a fight, so nothing here asks. The game lays a row out by what is on
  you: a container with one invisible place as wide as RI.AWAY. Our row hangs on its far edge. Buff up = the game makes the
  container that wide and the row stands off the screen; buff gone = the row is back. Blizzard made
  DisableUntrustedLayoutScriptsTemplate for frames that hang on these; every frame below a row wears it. Never measure one.

  MORE THAN ONE. "first": the list is a plan. Only the first missing one shows, big; press it and the next rolls in. Row k
  stands k-1 screens to the left, every buff before it that is up brings it one screen back, its own buff throws it k screens
  away: it is on the screen only when all before it are up and it is not. "all": they stand on each other; each buff that is
  up takes its own row out of the pile and the rest move down.

  WHEN IT ROLLS. The game moves the row, so nothing tells us the moment. "keep" = it flashes all the time it is up,
  played by the client. It rolls when a buff of yours ran out (the game's own combat text says that much, plainly),
  at the pull and after your cast. No OnUpdate, nothing asked in a fight.

  SEEN LIVE 28 Dec 2026: a weapon's buff put on = its row left the screen and the pile closed the gap. ]]
local ADDON, NS = ...
NS = NS or {}
local RD, FS, RU = NS.RD, NS.FS, NS.RU
if not (RD and RD.SW and FS) then return end
local RI = { made = 0, failed = nil }
NS.RI = RI

RI.MOST = 4                                 -- buffs in the plan
RI.AWAY = 8000                              -- one screen, and more than any screen
RI.FLASH, RI.LOW = 0.4, 0.25                -- "Keep flashing" (Arn, 28 Dec 2026: "instead of keep rollion keep flashing"): seconds down, the same up; how dark (a bit over once a second)
RI.ROLL, RI.JUMP = 0.22, 0.01                -- the bar's roll; back up where nobody sees it
RI.SLIDE = 0.6                              -- how far it slides, of the band's height
RI.FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"       -- (the shield alarm's own: Arn, "look how cleaner the old one looks")
RI.TEMPLATE = "DisableUntrustedLayoutScriptsTemplate"
RI.LOOKS = { { "tile", "Bar", 46 }, { "words", "Words", 72 }, { "pic", "Picture", 96 } }      -- (screen pixels high, on a 1440 screen)
RI.RED, RI.AMBER = { 0.91, 0.15, 0.12 }, { 1.00, 0.69, 0.24 }       -- the first of the plan, the ones after it -- art
RI.DARK, RI.WHITE = { 0.07, 0.09, 0.11 }, { 1, 1, 1 }       -- art

local function fight() return (InCombatLockdown and InCombatLockdown()) and true or false end
local function ask(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, ...)
    if not ok then return nil end
    return NS.Plain(v)
end
local function class() return NS.Plain(select(2, NS.UnitClass("player"))) end

-- ------------------------------------------------------------------ the switch
local at
for i, s in ipairs(RD.SW) do if s.key == "shieldalarm" then at = i end end
table.insert(RD.SW, (at or #RD.SW) + 1, { key = "rollin", group = "REMINDERS", name = "Missing buffs roll in", off = true, layout = true,
    tip = "Big, over your boxes or your character, the moment a buff of yours is gone - in a fight too. Which buffs, and how it looks: the BUFFS tab." })
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.rollin = true
local sw = RD.Sw
function RD.Sw(key)
    if key == "rollin" then                                  -- (never touched: whoever had the old red band on)
        local d = NS.DB and NS.DB()
        local mine = type(d) == "table" and type(d.radar) == "table" and type(d.radar.sw) == "table" and d.radar.sw or {}
        if mine.rollin == nil then return mine.shieldalarm == true end
    elseif key == "selfrow" then                             -- (a button for your own buffs: each class its own yes or no)
        local yes = RI.Mine().selfrow
        if yes ~= nil then return yes end
    end
    return sw(key)
end
local setSw = RD.SetSw
function RD.SetSw(key, on)
    if key ~= "selfrow" then return setSw(key, on) end
    RI.Mine(true).selfrow = on and true or false
    return RD.SwApply()
end

-- ------------------------------------------------------------------ what each class keeps on itself
--- { key, word = what it says, any = the spells (one of them is enough), fam = a buff somebody else may give you (Buffs.lua's
--- ids), ids = the same by hand, hand = a weapon's own buff: 0 main hand, 1 off hand }
--- For its button at the bottom (ClassRow.lua): stays = a second press would take it off, calm = never a red edge, len = how long
--- a weapon's buff lasts, items = it comes out of a bottle (CR.POISONS), `first` of them before the others.
--- Names, ids and lengths looked up on Wowhead's Forever pages, 1 Jan 2027. `link`, Soul Link: what you wear has an id of its own.
RI.FAM = {
    SHAMAN = { { key = "water", any = { "Water Shield" }, one = "shield", charges = true }, { key = "lightning", any = { "Lightning Shield" }, one = "shield", charges = true },
               { key = "imbue", word = "Weapon Buff", hand = 0, any = { "Windfury Weapon", "Flametongue Weapon", "Rockbiter Weapon", "Frostbrand Weapon", "Earthliving Weapon" }, len = 3600 } },
    PRIEST = { { key = "inner", any = { "Inner Fire" }, charges = true }, { key = "fort", word = "Fortitude", fam = "fort" }, { key = "spirit", word = "Spirit", fam = "spirit" },
               { key = "form", any = { "Shadowform" }, stays = true }, { key = "shadow", word = "Shadow Protection", fam = "shadow" } },
    DRUID = { { key = "mark", word = "Mark of the Wild", fam = "mark" }, { key = "omen", any = { "Omen of Clarity" } }, { key = "thorns", fam = "thorns" },
              { key = "form", any = { "Moonkin Form" }, stays = true } },
    PALADIN = { { key = "seal", word = "Seal", any = { "Seal of Wisdom", "Seal of Light", "Seal of Righteousness", "Seal of the Crusader", "Seal of Justice", "Seal of Command", "Seal of Fury" } },
                { key = "aura", word = "Aura", any = { "Devotion Aura", "Retribution Aura", "Concentration Aura", "Sanctity Aura", "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" }, stays = true },
                { key = "wisdom", word = "Wisdom", any = { "Blessing of Wisdom" }, ids = { 19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918 }, one = "blessing" },
                { key = "might", word = "Might", any = { "Blessing of Might" }, ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916 }, one = "blessing" },      -- (one blessing of yours on a person)
                { key = "kings", word = "Kings", any = { "Blessing of Kings" }, ids = { 20217, 25898 }, one = "blessing" },
                { key = "fury", any = { "Righteous Fury" } } },
    MAGE = { { key = "armor", word = "Armor", any = { "Mage Armor", "Ice Armor", "Frost Armor", "Molten Armor" } }, { key = "int", word = "Intellect", fam = "int" } },
    WARLOCK = { { key = "armor", word = "Armor", any = { "Demon Armor", "Demon Skin", "Fel Armor" } }, { key = "link", any = { "Soul Link" }, ids = { 19028, 25228 }, stays = true } },
    HUNTER = { { key = "aspect", word = "Aspect", any = { "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack", "Aspect of the Wild", "Aspect of the Beast", "Aspect of the Viper" }, stays = true },
               { key = "trueshot", any = { "Trueshot Aura" }, ids = { 1299346, 1299348, 19506, 20905, 20906 } } },
    WARRIOR = { { key = "shout", word = "Battle Shout", any = { "Battle Shout" }, ids = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 }, calm = true } },                         -- (calm = three minutes long and it costs rage: its button never goes red)
    ROGUE = { { key = "poison", word = "Poison", hand = 0, any = { "Poisons" }, items = true, first = "Instant Poison", len = 1800 },
              { key = "poison2", word = "Offhand Poison", hand = 1, any = { "Poisons" }, items = true, first = "Deadly Poison", len = 1800 } },
}
RI.SEEN = 12                                -- buffs of your own it remembers besides these

function RI.DB()
    local d = NS.DB and NS.DB() or {}
    if type(d.radar) ~= "table" then d.radar = {} end
    if type(d.radar.rollin) ~= "table" then d.radar.rollin = {} end
    return d.radar.rollin
end
--- WHAT EACH CLASS KEEPS FOR ITSELF (2 Jan 2027: the saved file is one for all your characters, so a paladin's ticks took a
--- warlock's away): `by[class]` = { list = the ticks in order, selfrow = true / false, toprow = false (TopRow.lua) }. nil = never touched.
function RI.Mine(write)
    local db, c = RI.DB(), class() or "?"
    if type(db.by) ~= "table" then
        if not write then return {} end
        db.by = {}
    end
    if type(db.by[c]) ~= "table" then
        if not write then return {} end
        db.by[c] = {}
    end
    return db.by[c]
end
local function family(e) return e.fam and NS.FU and NS.FU.Family and NS.FU.Family(e.fam) or nil end
local function spells(e) local f = family(e) return e.any or f and { f.name } or {} end
--- The one you know of it: its picture and, with no word of its own, its name.
function RI.Spell(e)
    for _, n in ipairs(spells(e)) do
        if e.hand then if NS.FM and NS.FM.BookIds and #NS.FM.BookIds(n) > 0 then return n end      -- (Poisons is a skill, not a cast)
        elseif FS.Knows(n) then return n end
    end
    return nil
end
function RI.Word(e) return e.word or RI.Spell(e) or spells(e)[1] or "?" end
--- Has this character something for it now? (the off hand's poison: a weapon in it)
function RI.Can(e)
    if not RI.Spell(e) then return false end
    if e.hand == 1 then return ask(GetInventoryItemID, "player", 17) ~= nil end
    return true
end
--- Every id that counts as "on you".
function RI.Ids(e)
    local want, f = {}, family(e)
    for _, n in ipairs(spells(e)) do for _, id in ipairs(FS.SpellIds(n)) do want[id] = true end end
    for _, id in ipairs(e.ids or {}) do want[id] = true end
    if f then for _, l in ipairs({ f.ids or {}, f.group or {} }) do for _, id in ipairs(l) do want[id] = true end end end
    return want
end
--- All it could remind this character of: the class's own, then what was seen on you.
function RI.All()
    local out, has = {}, {}
    for _, e in ipairs(RI.FAM[class() or ""] or {}) do
        for _, n in ipairs(spells(e)) do has[n] = true end
        if RI.Can(e) then out[#out + 1] = e end
    end
    for _, n in ipairs(FS.List()) do                          -- (named by hand with /bish buff)
        if not has[n] and FS.Knows(n) then has[n] = true out[#out + 1] = { key = "spell:" .. n, any = { n } } end
    end
    for _, n in ipairs(RI.DB().seen or {}) do
        if not has[n] and FS.Knows(n) then has[n] = true out[#out + 1] = { key = "spell:" .. n, any = { n } } end
    end
    return out
end
--- Has one of them charges? Only those can be a button on top of the deck (TopRow.lua).
function RI.Charges() for _, e in ipairs(RI.All()) do if e.charges then return true end end return false end
--- Your own buffs on you now that it did not know: kept, to tick. Out of a fight, when the page opens.
function RI.Look()
    local get, db = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex, RI.DB()
    if fight() or not get or ask(IsMounted) then return 0 end
    local seen, has, n = type(db.seen) == "table" and db.seen or {}, {}, 0
    for _, e in ipairs(RI.All()) do for _, s in ipairs(spells(e)) do has[s] = true end end
    for i = 1, 40 do
        local ok, a = pcall(get, "player", i, "HELPFUL")
        if not ok or type(a) ~= "table" then break end
        local name, by = NS.Plain(a.name), NS.Plain(a.sourceUnit)
        if type(name) == "string" and by == "player" and not has[name] and FS.Knows(name) and #seen < RI.SEEN then
            has[name], seen[#seen + 1], n = true, name, n + 1
        end
    end
    if n > 0 then db.seen = seen end
    return n
end
--- What it starts with: the buff the addon watched for you already, else the class's first.
function RI.Start()
    local name, all = FS.List()[1], RI.All()
    for _, e in ipairs(all) do for _, s in ipairs(spells(e)) do if s == name then return { e.key } end end end
    return all[1] and { all[1].key } or {}
end
--- The ticks of your class. None yet: what the one list for everybody had for it (until 2 Jan 2027; it stays in the file as it was),
--- and if that names nothing of your class, what it starts with.
local function ticked()
    local list = RI.Mine().list
    if type(list) == "table" then return list end
    local old, out, has = RI.DB().list, {}, {}
    for _, e in ipairs(RI.FAM[class() or ""] or {}) do has[e.key] = true end
    for _, e in ipairs(RI.All()) do has[e.key] = true end
    for _, k in ipairs(type(old) == "table" and old or {}) do if has[k] then out[#out + 1] = k end end
    return out[1] and out or RI.Start()
end
--- Your picks, the most important first: { entry, ... }, only what you can cast.
function RI.Plan()
    local by, out, list = {}, {}, nil
    if RI.over and RI.over.list then list = {} for i, e in ipairs(RI.All()) do list[i] = e.key end end
    for _, e in ipairs(RI.All()) do by[e.key] = e end
    local worn = {}                                          -- (`one`: only one of these can be on you, so only the first in the list is asked for)
    for _, k in ipairs(list or ticked()) do
        local e = by[k]
        if e and #out < RI.MOST and (RI.over or not (e.one and worn[e.one])) then
            out[#out + 1] = e
            if e.one then worn[e.one] = true end
        end
    end
    return out
end
local function keys()
    local out = {}
    for i, k in ipairs(ticked()) do out[i] = k end
    return out
end
function RI.InPlan(key) for i, k in ipairs(keys()) do if k == key then return i end end return nil end
--- In or out. nil + why when the plan is full.
function RI.Pick(key, on)
    if fight() then return nil, "after the fight" end
    RI.over = nil
    local list, i = keys(), RI.InPlan(key)
    if on and not i then
        local one, same = nil, {}
        for _, e in ipairs(RI.All()) do if e.key == key then one = e.one end end
        for _, e in ipairs(RI.All()) do if one and e.one == one then same[e.key] = true end end
        for j = #list, 1, -1 do                              -- the other shield goes out: you can wear one. It gives its place, so this fits a full plan too
            if same[list[j]] then
                if i then table.remove(list, i) end
                list[j], i = key, j
            end
        end
        if not i then
            if #RI.Plan() >= RI.MOST then return nil, RI.MOST .. " is the most: take one out first" end
            list[#list + 1] = key
        end
    elseif not on and i then table.remove(list, i) end
    RI.Mine(true).list = list
    RI.Build()
    if RD.Sw("cbtns") and RD.Active and RD.Active() then RD.Arm() end      -- (its button comes, goes or changes place: ClassRow.lua)
    return true
end
--- Up or down in the plan: past the next one you see (one you cannot cast now is in the list and not on the page).
function RI.Move(key, by)
    if fight() then return nil, "after the fight" end
    local list, i = keys(), RI.InPlan(key)
    local seen, to = {}, i
    for _, e in ipairs(RI.All()) do seen[e.key] = true end
    repeat to = to and to + by until not (to and list[to]) or seen[list[to]]
    if not i or not list[to] then return nil end
    list[i], list[to] = list[to], list[i]
    RI.Mine(true).list = list
    RI.Build()
    if RD.Sw("cbtns") and RD.Active and RD.Active() then RD.Arm() end      -- (its button comes, goes or changes place: ClassRow.lua)
    return true
end

-- ------------------------------------------------------------------ how it looks
--- { key, words, { { value, word, tip }, ... } }; the first one = what it starts with.
RI.OPTS = {
    { "look", "How it looks", { { "tile", "Bar", "As wide as your boxes, right over them." }, { "words", "Words", "The biggest: the name, over your character." },
                                { "pic", "Picture", "The spell's picture alone, over your character. Red round it: the first of your list." } } },
    { "again", "After it rolled in", { { "once", "Stand still" }, { "keep", "Keep flashing", "It flashes until you cast it." } } },
    { "when", "When", { { "fight", "In a fight" }, { "always", "Always", "Also while you walk around." } } },
    { "many", "More than one gone", { { "first", "One by one", "The first of your list. Cast it and the next one rolls in." }, { "all", "All of them", "On top of each other, the first one lowest and red." } } },
}
function RI.Get(key)
    local v = RI.over and RI.over[key] or RI.DB()[key]
    for _, o in ipairs(RI.OPTS) do
        if o[1] == key then
            for _, c in ipairs(o[3]) do if c[1] == v then return v end end
            return o[3][1][1]
        end
    end
    return nil
end
function RI.Set(key, v)
    if fight() then return nil, "after the fight" end
    RI.over = nil
    RI.DB()[key] = v
    RI.Build()
    return true
end

--- FOR THE PROBE (Arn, 28 Dec 2026: "i dont want to turn on every setting by hand"): looks lie over the saved ones until the empty word or a /reload; NOTHING is saved. "look=words again=keep list=all".
function RI.Over(text)
    if fight() then return nil end
    RI.over = nil
    for k, v in (text or ""):gmatch("(%a+)=(%a+)") do RI.over = RI.over or {} RI.over[k] = v end
    RI.TryStop()
    RI.Build() RI.Listen()
    return RI.over
end

--- One screen pixel in this frame's units is 1: the scale for a frame on UIParent. And how much bigger than on a 1440 screen.
function RI.Pixels()
    local tall = 1440
    if GetPhysicalScreenSize then
        local ok, _, h = pcall(GetPhysicalScreenSize)
        h = ok and NS.Plain(h)
        if type(h) == "number" and h > 0 then tall = h end
    end
    local s = ask(function() return UIParent:GetEffectiveScale() end)
    return 768 / tall / (type(s) == "number" and s > 0 and s or 1), math.max(0.75, math.min(1.6, tall / 1440))
end
local function high(look, k) for _, l in ipairs(RI.LOOKS) do if l[1] == look then return math.floor(l[3] * k + 0.5) end end return 44 end

local function make(parent, level)
    local ok, f = pcall(CreateFrame, "Frame", nil, parent, RI.TEMPLATE)
    if not ok or not f then RI.failed = "the game has no " .. RI.TEMPLATE return nil end
    if f.EnableMouse then f:EnableMouse(false) end
    if level then f:SetFrameLevel(level) end
    return f
end
--- One side of the bar: its ground, the picture, the words - ONE piece ("dont do every letter roll the whole bar rolls as if its one letter", Arn, 28 Dec 2026).
local function face(parent, d, level)
    local f = make(parent, level)
    if not f then return nil end
    f:SetAllPoints(parent)
    f.ground = f:CreateTexture(nil, "BACKGROUND")
    f.ground:SetAllPoints(f)
    f.ground:SetColorTexture(d.ground[1], d.ground[2], d.ground[3], 1)
    if d.pic then                                            -- the picture alone, its colour round it (Arn, 28 Dec 2026: "why would it say picuture and also say the words")
        f.icon = f:CreateTexture(nil, "ARTWORK")
        f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
        f.icon:SetSize(d.pic, d.pic)
        f.icon:SetTexture(d.icon)
        if f.icon.SetTexCoord then f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        return f
    end
    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetFont(RI.FONT, d.size, d.ink == RI.DARK and "" or "OUTLINE")      -- (a black line round dark letters is a smudge)
    f.text:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.text:SetTextColor(d.ink[1], d.ink[2], d.ink[3], 1)
    f.text:SetText(d.text)
    return f
end
-- A FACE'S TURNS, PLAYED BY THE CLIENT: { { wait, seconds, alpha from, alpha to (nil = as it is), slide up, rest after }, ... }, one after the other. MEASURED LIVE 28 Dec 2026: Scale steps MULTIPLY (a side
-- once shrunk never grew back, both words lay over each other) and do not shrink letters at all. So: Alpha (each step says its own value) and Translation (they add up). Never a Scale here.
local function turns(f, list, loop)
    local ok, g = pcall(f.CreateAnimationGroup, f)
    if not ok or not g then return nil end
    for n, t in ipairs(list) do
        local function step(kind)
            local a = g:CreateAnimation(kind)
            a:SetOrder(n)
            a:SetStartDelay(t[1]) a:SetDuration(t[2]) a:SetEndDelay(t[6] or 0)
            return a
        end
        if t[3] then local a = step("Alpha") a:SetFromAlpha(t[3]) a:SetToAlpha(t[4]) end
        if t[5] ~= 0 then local a = step("Translation") a:SetOffset(0, t[5]) if t[2] > RI.JUMP and a.SetSmoothing then a:SetSmoothing("OUT") end end
    end
    if loop then g:SetLooping("REPEAT") end
    return g
end
--- The wheel `w` x `h`: `a` rolls in from the top. One that keeps rolling has `b` on its other side.
function RI.Wheel(parent, w, h, a, keep)
    local d = make(parent)
    if not d then return nil end
    d:SetSize(w, h)
    local R, J, up, F = RI.ROLL, RI.JUMP, math.floor(h * RI.SLIDE + 0.5), RI.FLASH
    d.a = face(d, a, d:GetFrameLevel() + 2)
    if not d.a then return nil end
    d.groups = { turns(d.a, { { 0, J, 1, 0, up }, { 0, R, 0, 1, -up } }) }                                      -- (never played = it stands there)
    if keep then d.groups[2] = turns(d, { { 0, F, 1, RI.LOW, 0 }, { 0, F, RI.LOW, 1, 0 } }, true) end      -- (on the frame round it: the roll has the inner one's alpha)
    return d
end
--- How wide these letters stand, in the row's own pixels. Asked on a line of its own that nobody sees: nothing below a container may be measured.
function RI.Wide(text, size)
    local r = RI.ruler
    if not r then
        r = CreateFrame("Frame", nil, UIParent)
        r:SetAlpha(0)
        r.text = r:CreateFontString(nil, "OVERLAY")
        r.text:SetPoint("CENTER", r, "CENTER", 0, 0)
        RI.ruler = r
    end
    r:SetScale((RI.Pixels()))
    r.text:SetFont(RI.FONT, size, "OUTLINE")
    r.text:SetText(text)
    local w = NS.Plain(ask(r.text.GetStringWidth, r.text))
    return type(w) == "number" and w > 0 and w or #text * size * 0.66
end
--- The biggest letters up to `size` with which this fits into `room`.
local function fit(text, size, room)
    local w = RI.Wide(text, size)
    while w > room and size > 12 do size = math.max(12, math.min(size - 1, math.floor(size * room / w))) w = RI.Wide(text, size) end
    return size, w
end
--- One buff's row: `o` = { look, keep, w, h, k, first }.
function RI.Row(parent, e, o)
    local row = make(parent)
    if not row then return nil end
    row:SetSize(o.w, o.h)
    row.wheels, row.word = {}, RI.Word(e):upper()
    local tall, bar = o.h - 3, o.look == "tile"
    local pic = o.look == "pic" and tall - 2 * math.max(3, math.floor(tall / 20)) or nil
    local size, w = fit(row.word, math.floor(o.h * 0.66), o.w - (bar and 24 or 60))
    local wide = bar and o.w or pic and tall or math.floor(w + size + 0.5)
    local function side(text)
        return { text = text, size = size, pic = pic, ink = o.first and RI.WHITE or RI.DARK, ground = o.first and RI.RED or RI.AMBER,
                 icon = pic and (ask(NS.SpellPic, (RI.Spell(e))) or (e.hand and ask(GetInventoryItemTexture, "player", 16 + e.hand)) or 136048) }
    end
    local d = RI.Wheel(row, wide, tall, side(row.word), o.keep)
    if not d then return nil end
    d:SetPoint("LEFT", row, "LEFT", math.floor((o.w - wide) / 2), 0)
    row.wheels[1] = d
    return row
end
function RI.Play(row, on)
    for _, d in ipairs(row and row.wheels or {}) do
        for _, g in ipairs(d.groups) do g:Stop() if on then g:Play() end end
    end
end

-- ------------------------------------------------------------------ the game's own scales
--- A container on you that the game makes `w` x `h` bigger while the buff is up.
function RI.Gate(parent, e, w, h)
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    if not ok or not c or not (c.AddAuraGroup and c.SetFlowLayoutPadding) then RI.failed = "the game would not build it" return nil end
    c:SetSize(1, 1)
    c:SetUnit("player")
    local lay = { elementWidth = w, elementHeight = h }
    local function bare(b) for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do if b[m] then pcall(b[m], b, false) end end end
    RI.made = RI.made + 1
    ok = pcall(function()
        c:SetFlowLayoutPadding(1, 0, 1, 0)                   -- (never 0 wide: a frame with no size has no edge to hang on)
        if e.hand then
            c:SetItemEnchantmentLayout(lay)
            c:AddItemEnchantment(e.hand, { initializeFrame = bare })
        else
            c:AddAuraGroup("BiSRoll" .. RI.made, "HELPFUL", { maxFrameCount = 1, candidateFilters = { includeSpellIDs = RI.Ids(e) }, layout = lay, initializeFrame = bare })
        end
    end)
    if not ok then RI.failed = "the game would not take the buff" pcall(c.SetEnabled, c, false) return nil end
    if c.SetEnabled then c:SetEnabled(true) end
    if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
    return c
end
--- Hangs row k on the scales so that it stands at its place only while it is missing. `before` = the scale of the row before.
function RI.Hang(host, row, e, k, many, h, before)
    local W, g, c = RI.AWAY, nil, nil
    if many == "all" then
        g = RI.Gate(host, e, W, h)
        if not g then return nil end
        if before then g:SetPoint("TOPLEFT", before, "BOTTOMLEFT", 0, h + 1) else g:SetPoint("TOPLEFT", host, "BOTTOMLEFT", 0, 0) end
        c = g
    else
        g, c = RI.Gate(host, e, W * k, 1), RI.Gate(host, e, W, 1)
        if not (g and c) then return nil end
        if before then
            g:SetPoint("TOPLEFT", before, "TOPRIGHT", -(W + 1) * (k - 1), 0)
            c:SetPoint("TOPLEFT", before, "TOPRIGHT", 0, 0)
        else
            g:SetPoint("TOPLEFT", host, "BOTTOMLEFT", 0, 0)
            c:SetPoint("TOPLEFT", host, "BOTTOMLEFT", 0, 0)
        end
    end
    row:SetPoint("BOTTOMLEFT", g, "TOPRIGHT", -1, 0)
    row.gates = c == g and { g } or { g, c }
    return c
end

-- ------------------------------------------------------------------ where it stands
--- The frame it stands on (letters), and that frame's width in screen pixels.
function RI.Under()
    local head, foot
    if NS.BT and NS.BT.Head then head, foot = NS.BT.Head() end
    if not head and NS.FG and NS.FG.anchor and NS.IsShown and NS.IsShown() then head = NS.FG.anchor end
    if not head then return nil end
    local w = ask(function() return head:GetWidth() * head:GetEffectiveScale() / UIParent:GetEffectiveScale() end)
    return head, type(w) == "number" and w > 0 and w or nil, foot
end
--- The room the lines over the deck leave for the letters (BossTimes.lua, Ask.lua), in UIParent's units.
function RI.Room()
    local h = RI.host
    if not (h and h.live and h.look == "tile" and h.on) then return 0 end
    return (h.many == "all" and #h.rows or 1) * h.h * h:GetScale() + 4
end
--- Is this what tells you now? Then the thin red band (ShieldAlarm.lua) and its room are gone (Arn, 28 Dec 2026, with both on his screen: "still got 2").
function RI.Stands() return NS.TP and NS.TP.On() or RI.Want() and not RI.failed and #RI.Plan() > 0 end
--- Your plan without what has its own button on top of the deck (TopRow.lua: never twice). Over your character it is another place, and your pick.
function RI.Shown()
    local plan, out = RI.Plan(), {}
    if RI.over or RI.Get("look") ~= "tile" or not NS.TP then return plan end
    for _, e in ipairs(plan) do if not NS.TP.Takes(RI.Spell(e)) then out[#out + 1] = e end end
    return out
end
function RI.Want()
    if not RD.Sw("rollin") and not RI.over then return false end
    if NS.FI and NS.FI.on then return false end               -- (the deck is introducing itself)
    return NS.FA and NS.FA.Available and NS.FA.Available() and true or false
end
local function host(key)
    local h = RI[key]
    if not h then
        h = make(UIParent)
        if not h then return nil end
        h:SetFrameStrata(key == "demo" and "HIGH" or "LOW")        -- behind every window (Arn, 28 Dec 2026: it lay over his open bags); "Show me" over the page it is pressed on
        h.rows, h.key = {}, key
        RI[key] = h
    end
    return h
end
local function place(h, look, n)
    local s, k = RI.Pixels()
    local head, w, foot = RI.Under()
    h.look, h.h = look, high(look, k)
    h:SetScale(s)
    h:ClearAllPoints()
    if look == "tile" then
        w = math.floor(math.max(320, math.min(900 * k, (w or 520) / s)) + 0.5)
        h:SetSize(w, h.h)
        local top = head and ask(function() return head:GetTop() * head:GetEffectiveScale() end)
        local screen = ask(function() return UIParent:GetHeight() * UIParent:GetEffectiveScale() end)
        local need = n * h.h * s * (ask(function() return UIParent:GetEffectiveScale() end) or 1)
        if not head then h:SetPoint("CENTER", UIParent, "CENTER", 0, -200 * k)
        elseif foot and top and screen and top + need > screen then h:SetPoint("TOP", foot, "BOTTOM", 0, -4 - (n - 1) * h.h)      -- (the screen ends there)
        else h:SetPoint("BOTTOM", head, "TOP", 0, 4) end
    else
        w = math.floor(1200 * k)
        h:SetSize(w, h.h)
        h:SetPoint("BOTTOM", UIParent, "CENTER", 0, math.floor(150 * k))
    end
    return w, h.h, k
end
--- Takes a host's rows down: the game stops looking, the frames rest.
local function drop(h)
    for _, row in ipairs(h and h.rows or {}) do
        RI.Play(row, false)
        for _, g in ipairs(row.gates or {}) do if g.SetEnabled then pcall(g.SetEnabled, g, false) end if g.Hide then pcall(g.Hide, g) end end
        row:Hide()
    end
    if h then h.rows, h.sig, h.live = {}, nil, false end
end

--- Builds it for your picks; the same again = nothing. Never in a fight.
function RI.Build()
    if fight() then RI.late = true return false end
    RI.late = nil
    local h = RI.host
    if not RI.Want() then drop(h) RI.See() return false end
    local plan = RI.Shown()
    h = host("host")
    if not h or #plan == 0 then drop(h) RI.See() return false end
    local look, again, many = RI.Get("look"), RI.Get("again"), RI.Get("many")
    local w, tall, k = place(h, look, #plan)
    local sig = { look, again, many, w, tall }
    h.ids = {}
    for _, e in ipairs(plan) do
        local ids = {}
        for id in pairs(RI.Ids(e)) do ids[#ids + 1], h.ids[id] = id, true end
        table.sort(ids)
        sig[#sig + 1] = e.key .. "=" .. RI.Word(e) .. "=" .. table.concat(ids, ",")
    end
    sig = table.concat(sig, "|")
    if sig ~= h.sig then
        drop(h)
        RI.failed = nil
        local before
        for i, e in ipairs(plan) do
            local row = RI.Row(h, e, { look = look, keep = again == "keep", w = w, h = tall, k = k, first = i == 1 or many == "first" })
            before = row and RI.Hang(h, row, e, i, many, tall, before)
            if row then row.key = e.key h.rows[i] = row end
            if not before then local why = RI.failed drop(h) RI.failed = why RI.See() return false end
        end
        h.sig, h.many, h.live = sig, many, true
    end
    RI.See()
    return true
end

--- On the screen now? Alive, and in a fight unless you want it always. Alpha only: a fight may refuse the rest.
function RI.See()
    local h = RI.host
    if not h then return false end
    local on = h.live and (RI.Get("when") == "always" or RI.fighting == true) and (not RI.over or not RI.fighting or RD.Sw("rollin")) and not RI.dead and not RI.try or false
    h:SetAlpha(on and 1 or 0)
    if on ~= h.on then
        h.on = on
        for _, row in ipairs(h.rows) do RI.Play(row, on) end
    end
    return on
end
--- Roll in again (standing still between two times).
function RI.Again()
    local h = RI.host
    if not (h and h.on) then return false end
    for _, row in ipairs(h.rows) do RI.Play(row, true) end
    return true
end

-- ------------------------------------------------------------------ show me: the same rows, no buff asked
RI.SHOW = 2.6
--- The plan played once: all of it gone, then cast one after the other. Answers how many it shows.
function RI.Try()
    if fight() or not (C_Timer and C_Timer.After) then return 0 end
    local plan = RI.Plan()
    if #plan == 0 then return 0 end
    local h = host("demo")
    if not h then return 0 end
    drop(h)
    local look, many = RI.Get("look"), RI.Get("many")
    local w, tall, k = place(h, look, #plan)
    for i, e in ipairs(plan) do
        local row = RI.Row(h, e, { look = look, keep = RI.Get("again") == "keep", w = w, h = tall, k = k, first = i == 1 or many == "first" })
        if not row then drop(h) return 0 end
        h.rows[i] = row
        row:Hide()
    end
    local all, mine = h.rows, {}
    RI.try = mine
    RI.See()
    local function step(i)
        if RI.try ~= mine then return end
        if fight() or i > #all then return RI.TryStop() end
        for j, row in ipairs(all) do
            local up = j >= i and (many == "all" or j == i)
            row:ClearAllPoints()
            row:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, many == "all" and (j - i) * tall or 0)
            if up and not row:IsShown() then row:Show() RI.Play(row, true) elseif not up then RI.Play(row, false) row:Hide() end
        end
        C_Timer.After(RI.SHOW, function() step(i + 1) end)
    end
    step(1)
    return #all
end
function RI.TryStop()
    RI.try = nil
    drop(RI.demo)
    RI.See()
end

-- ------------------------------------------------------------------ what it listens to
--- The thin band steps aside for this one, and comes back when this one cannot stand: the deck is laid out again for its room.
local build = RI.Build
function RI.Build()
    local done = build()
    if RI.laid ~= nil and not fight() and RI.laid ~= RI.Stands() and RD.Sw("shieldalarm") and RD.Active and RD.Active() then
        RI.laid = nil
        RD.Arm()
    end
    return done
end
function RI.Soon()
    RI.Listen()                                               -- (at once, in the game's own event or your click: from the timer the gamepad UI refuses it, and the row stayed deaf)
    if RI.armed or not (C_Timer and C_Timer.After) then return false end
    RI.armed = true
    C_Timer.After(0.3, function() RI.armed = nil RI.Build() end)
    return true
end
local ev = CreateFrame("Frame")
RI.ev = ev
RI.EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "SPELLS_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "COMBAT_TEXT_UPDATE" }
--- Off = deaf.
function RI.Listen()
    local on = RI.Want()
    if on == ev.on then return on end
    ev.on = on
    if on then RI.fighting = fight() end                      -- (switched on in the middle of a fight: it did not hear the pull)
    for _, e in ipairs(RI.EVENTS) do NS.Hear(ev, e, on) end
    NS.Hear(ev, "UNIT_SPELLCAST_SUCCEEDED", on, "player")
    return on
end
ev:SetScript("OnEvent", function(_, e, a, _, id)
    if e == "PLAYER_REGEN_DISABLED" then
        RI.fighting = true
        if RI.try then RI.TryStop() end
        RI.See()
    elseif e == "PLAYER_REGEN_ENABLED" then
        RI.fighting = false
        if RI.over then RI.over = nil RI.late = true end          -- (a pull in the middle of the probe's round: back to yours)
        RI.See()
        if RI.late then RI.Build() end
    elseif e == "PLAYER_DEAD" then RI.dead = true RI.See()
    elseif e == "PLAYER_ALIVE" or e == "PLAYER_UNGHOST" then RI.dead = ask(UnitIsDeadOrGhost, "player") == true RI.See()
    elseif e == "COMBAT_TEXT_UPDATE" then if NS.Plain(a) == "SPELL_AURA_END" then RI.Again() end
    elseif e == "UNIT_SPELLCAST_SUCCEEDED" then              -- (one of the plan is back: the next one comes)
        local h = RI.host
        if h and h.on and h.many == "first" and #h.rows > 1 and h.ids[NS.Plain(id) or 0] then RI.Again() end
    elseif e == "PLAYER_LOGIN" then RI.dead = ask(UnitIsDeadOrGhost, "player") == true RI.fighting = fight() RI.Soon()
    else RI.Soon() end
end)
ev:RegisterEvent("PLAYER_LOGIN")
-- the deck lays itself out: another width, another place, or the switch just changed
local band = RD.ShieldBand
if band then function RD.ShieldBand(...) RI.laid = RI.Stands() RI.Soon() return band(...) end end
local apply = RD.SwApply
if apply then function RD.SwApply(...) RI.Soon() return apply(...) end end

-- ------------------------------------------------------------------ the BUFFS tab of BiS>Deck
RI.ROWS = 9
function RI.Page(card)
    if RI.page then return RI.page end
    local K = NS.CU and NS.CU.Kit
    if not K then return nil end
    local INK, DIM, ACC, GOLD, GOOD = K.tones()
    local p = CreateFrame("Frame", nil, card)
    p:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -24)
    p:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", 0, 0)
    p.tones = { INK = INK, DIM = DIM, ACC = ACC }
    local head = K.text(p, 9, GOLD)
    head:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -6)
    head:SetText("ROLLS IN WHEN IT IS GONE - THE FIRST ONE FIRST")
    p.rows = {}
    local function say(ok, why) p.why = not ok and why or nil RI.Paint() end
    for i = 1, RI.ROWS do
        local row = CreateFrame("Button", nil, p)
        row:SetSize(216, 20)
        row:SetPoint("TOPLEFT", p, "TOPLEFT", 6, -20 - (i - 1) * 21)
        K.hoverRow(row)
        row.tick = CreateFrame("Frame", nil, row)
        row.tick:SetSize(11, 11)
        row.tick:SetPoint("LEFT", row, "LEFT", 5, 0)
        K.edges(row.tick, DIM)
        row.fill = row.tick:CreateTexture(nil, "ARTWORK")
        row.fill:SetPoint("TOPLEFT", row.tick, "TOPLEFT", 2, -2)
        row.fill:SetPoint("BOTTOMRIGHT", row.tick, "BOTTOMRIGHT", -2, 2)
        row.fill:SetColorTexture(GOOD[1], GOOD[2], GOOD[3], 1)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(16, 16)
        row.icon:SetPoint("LEFT", row.tick, "RIGHT", 5, 0)
        if row.icon.SetTexCoord then row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        row.text = K.text(row, 10, INK)
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
        row.text:SetWidth(134)
        row.text:SetJustifyH("LEFT")
        if row.text.SetWordWrap then row.text:SetWordWrap(false) end
        row.up = K.button(row, 14, 14, "^", function() say(RI.Move(row.key, -1)) end)
        row.up:SetPoint("RIGHT", row, "RIGHT", -18, 0)
        row.down = K.button(row, 14, 14, "v", function() say(RI.Move(row.key, 1)) end)
        row.down:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        row:SetScript("OnClick", function() say(RI.Pick(row.key, not RI.InPlan(row.key))) end)
        row:Hide()
        p.rows[i] = row
    end
    p.sw = K.button(p, 216, 18, "", function() RD.SetSw("rollin", not RD.Sw("rollin")) RI.Build() RI.Listen() say(true) end)
    p.sw:SetPoint("TOPLEFT", p, "TOPLEFT", 234, -6)
    p.opts = {}
    local y = -34
    for _, o in ipairs(RI.OPTS) do
        local t = K.text(p, 9, GOLD)
        t:SetPoint("TOPLEFT", p, "TOPLEFT", 234, y)
        t:SetText(o[2]:upper())
        local n, gap = #o[3], 4
        local w = math.floor((216 - (n - 1) * gap) / n)
        for i, c in ipairs(o[3]) do
            local b = K.button(p, w, 18, c[2], function() say(RI.Set(o[1], c[1])) end)
            b:SetPoint("TOPLEFT", p, "TOPLEFT", 234 + (i - 1) * (w + gap), y - 13)
            b.opt, b.value = o[1], c[1]
            if c[3] then
                b:HookScript("OnEnter", function(self) if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:AddLine(c[3], 1, 1, 1, true) GameTooltip:Show() end end)
                b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            end
            p.opts[#p.opts + 1] = b
        end
        y = y - 40
    end
    p.try = K.button(p, 216, 20, "Show me", function() local n = RI.Try() say(n > 0, "tick a buff first") end)
    p.try:SetPoint("TOPLEFT", p, "TOPLEFT", 234, y)
    p.status = K.text(p, 9, ACC)
    p.status:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 10, 46)
    p.status:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -10, 46)
    p.status:SetJustifyH("LEFT")
    p:SetScript("OnShow", function() p.why = nil RI.Look() RI.Paint() end)
    p:SetScript("OnHide", function() if RI.try then RI.TryStop() end end)
    RI.page = p
    return p
end
--- The rows of the page: your plan in its order, then the rest.
function RI.Rows()
    local by, out, used = {}, {}, {}
    local all = RI.All()
    for _, e in ipairs(all) do by[e.key] = e end
    for _, k in ipairs(keys()) do if by[k] then used[k] = true out[#out + 1] = { e = by[k], place = #out + 1 } end end
    for _, e in ipairs(all) do if not used[e.key] then out[#out + 1] = { e = e } end end
    return out
end
function RI.Paint()
    local p = RI.page
    if not p then return 0 end
    local rows, T = RI.Rows(), p.tones
    for i, row in ipairs(p.rows) do
        local r = rows[i]
        row:SetShown(r ~= nil)
        if r then
            row.key = r.e.key
            local c = r.place and T.INK or T.DIM
            row.text:SetText((r.place and r.place .. ". " or "") .. RI.Word(r.e))
            row.text:SetTextColor(c[1], c[2], c[3], 1)
            row.fill:SetShown(r.place ~= nil) row.up:SetShown(r.place ~= nil) row.down:SetShown(r.place ~= nil)
            row.icon:SetTexture(ask(NS.SpellPic, RI.Spell(r.e)) or 136048)
        end
    end
    local on = RD.Sw("rollin")
    p.sw.text:SetText(on and "It is on" or "It is off: turn it on")
    for _, b in ipairs(p.opts) do
        local lit = RI.Get(b.opt) == b.value
        local c = lit and T.ACC or T.DIM
        b.text:SetTextColor(c[1], c[2], c[3], 1)
        for _, e in ipairs(b.edges) do e:SetColorTexture(T.ACC[1] * (lit and 1 or 0.3), T.ACC[2] * (lit and 1 or 0.3), T.ACC[3] * (lit and 1 or 0.3), 1) end
    end
    p.status:SetText(p.why or RI.failed or (#rows == 0 and "No buff of your own in your spellbook yet." or "A buff missing here? Cast it on yourself and open this page again."))
    return #rows
end

function RI.Report()
    if RI.failed then return "missing buffs: " .. RI.failed end
    if not RD.Sw("rollin") then return "missing buffs: off (/bish rollin on)" end
    local out = {}
    for i, e in ipairs(RI.Plan()) do out[i] = i .. ". " .. RI.Word(e) end
    return "missing buffs roll in: " .. (#out > 0 and table.concat(out, "  ") or "nothing ticked")
end
--- /bish rollin [on | off | try]: no word opens its page. (over ...: the probe's)
function NS.DO.rollin(word)
    if word and word:find("^over") then return RI.Over(word:sub(5)) end
    if word == "on" or word == "off" then
        RD.SetSw("rollin", word == "on")
        RI.Build() RI.Listen() RI.Paint()
        NS.Print("%s", RI.Report())
        return word == "on"
    end
    if word == "try" then
        local n = RI.Try()
        if n == 0 then NS.Print("%s", fight() and "after the fight" or RI.Report()) end
        return n
    end
    local done = NS.TB and NS.TB.Door("buffs")
    if done ~= nil then return done end
    return NS.CU and NS.CU.Open and NS.CU.Open("buffs") or false
end
