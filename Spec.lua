--[[ YOUR SPEC'S ICON IN THE TABLET (26 Dec 2026, Arn: "we default to the raid healing icon in the tablet instead of the > ... if a shaman had the addon a priest gets their holy spec icon or
  disc you know what make it for every spec and every role").

  WHICH SPEC, on Forever: GetTalentInfo answers an addon nothing there. The game's own talent window (Blizzard_PlayerSpells/Camelot) asks the class tree for its three groups
  (C_Traits.GetGroupDisplayInfoByTreeID: name, icon, orderIndex) and what was spent in each (C_Traits.GetGroupCurrencyInfo, the first currency's `spent`), for the config of the spec group you are in
  (C_SpecializationInfo.GetCombatConfigIDForSpecGroup). Read the same way here. Most points = your spec; a tie, no points or no answer = the healer's sign, which is the addon's own icon too (the
  game takes the one in the addon list from the .toc, it cannot change).

  Pictures: Media\Spec\<class>-<1..3>.tga (the groups left to right), made by BiSTheme/dev/icons.py. Read at login, at a spec switch and when talents
  change; nothing runs otherwise. ]]

local _, NS = ...
NS.SPEC = NS.SPEC or {}
local SP = NS.SPEC

SP.PATH = "Interface\\AddOns\\BiSHealing\\Media\\Spec\\"
SP.PLAIN = "Interface\\AddOns\\BiSHealing\\Media\\IconMini"       -- the healer's sign
SP.WAIT = 0.5                                     -- a talent change comes as a burst of events: one look after it
SP.TRIES, SP.AGAIN = 4, 3                         -- just after login the game may not know yet
SP.CLASS = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true }

local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok then return nil end
    return NS.Plain(v)
end

--- The three groups of your class tree, left to right: { { name, icon, spent }, ... }; nil when the game does not say.
function SP.Groups()
    local S, T = C_SpecializationInfo, C_Traits
    if not (S and T) then return nil end
    local group = ask(S.GetActiveSpecGroup)
    local config = group and ask(S.GetCombatConfigIDForSpecGroup, group)
    local info = config and ask(T.GetConfigInfo, config)
    local tree = type(info) == "table" and type(info.treeIDs) == "table" and NS.Plain(info.treeIDs[1])
    local shown = tree and ask(T.GetGroupDisplayInfoByTreeID, tree)
    if type(shown) ~= "table" or #shown == 0 then return nil end
    local ids, out, by = {}, {}, {}
    for _, d in ipairs(shown) do
        local row = { id = NS.Plain(d.groupID), at = NS.Plain(d.orderIndex) or 0, name = NS.Plain(d.displayName), icon = NS.Plain(d.icon), spent = 0 }
        if row.id then
            ids[#ids + 1], out[#out + 1], by[row.id] = row.id, row, row
        end
    end
    table.sort(out, function(a, b)
        if a.at ~= b.at then return a.at < b.at end
        return a.id < b.id
    end)
    local spent = ask(T.GetGroupCurrencyInfo, config, ids)
    if type(spent) ~= "table" then return nil end
    for _, g in ipairs(spent) do
        local row, c = by[NS.Plain(g.traitNodeGroupID) or 0], type(g.currencyInfos) == "table" and g.currencyInfos[1]
        local n = type(c) == "table" and NS.Plain(c.spent)
        if row and type(n) == "number" then row.spent = n end
    end
    return out
end

--- Your class and which of the three has the most points: "SHAMAN", 3. No second answer = not known, a tie or no points yet.
function SP.Mine()
    local ok, _, class = pcall(NS.UnitClass, "player")
    class = ok and NS.Plain(class) or nil
    local best, most, tie = nil, 0, false
    for i, g in ipairs(SP.Groups() or {}) do
        if g.spent > most then
            best, most, tie = i, g.spent, false
        elseif g.spent == most and most > 0 then
            tie = true
        end
    end
    if tie or not SP.CLASS[class or ""] or (best or 0) > 3 then best = nil end
    return class, best
end

--- The same, safe to ask from anywhere (`a and f()` would lose the second answer).
function NS.MySpec()
    if not SP.Mine then return nil end
    return SP.Mine()
end

--- The picture for the minimap button.
function SP.Icon()
    local class, at = SP.Mine()
    if not at then return SP.PLAIN, false end
    return SP.PATH .. class:lower() .. "-" .. at, true
end

--- Put it on the button, written only when it is another one. Answers true once the spec is known.
function SP.Wear()
    local file, known = SP.Icon()
    local b = NS.MM and NS.MM.button
    if b and b.icon and SP.on ~= file then
        SP.on = file
        b.icon:SetTexture(file)
    end
    return known
end

function SP.Look(tries)
    if SP.waiting then return end
    if not (C_Timer and C_Timer.After) then return SP.Wear() end
    SP.waiting = true
    C_Timer.After(tries and SP.AGAIN or SP.WAIT, function()
        SP.waiting = nil
        if not SP.Wear() and (tries or 0) > 0 then SP.Look(tries - 1) end
    end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event) SP.Look(event == "PLAYER_LOGIN" and SP.TRIES or nil) end)
SP.frame = ev
