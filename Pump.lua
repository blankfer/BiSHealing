--[[ BiSHealing :: Pump.lua (NS.PU) - WHO DOES THE MOST DAMAGE STANDS HIGHER (the sort "pump", "Smart: best damage first").

  Arn, 27 Dec 2026: "I wanna heal the people that are doing the most damage ... as long as the tanks always stay on top" -
  and why: "I only need to determine do I chain heal the tank or do I chain heal the melee, and I want really the melee
  that's doing the most damage". Overall, not the last fight ("consistently"); trash and bosses apart; "this mage does a
  lot of damage, but we're gonna put them a little bit lower than the melee".

  THE ORDER is the pyramid's (RD.DeckOrder "smart"): tanks, melee, ranged, healers. Only inside melee and inside ranged the
  biggest hitter comes first instead of the most health. Never in a fight.

  THE NUMBERS: Blizzard's own damage meter (C_DamageMeter), hidden in a fight and plain after it, so it is read once after
  each fight (PU.Read). A fight counts as a SHARE of its best (PU.Add): one giant pull does not rule the night. Older
  fights fade (PU.FADE). Two books, trash and boss; who is not in one yet is judged by the other.
  WHICH BOOK (PU.Which): boss once a boss is targeted, a ready check runs, or after a wipe; trash after any other fight.
  NOBODY JUMPS ABOUT: somebody passes the one above only when clearly better (PU.CLEAR), judged from the order before.
  WHAT THEY REALLY DO: with no role set the deck takes every shaman, druid, priest and paladin for a healer. The meter knows
  better (PU.Lean): more damage than healing, fight after fight = a damage dealer, and one who swings a weapon (PU.SWING of
  their damage is Auto Attack) stands with the melee. A healer role set in the raid always wins.

  Saved per character (db.radar.pump): GUID -> score, never shown to anybody else. COST: one read after a fight in a group;
  nothing ticks. ]]
local _, NS = ...
NS = NS or {}
local PU = {}
NS.PU = PU
local RD = NS.RD

PU.WAIT = 1.5               -- seconds after a fight: the meter closes its book first
PU.AGAIN = 3                -- you died and the others fight on: look again this much later
PU.SHORT = 5                -- a shorter fight says nothing
PU.FADE = 0.9               -- what an older fight still weighs, one fight on
PU.CLEAR = 1.15             -- so many times better: they go past
PU.SWING, PU.AUTO = 0.15, 6603
PU.HYBRID = { SHAMAN = true, DRUID = true, PRIEST = true, PALADIN = true }
PU.FORGET = 30 * 86400      -- not seen for a month: out of the book

local function plain(v) if v == nil or (NS.Secret and NS.Secret(v)) then return nil end return v end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return plain(v) end
end
local function book()
    local d = NS.DB()
    d.radar = type(d.radar) == "table" and d.radar or {}
    local b = d.radar.pump
    if type(b) ~= "table" then b = {} d.radar.pump = b end
    for _, k in ipairs({ "trash", "boss", "does" }) do if type(b[k]) ~= "table" then b[k] = {} end end
    return b
end
PU.Book = book
local function fighting()
    return PU.inFight or (InCombatLockdown and InCombatLockdown()) and true or false
end

--- One fight into a book: `rows` = { { guid, amount }, ... }, `now` the wall clock.
function PU.Add(which, rows, now)
    local best = 0
    for _, r in ipairs(rows) do best = math.max(best, r.amount) end
    if best <= 0 then return false end
    local b = book()[which]
    for _, r in ipairs(rows) do
        local e = b[r.guid] or { sum = 0, n = 0 }
        e.sum, e.n, e.at = e.sum * PU.FADE + r.amount / best, e.n * PU.FADE + 1, now
        b[r.guid] = e
    end
    for g, e in pairs(b) do if now - (e.at or 0) > PU.FORGET then b[g] = nil book().does[g] = nil end end
    return true
end
local function scoreIn(b, guid)
    local e = b[guid]
    return e and e.n > 0 and e.sum / e.n or nil
end
--- Somebody's score, 0 to 1; nil = never seen fighting.
function PU.Score(guid, which)
    local b = book()
    if not guid then return nil end
    return scoreIn(b[which], guid) or scoreIn(b[which == "boss" and "trash" or "boss"], guid)
end
function PU.Guid(unit) local g = ask(UnitGUID, unit) return type(g) == "string" and g or nil end
--- What the meter saw a shaman, druid, priest or paladin do: "melee", "ranged", "heal"; nil = not seen, or their role is set.
function PU.Does(unit)
    local g = PU.Guid(unit)
    local e = g and book().does[g]
    if not e or ask(UnitGroupRolesAssigned, unit) == "HEALER" then return nil end
    return e.lean <= 0 and "heal" or (e.swing or 0) > 0 and "melee" or "ranged"
end
function PU.Which() return PU.boss and "boss" or "trash" end

--[[ One band (melee, or ranged) put in order. `list` = places, `units`; the order before it (PU.laid) is where everyone
  starts, whoever is new starts at the end in the order given; then neighbours swap only when the lower one is clearly
  better. A swap always moves the better one up, so it ends. ]]
function PU.Sort(list, units, which)
    which = which or PU.Which()
    local was, guid, score, at = PU.laid and PU.laid[which] or {}, {}, {}, {}
    for k, i in ipairs(list) do
        guid[i] = PU.Guid(units[i])
        score[i] = PU.Score(guid[i], which) or -1
        at[i] = k
    end
    local known = next(was) ~= nil
    table.sort(list, function(a, b)
        local x, y = was[guid[a] or 0], was[guid[b] or 0]
        if x and y then if x ~= y then return x < y end
        elseif x or y then return x ~= nil end
        if score[a] ~= score[b] then return score[a] > score[b] end
        return at[a] < at[b]
    end)
    local moved = known
    while moved do
        moved = false
        for k = 2, #list do
            local up, low = score[list[k - 1]], score[list[k]]
            if low > up and (up < 0 or low > up * PU.CLEAR) then
                list[k - 1], list[k] = list[k], list[k - 1]
                moved = true
            end
        end
    end
    return list
end
--- The order that was really laid out: where the next one starts.
function PU.Keep(order, units)
    local t = {}
    for k, i in ipairs(order) do
        local g = units[i] and PU.Guid(units[i])
        if g and PU.Score(g, PU.Which()) then t[g] = k end          -- (nobody's place counts before their first fight)
    end
    PU.laid = PU.laid or {}
    PU.laid[PU.Which()] = t
end

local function kind(name, n) return Enum and Enum.DamageMeterType and Enum.DamageMeterType[name] or n end
--- The fights the meter kept, id -> its line.
local function sessions()
    local D = C_DamageMeter
    local list = D and ask(D.GetAvailableCombatSessions)
    local out, top = {}, 0
    for _, e in ipairs(type(list) == "table" and list or {}) do
        local id = type(e) == "table" and plain(e.sessionID)
        if type(id) == "number" then out[#out + 1] = { id = id, name = plain(e.name), secs = plain(e.durationSeconds) } top = math.max(top, id) end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out, top
end
--- A fight's players and their damage (or healing); nil when anything of it is still hidden.
local function rowsOf(id, what)
    local s = ask(C_DamageMeter.GetCombatSessionFromID, id, what)
    if type(s) ~= "table" then return nil end
    local rows, src = {}, plain(s.combatSources)
    for _, e in ipairs(type(src) == "table" and src or {}) do
        local g, amount = plain(e.sourceGUID), plain(e.totalAmount)
        if type(amount) ~= "number" then return nil end
        if type(g) == "string" and g:find("^Player%-") and amount > 0 then
            rows[#rows + 1] = { guid = g, amount = amount, class = plain(e.classFilename) }
        end
    end
    return rows, plain(s.durationSeconds)
end
--- One fight of a shaman, druid, priest or paladin: damage or healing, older fights fading; and is it a weapon they swing?
function PU.Lean(id, r, healed)
    local does = book().does
    local e = does[r.guid] or { lean = 0 }
    e.lean = e.lean * PU.FADE + (r.amount - healed) / (r.amount + healed)
    does[r.guid] = e
    if r.amount <= healed then return end
    local s = ask(C_DamageMeter.GetCombatSessionSourceFromID, id, kind("DamageDone", 0), r.guid)
    local list = type(s) == "table" and plain(s.combatSpells)
    if type(list) ~= "table" then return end
    local own = 0
    for _, sp in ipairs(list) do
        local amount = plain(sp.totalAmount)
        if plain(sp.spellID) == PU.AUTO and type(amount) == "number" then own = own + amount end
    end
    e.swing = (e.swing or 0) * PU.FADE + own / r.amount - PU.SWING      -- (over many fights: one odd pull moves nobody)
end
--- After a fight: every fight the meter has closed since the last look. Answers how many it wrote down.
function PU.Read()
    if fighting() then return 0 end
    local list, top = sessions()
    if top < (PU.seen or 0) then PU.seen = 0 end           -- somebody emptied the meter: it counts from the start again
    local new, wrote = {}, 0
    for _, e in ipairs(list) do if e.id > (PU.seen or 0) then new[#new + 1] = e end end
    -- which of them was the boss: by its name, else the longest
    local boss
    if PU.met then
        for _, e in ipairs(new) do if e.name ~= nil and e.name == PU.met then boss = e.id end end
        if not boss then
            local long = -1
            for _, e in ipairs(new) do if (e.secs or 0) > long then boss, long = e.id, e.secs or 0 end end
        end
    end
    local inGroup = ask(IsInGroup) == true
    for _, e in ipairs(new) do
        local rows, secs = rowsOf(e.id, kind("DamageDone", 0))
        if not rows then break end                         -- still hidden: this one and the rest wait for the next look
        PU.seen = e.id
        if inGroup and #rows > 1 and (e.secs or secs or 0) >= PU.SHORT then
            if PU.Add(e.id == boss and "boss" or "trash", rows, ask(time) or 0) then wrote = wrote + 1 end
            local healed = {}
            for _, h in ipairs(rowsOf(e.id, kind("HealingDone", 2)) or {}) do healed[h.guid] = h.amount end
            for _, r in ipairs(rows) do if PU.HYBRID[r.class] then PU.Lean(e.id, r, healed[r.guid] or 0) end end
        end
        if e.id == boss then PU.met = nil end
    end
    return wrote
end

--- Is the deck sorted by this, and would it stand differently now? Then it is laid out again (out of a fight only).
function PU.Relay()
    if fighting() or not (RD.Active() and RD.Deck() and RD.deckSorted == "pump" and RD.units and RD.deckN and RD.conOrder) then return false end
    local order = RD.DeckOrder(RD.units, RD.deckN, "pump", RD.raid)
    for k, i in ipairs(order) do
        if i ~= RD.conOrder[k] then RD.Arm() return true end
    end
    return false
end
--- The boss is coming, or it is not.
function PU.SetBoss(on)
    on = on and true or false
    if on == (PU.boss or false) then return false end
    PU.boss = on
    return PU.Relay()
end
--- Your target is a living boss you can fight.
function PU.BossTarget()
    if ask(UnitExists, "target") ~= true or ask(UnitIsDead, "target") == true or ask(UnitCanAttack, "player", "target") ~= true then return false end
    return ask(UnitIsBossMob, "target") == true or ask(UnitClassification, "target") == "worldboss"
end

--- Somebody of your group still fights (you may be dead): the meter's book is not closed yet.
function PU.GroupFights()
    if PU.pulled then return true end
    local raid = ask(IsInRaid) == true
    for i = 1, raid and 40 or 4 do
        if ask(UnitAffectingCombat, (raid and "raid" or "party") .. i) == true then return true end
    end
    return false
end
--- A fight is over for you: once it is over for everybody, read it and lay the deck out by it.
function PU.After(wait)
    PU.token = (PU.token or 0) + 1
    local mine = PU.token
    local function look()
        if mine ~= PU.token or fighting() then return end
        if PU.GroupFights() then return PU.After(PU.AGAIN) end
        PU.boss = PU.lost and true or false                -- a wipe: the boss again; anything else: trash is next
        PU.lost = nil
        PU.Read()
        PU.Relay()
    end
    if C_Timer and C_Timer.After then C_Timer.After(wait, look) end
end

PU.events = CreateFrame("Frame")
PU.events:SetScript("OnEvent", function(_, event, id, name, _, _, success)
    if event == "PLAYER_TARGET_CHANGED" then
        if PU.boss or fighting() or RD.deckSorted ~= "pump" then return end
        if PU.BossTarget() then PU.SetBoss(true) end
    elseif event == "READY_CHECK" then
        if not fighting() then PU.SetBoss(true) end
    elseif event == "PLAYER_REGEN_DISABLED" then
        PU.inFight, PU.token = true, (PU.token or 0) + 1
    elseif event == "ENCOUNTER_START" then
        PU.met, PU.lost, PU.pulled = plain(name) or true, nil, true
    elseif event == "ENCOUNTER_END" then
        PU.lost, PU.pulled = plain(success) ~= 1, nil
    elseif event == "PLAYER_REGEN_ENABLED" then
        PU.inFight = nil
        PU.After(PU.WAIT)
    elseif event == "PLAYER_ENTERING_WORLD" then
        PU.pulled = nil
    elseif event == "PLAYER_LOGIN" then
        PU.seen = select(2, sessions())                    -- the fights from before are read already
    end
end)
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "READY_CHECK", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                     "ENCOUNTER_START", "ENCOUNTER_END" }) do pcall(PU.events.RegisterEvent, PU.events, e) end

--- /bish pump [reset]: both books in words, the best first, for the people here now.
function PU.Say(word)
    if word == "reset" then
        NS.DB().radar.pump, PU.laid = nil, nil
        PU.Relay()
        NS.Print("the damage books are empty")
        return
    end
    local list = {}
    for u, n in pairs(NS.BE.Roster()) do
        local g = PU.Guid(u)
        list[#list + 1] = { name = n or u, trash = scoreIn(book().trash, g or ""), boss = scoreIn(book().boss, g or "") }
    end
    for _, which in ipairs({ "trash", "boss" }) do
        local names = {}
        table.sort(list, function(a, b) return (a[which] or -1) > (b[which] or -1) end)
        for _, e in ipairs(list) do if e[which] then names[#names + 1] = ("%s %d"):format(e.name, math.floor(e[which] * 100 + 0.5)) end end
        NS.Print("%s, 100 = always the best: %s", which, #names > 0 and table.concat(names, ", ") or "no fight read yet")
    end
    NS.Print("the deck goes by %s now%s", PU.Which(), RD.DeckSort() == "pump" and "" or " (Sort is not on \"" .. RD.SORT_WORD.pump .. "\")")
end
