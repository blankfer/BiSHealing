--[[
  BiS Healing :: Buffs.lua - BiS> now's buff buttons (4 Nov 2026). Plan: dev/BUFFS.md.

  Arn, 24 Oct: "if a class is capable of buffing like priest fortitude or druid mark of the wild ... a button in bis
  now that chooses the best target to buff". 4 Nov, starting it: "make it smart for classes each get their buff
  buttons". So one button per buff THIS character has trained - the spellbook decides, never a class check: a priest
  gets Fortitude (and Divine Spirit, Shadow Protection once learned), a druid Mark of the Wild and Thorns, a mage
  Arcane Intellect. Paladins get nothing here: Pally Power does blessings.

  OFF BY DEFAULT (`/bish buffs`). Shadow Protection is off inside that too: it is a buff for some fights, not for
  every pull, and a button that is always lit is a button you learn to ignore.

  WHAT IT MAY READ (probe round 1, 4 Nov, BUFFS.md section 7): out of combat a party member's buff answers
  C_UnitAuras.GetUnitAuraBySpellID with a plain expirationTime; UnitLevel, range and "usable" are plain. In combat
  the auras go secret - so this is an out-of-combat job, and in a fight nothing here runs at all.

  THE TRAP THE PROBE FOUND: `/cast [@party1] Power Word: Fortitude` with party1 out of range did not refuse - the buff
  landed on the priest. So nobody is aimed at unless the client says they are in range.

  WHAT IT COSTS: the aura answer is kept per person until that person's UNIT_AURA, so a fully buffed raid looked at
  again costs one UnitExists a person. Range, AFK and the rest are asked only of someone who needs the buff.
]]

local ADDON, NS = ...
NS = NS or {}
local FU = {}
NS.FU = FU

--- THE BUFFS. `ids` are every rank's spell id (classic-era ids; rank 1 of Fortitude, 1243, measured on Forever 4 Nov)
--- and are used only to READ the buff on someone - which rank they wear, from anyone. The cast goes by name and
--- the rank this character has in its own book. `learn` is the level each rank is trained at; `group` the raid
--- version's ids, which count as "has it". `who`: all, mana (mana users only), tank (tanks only).
--- `slot` is the digit the macro row stores this buff's switch under - a promise, never reused.
--- `groupName` is the raid version's spell, `reagents` its reagent per rank (item ids; classic-era, UNVERIFIED on Forever -
--- the group spells come from BOOKS there, never the trainer). `dur` = the buff's length when the client does not say
--- (the aura's own `duration` wins). `who = "first"` (Thorns, 6 Dec 2026, Arn: "prio the tank first and then myself and
--- then others"): everyone may have it, the tank before you before the rest - even before someone missing it.
FU.FAMILIES = {
    { key = "fort", slot = 1, word = "Fortitude", name = "Power Word: Fortitude", who = "all",
      ids = { 1243, 1244, 1245, 2791, 10937, 10938 }, learn = { 1, 12, 24, 36, 48, 60 }, group = { 21562, 21564 },
      groupName = "Prayer of Fortitude", reagents = { 17029, 17029 }, dur = 1800 },
    { key = "spirit", slot = 2, word = "Spirit", name = "Divine Spirit", who = "mana",
      ids = { 14752, 14818, 14819, 27841 }, learn = { 30, 40, 50, 60 }, group = { 27681 },
      groupName = "Prayer of Spirit", reagents = { 17029 }, dur = 1800 },
    { key = "shadow", slot = 3, word = "Shadow Protection", name = "Shadow Protection", who = "all", off = true,
      ids = { 976, 10957, 10958 }, learn = { 30, 42, 56 }, group = { 27683 },
      groupName = "Prayer of Shadow Protection", reagents = { 17029 }, dur = 600 },
    { key = "mark", slot = 4, word = "Mark", name = "Mark of the Wild", who = "all",
      ids = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, learn = { 1, 10, 20, 30, 40, 50, 60 }, group = { 21849, 21850 },
      groupName = "Gift of the Wild", reagents = { 17021, 17026 }, dur = 1800 },
    { key = "thorns", slot = 5, word = "Thorns", name = "Thorns", who = "first",
      ids = { 467, 782, 1075, 8914, 9756, 9910 }, learn = { 6, 14, 24, 34, 44, 54 }, dur = 600 },
    { key = "int", slot = 6, word = "Intellect", name = "Arcane Intellect", who = "mana",
      ids = { 1459, 1460, 1461, 10156, 10157 }, learn = { 1, 14, 28, 42, 56 }, group = { 23028 },
      groupName = "Arcane Brilliance", reagents = { 17020 }, dur = 1800 },
}
--- The colours (6 Dec 2026, Arn: "yellow when 10% time left, red when less than 1% time left"): a share of the buff's
--- own length.
FU.AMBER_LEFT = 0.10
FU.RED_LEFT = 0.01

--- Under five minutes left counts as needing it again: a buff that drops mid-pull cannot be put back.
FU.SOON = 300
--- A buff rank may go on a target this many levels under the level it is learned at (the classic rule; the
--- "Target is too low level" a macro cast gets instead of a quiet downrank - forum reports, UNVERIFIED on Forever).
FU.LEVEL_GAP = 10

function FU.Family(key)
    for _, f in ipairs(FU.FAMILIES) do if f.key == key then return f end end
    return nil
end

local function plain(v)
    if NS.Plain then return NS.Plain(v) end
    return v
end

local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    return a, b
end

------------------------------------------------------------------ switches --

--- Is the whole helper on (off by default)?
function FU.Enabled()
    local d = NS.DB and NS.DB()
    return type(d) == "table" and d.buffs == true
end

--- Is this one buff switched on? Each is on once the helper is, except the ones marked `off`.
function FU.FamilyOn(fam)
    local d = NS.DB and NS.DB()
    local picks = type(d) == "table" and type(d.buffFam) == "table" and d.buffFam or nil
    if picks and picks[fam.key] ~= nil then return picks[fam.key] == true end
    return not fam.off
end

--- Does this character have the spell at all? The book, never the class.
function FU.Knows(fam)
    return NS.FM and NS.FM.Ranks and #NS.FM.Ranks(fam.name) > 0 or false
end

--- The switches as digits for the macro row: the slot of every buff that is on. "" = none.
function FU.EncodeFams()
    local out = {}
    for _, f in ipairs(FU.FAMILIES) do if FU.FamilyOn(f) then out[#out + 1] = tostring(f.slot) end end
    return table.concat(out)
end

--- And back: every buff named is on, every one not named is off.
function FU.DecodeFams(digits)
    if type(digits) ~= "string" then return nil end
    local t = {}
    for _, f in ipairs(FU.FAMILIES) do t[f.key] = digits:find(tostring(f.slot), 1, true) ~= nil end
    return t
end

------------------------------------------------------------- who has it --

--- What we last read about each person, until their next UNIT_AURA: cache[unit][key] = expiration (absolute
--- GetTime, 0 = never runs out), false = not wearing it, nil = never asked or the client would not say.
FU.cache = {}
FU.durs = {}                                  -- durs[unit][key] = the worn buff's own length (plain), when it said
FU.reads = 0

local function idsOf(fam)
    if fam.__all then return fam.__all end
    local all, seen = {}, {}
    local function add(id) if type(id) == "number" and not seen[id] then seen[id] = true all[#all + 1] = id end end
    for _, id in ipairs(fam.ids) do add(id) end
    for _, id in ipairs(fam.group or {}) do add(id) end
    -- and the ids this character's own book gives, in case Forever numbers a rank differently
    for _, id in ipairs(NS.FM and NS.FM.BookIds and NS.FM.BookIds(fam.name) or {}) do add(id) end
    fam.__all = all
    return all
end

--- A HIDDEN BUFF ANSWERS NIL TOO, just like one that is not there (Blizzard's own docs: "RequiresNonSecretAura"). So before "nobody
--- there" counts, the game is asked if it hides one of these ids: once a moment for each id, not once a person.
FU.hid = {}
local function hidden(ids)
    local now = (GetTime and GetTime()) or 0
    if FU.hid.at ~= now then FU.hid = { at = now } end
    for _, id in ipairs(ids) do
        if FU.hid[id] == nil then FU.hid[id] = NS.AuraHidden(id) end
        if FU.hid[id] then return true end
    end
    return false
end

--- Is this person wearing the buff? expiration, false (not wearing it), or nil (unreadable - never "missing").
function FU.Wears(unit, fam)
    local c = FU.cache[unit]
    if c and c[fam.key] ~= nil then return c[fam.key] end
    local get = C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID
    if not get then return nil end
    FU.reads = FU.reads + 1
    local answer, length = false, nil
    for _, id in ipairs(idsOf(fam)) do
        local ok, a = pcall(get, unit, id)
        if not ok or (NS.Secret and NS.Secret(a)) then return nil end
        if type(a) == "table" then
            local exp = plain(a.expirationTime)
            if type(exp) ~= "number" then return nil end
            answer = exp                     -- one rank is worn at a time: the first found is the answer
            local d = plain(a.duration)
            if type(d) == "number" and d > 0 then length = d end
            break
        end
    end
    if not answer and hidden(idsOf(fam)) then return nil end      -- (could not tell: nothing kept, the next look asks again)
    FU.cache[unit] = c or {}
    FU.cache[unit][fam.key] = answer
    FU.durs[unit] = FU.durs[unit] or {}
    FU.durs[unit][fam.key] = length
    return answer
end

--- Seconds left on them: 0 = missing, a big number for one that never runs out, nil = unknown.
local function leftOn(unit, fam, now)
    local exp = FU.Wears(unit, fam)
    if exp == nil then return nil end
    if exp == false then return 0 end
    if exp == 0 then return math.huge end
    return exp - now
end
--- Seconds left and the buff's whole length: (0, len) missing, nil unknown. The length is the aura's own, else `fam.dur`.
function FU.Left(unit, fam, now)
    local left = leftOn(unit, fam, now or (GetTime and GetTime()) or 0)
    if left == nil then return nil end
    local d = FU.durs[unit] and FU.durs[unit][fam.key]
    return left, d or fam.dur
end

local function plainTrue(f, unit)
    if not f then return false end
    local ok, v = pcall(f, unit)
    return ok and plain(v) == true
end

local function isTank(unit)
    local role = ask(UnitGroupRolesAssigned, unit)
    if plain(role) == "TANK" then return true end
    local FN = NS.FN
    local n = FN and FN.NameOf and FN.NameOf(unit)
    return (n and FN.IsTank and FN.IsTank(n)) and true or false
end

local function usesMana(unit)
    local t = ask(UnitPowerType, unit)
    t = plain(t)
    if type(t) ~= "number" then return true end      -- the client would not say: count them in
    return t == 0
end

--- In range, as the client measures it with this very spell. Only a plain yes counts (the probe's trap).
local function inRange(unit, fam)
    if unit == "player" then return true end
    local f = (C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange
    local v = ask(f, fam.name, unit)
    v = plain(v)
    return v == true or v == 1
end

--- The highest rank this character has that may go on this level: "Rank 3", or nil for the plain name.
function FU.RankFor(fam, level)
    local ranks = NS.FM and NS.FM.Ranks and NS.FM.Ranks(fam.name) or {}
    local best, bestN
    for _, r in ipairs(ranks) do
        local n = type(r.rank) == "string" and tonumber(r.rank:match("(%d+)")) or nil
        local learned = n and fam.learn[n]
        local fits = not (type(level) == "number" and learned) or learned <= level + FU.LEVEL_GAP
        if n and fits and (not bestN or n > bestN) then best, bestN = r.rank, n end
    end
    if best then return best end
    -- no rank text at all (one-rank spell, or a client that drops it): the plain name, the client picks
    return nil
end

--- Everyone the buffs are for: the group, you always included (your own cell may be out of the grid).
local function people()
    local out, seen = {}, {}
    local FG = NS.FG
    for _, u in ipairs((FG and FG.Roster and FG.Roster()) or {}) do
        if not (FG.IsPetUnit and FG.IsPetUnit(u)) and not seen[u] then seen[u] = true out[#out + 1] = u end
    end
    if not seen.player then table.insert(out, 1, "player") end
    return out
end

--- SOMEONE OUTSIDE THE GROUP YOU TARGETED (6 Dec 2026, Arn: "if i target someone that is not in the party itll also light
--- up the bottons so i can buff people outiside the party"). "red" / "amber" when your target is a friendly player who is
--- not in your group, alive, connected, in reach of the spell, and missing the buff or low on it (the same 1% / 10% as the
--- group); nil otherwise. A deliberate target beats the group's pick. Out of a fight only.
function FU.Outsider(fam, now)
    if InCombatLockdown and InCombatLockdown() then return nil end
    if type(fam) == "string" then fam = FU.Family(fam) end
    if not (fam and UnitExists and UnitExists("target")) then return nil end
    if not plainTrue(UnitIsPlayer, "target") then return nil end
    if plainTrue(UnitIsUnit and function(u) return UnitIsUnit(u, "player") end, "target") then return nil end
    if plainTrue(UnitInParty, "target") or plainTrue(UnitInRaid and function(u) return UnitInRaid(u) ~= nil end, "target") then
        return nil
    end
    if UnitCanAssist then
        local ok, v = pcall(UnitCanAssist, "player", "target")
        if not ok or plain(v) ~= true then return nil end
    end
    if fam.who == "tank" or (fam.who == "mana" and not usesMana("target")) then return nil end
    if (UnitIsConnected and not plainTrue(UnitIsConnected, "target")) or plainTrue(UnitIsDeadOrGhost, "target") then return nil end
    local left, len = FU.Left("target", fam, now)
    if not left or left == math.huge then return nil end
    local share = (type(len) == "number" and len > 0) and (left / len) or (left <= 0 and 0 or 1)
    local bad = (left <= 0 or share <= FU.RED_LEFT) and "red" or (share <= FU.AMBER_LEFT and "amber") or nil
    if bad and not inRange("target", fam) then return nil end
    return bad
end

--- THE BEST PERSON TO BUFF NOW, for one buff: unit, rank, and how many still need it (in reach / out of reach).
--- Missing it beats running low; tanks, then healers, then group order; the soonest to run out among the rest.
--- Anyone AFK comes after all of that, but still comes. Your target outside the group, if it needs it, comes first.
function FU.Target(fam)
    if InCombatLockdown and InCombatLockdown() then return nil end
    if type(fam) == "string" then fam = FU.Family(fam) end
    if not fam then return nil end
    local now = (GetTime and GetTime()) or 0
    if FU.Outsider(fam, now) then
        local level = plain(ask(UnitLevel, "target"))
        return "target", FU.RankFor(fam, type(level) == "number" and level or nil), 1, 0
    end
    local best, bestKey, near, far = nil, nil, 0, 0
    for i, u in ipairs(people()) do
        if UnitExists and UnitExists(u) then
            local left = leftOn(u, fam, now)                     -- kept: no call for the buffed
            if left and left < FU.SOON then
                local fits = (fam.who ~= "tank" or isTank(u)) and (fam.who ~= "mana" or usesMana(u))
                if fits and (not UnitIsConnected or plainTrue(UnitIsConnected, u))
                   and not plainTrue(UnitIsDeadOrGhost, u) then
                    if inRange(u, fam) then
                        near = near + 1
                        local role = plain(ask(UnitGroupRolesAssigned, u))
                        local who = isTank(u) and 0 or (role == "HEALER" and 1 or 2)
                        -- AFK last, never skipped (Arn, 5 Nov: "group buffs will get them either way"); a hidden
                        -- AFK counts as here. Then missing first, then by role, the least time left, group order.
                        local afk = plainTrue(UnitIsAFK, u) and 1 or 0
                        local key = afk * 1e10 + (left <= 0 and 0 or 1) * 1e9 + who * 1e7 + math.max(0, left) * 10 + i
                        if fam.who == "first" then           -- the tank, then you, then the rest - missing or not
                            who = isTank(u) and 0 or (u == "player" and 1 or 2)
                            key = afk * 1e10 + who * 1e9 + (left <= 0 and 0 or 1) * 1e8 + math.max(0, left) * 10 + i
                        end
                        if not bestKey or key < bestKey then best, bestKey = u, key end
                    else
                        far = far + 1
                    end
                end
            end
        end
    end
    if not best then return nil, nil, near, far end
    local level = plain(ask(UnitLevel, best))
    return best, FU.RankFor(fam, type(level) == "number" and level or nil), near, far
end

--- THE COLOUR, out of a fight (6 Dec 2026, Arn: "red if [the] tank does not have it or me ... yellow when 10% time left,
--- red when less than 1% time left same with mark of the wild"): "red" = someone it is for has under 1% of the buff left
--- or is missing it, "amber" = under 10%, nil = all good (or nothing readable). Thorns (`who = "first"`) and the tank-only
--- buffs are judged on the tank(s) and you only; the rest on everyone in reach it is for. Unreadable = never missing.
--- In a fight: nil and nothing asked (the caller keeps the last colour).
function FU.Judge(fam)
    if InCombatLockdown and InCombatLockdown() then return nil end
    if type(fam) == "string" then fam = FU.Family(fam) end
    if not fam then return nil end
    local now = (GetTime and GetTime()) or 0
    local worst = FU.Outsider(fam, now)                 -- your target outside the group lights it too
    if worst == "red" then return "red" end
    for _, u in ipairs(people()) do
        -- the kept answer first: someone with plenty left costs nothing more (a buffed raid looked at every beat)
        local left, len = FU.Left(u, fam, now)
        if left and left < math.huge then
            local share = (type(len) == "number" and len > 0) and (left / len) or (left <= 0 and 0 or 1)
            local bad = (left <= 0 or share <= FU.RED_LEFT) and "red" or (share <= FU.AMBER_LEFT and "amber") or nil
            if bad and not (bad == "amber" and worst == "amber") and UnitExists and UnitExists(u) then
                local mine
                if fam.who == "first" then mine = (u == "player") or isTank(u)
                else mine = (fam.who ~= "tank" or isTank(u)) and (fam.who ~= "mana" or usesMana(u)) end
                if mine and (not UnitIsConnected or plainTrue(UnitIsConnected, u)) and not plainTrue(UnitIsDeadOrGhost, u)
                   and (fam.who == "first" or fam.who == "tank" or inRange(u, fam)) then
                    if bad == "red" then return "red" end
                    worst = "amber"
                end
            end
        end
    end
    return worst
end

--- Who it is for, each with their time left - the Shift menu's rows: { { unit, left, len, tank }, ... }, the tank(s) first,
--- then you, then whoever has least left. Out of a fight only (empty in one).
function FU.Who(fam, max)
    if InCombatLockdown and InCombatLockdown() then return {} end
    if type(fam) == "string" then fam = FU.Family(fam) end
    if not fam then return {} end
    local now = (GetTime and GetTime()) or 0
    local out = {}
    if FU.Outsider(fam, now) then                       -- your target outside the group: on top, it is who the click goes to
        local left, len = FU.Left("target", fam, now)
        out[1] = { unit = "target", left = left, len = len, tank = false, outside = true, key = -1 }
    end
    for i, u in ipairs(people()) do
        if UnitExists and UnitExists(u) then
            local tank = isTank(u)
            local fits = (fam.who ~= "tank" or tank) and (fam.who ~= "mana" or usesMana(u))
            local left, len = FU.Left(u, fam, now)
            if fits and left then
                out[#out + 1] = { unit = u, left = left, len = len, tank = tank,
                                  key = (tank and 0 or (u == "player" and 1 or 2)) * 1e9 + math.min(left, 1e8 - 1) * 10 + i }
            end
        end
    end
    table.sort(out, function(a, b) return a.key < b.key end)
    while max and #out > max do table.remove(out) end
    return out
end

--- The raid version's reagent: item id, how many you carry (nil = the client would not say). The rank you know decides
--- which reagent (Gift of the Wild: Wild Berries at rank 1, Wild Thornroot at rank 2).
function FU.Reagent(fam)
    if type(fam) == "string" then fam = FU.Family(fam) end
    if not (fam and fam.groupName and fam.reagents) then return nil end
    local ranks = NS.FM and NS.FM.Ranks and NS.FM.Ranks(fam.groupName) or {}
    local best = 1
    for _, r in ipairs(ranks) do
        local n = type(r.rank) == "string" and tonumber(r.rank:match("(%d+)")) or nil
        if n and n > best then best = n end
    end
    local id = fam.reagents[math.min(best, #fam.reagents)]
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    local n = id and ask(count, id)
    n = plain(n)
    return id, type(n) == "number" and n or nil
end
--- Does this character have the raid version (a book on Forever)?
function FU.KnowsGroup(fam)
    if type(fam) == "string" then fam = FU.Family(fam) end
    return fam and fam.groupName and NS.FM and NS.FM.Ranks and #NS.FM.Ranks(fam.groupName) > 0 or false
end
FU.IsTank = isTank
FU.People = people

--- Should this buff's button be in BiS> now? On, trained, out of combat, and somebody in reach needs it.
function FU.Show(key)
    local fam = FU.Family(key)
    if not (fam and FU.Enabled() and FU.FamilyOn(fam) and FU.Knows(fam)) then return false end
    return FU.Target(fam) ~= nil
end

------------------------------------------------------------------ button --

--- Point the button at the best person, with the right rank. At every layout and again in PreClick, so the aim
--- is fresh at the click (solved.md: attributes in PreClick out of combat). In a fight: left as it is.
function FU.Aim(b)
    if not (b and b.SetAttribute and b.buffKey) then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local fam = FU.Family(b.buffKey)
    local unit, rank, near, far = FU.Target(fam)
    local cast = NS.FM and NS.FM.Cast and NS.FM.Cast(fam.name, rank) or fam.name
    b:SetAttribute("*type1", "macro")
    b:SetAttribute("*macrotext1", unit and ("/cast [@" .. unit .. "] " .. cast) or "")
    b.buffUnit, b.buffRank, b.buffNear, b.buffFar = unit, rank, near or 0, far or 0
    if b.word then b.word:SetText((near or 0) > 1 and tostring(near) or "") end
    return true
end

local function nameOf(unit)
    local FN = NS.FN
    local n = FN and FN.NameOf and FN.NameOf(unit)
    return n or unit
end

local function tip(self)
    if not GameTooltip then return end
    local fam = FU.Family(self.buffKey)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local n = self.buffUnit and nameOf(self.buffUnit) or "nobody"
    GameTooltip:AddLine(fam.word .. " on " .. n .. (self.buffRank and (" (" .. self.buffRank .. ")") or ""))
    local extra = self.buffFar > 0 and (" - " .. self.buffFar .. " more out of reach") or ""
    GameTooltip:AddLine(("%d in reach still need it%s."):format(self.buffNear, extra), 1, 1, 1, true)
    GameTooltip:AddLine("Missing it first, then under 5 minutes left; tanks, then healers. /bish buffs to switch off.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

--- Dress a BiS> now button as this buff: the spell's icon, a count, the tooltip, the aim in PreClick.
function FU.Arm(b, key)
    local fam = FU.Family(key)
    if not (b and fam) then return end
    b.buffKey = key
    if b.art and b.art.SetTexture and C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(NS.SpellPic, fam.name)
        if ok and tex then pcall(b.art.SetTexture, b.art, tex) end
    end
    if not b.word and b.CreateFontString then
        b.word = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.word:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
        if b.word.SetFont then pcall(b.word.SetFont, b.word, STANDARD_TEXT_FONT, 9, "OUTLINE") end
    end
    if b.HookScript and not b.buffHooked then
        b.buffHooked = true
        b:HookScript("PreClick", function(self) FU.Aim(self) end)
        b:HookScript("OnEnter", tip)
        b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    FU.Aim(b)
end

------------------------------------------------------------------ watching --

--- Something changed - a buff, the group, a level, the fight ended. Looked at once a moment later. A button that
--- should come or go needs a layout (out of combat); one that stays is only re-aimed.
FU.WAIT = 0.5
function FU.Soon()
    if FU.armed or not FU.Enabled() or (InCombatLockdown and InCombatLockdown()) then return false end
    FU.armed = true
    local function go()
        FU.armed = nil
        if InCombatLockdown and InCombatLockdown() then return end
        local FN = NS.FN
        local relayout = false
        for _, fam in ipairs(FU.FAMILIES) do
            local b = FN and FN.buttons and FN.buttons[fam.key]
            local shown = (b and b:IsShown()) and true or false
            if FU.Show(fam.key) ~= shown then relayout = true elseif b and shown then FU.Aim(b) end
        end
        if relayout and FN and FN.Layout then FN.Layout() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(FU.WAIT, go) else go() end
    return true
end

--- Forget what we read: about one person (their UNIT_AURA), or everyone (the group changed, a fight ended).
function FU.Forget(unit)
    if unit then FU.cache[unit], FU.durs[unit] = nil, nil else FU.cache, FU.durs, FU.hid = {}, {}, {} end
end

--- Anyone else who wants to hear "a buff may have changed" (the deck's class row, ClassRow.lua sets it). Called on the same
--- events and beat as FU.Soon, whether BiS> now's buttons are on or not.
function FU.Changed()
    if FU.OnChange then pcall(FU.OnChange) end
end

--- Your target changed: every shown buff button re-aimed now (BiS> now's, and the class row's through FU.OnTarget).
--- Out of a fight only; a button that should appear or vanish still waits for FU.Soon's layout.
function FU.AimNow()
    if InCombatLockdown and InCombatLockdown() then return false end
    local FN = NS.FN
    for _, fam in ipairs(FU.FAMILIES) do
        local b = FN and FN.buttons and FN.buttons[fam.key]
        if b and b:IsShown() then FU.Aim(b) end
    end
    if FU.OnTarget then pcall(FU.OnTarget) end
    return true
end

-- RANGE AND TIME FIRE NO EVENT: someone walks into reach, a buff passes five minutes left. So while the helper is on
-- and you are out of a fight, it looks again every few seconds - from the kept answers, which costs next to nothing.
FU.EVERY = 3
do
    local w = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_AURA", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "UNIT_LEVEL",
                         "PLAYER_FLAGS_CHANGED", "UNIT_CONNECTION", "SPELLS_CHANGED", "PLAYER_TARGET_CHANGED" }) do
        pcall(w.RegisterEvent, w, e)
    end
    w:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_TARGET_CHANGED" then
            -- re-aimed AT ONCE, not half a second later: a quick click must not go to the group's pick
            FU.Forget("target")
            FU.AimNow()
        end
        if event == "UNIT_AURA" then FU.Forget(unit)
        elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_REGEN_ENABLED" then FU.Forget()
        elseif event == "SPELLS_CHANGED" then for _, f in ipairs(FU.FAMILIES) do f.__all = nil end end
        FU.Soon()
        FU.Changed()
    end)
    FU.watcher = w
    if C_Timer and C_Timer.NewTicker then
        FU.ticker = C_Timer.NewTicker(FU.EVERY, function() if FU.Enabled() then FU.Soon() end FU.Changed() end)
    end
end
