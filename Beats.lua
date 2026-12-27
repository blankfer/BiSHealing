--[[ BiSHealing :: Beats.lua (NS.BE) - WHAT WE CAN WORK OUT FROM WHAT THE GAME STILL SAYS.

  Arn, 27 Dec 2026: "we didn't see that [debuff], but we determined that a warlock was taking damage every second and that
  hellfire fit that description ... We're gonna follow cadences to determine certain things" - and: "We can make decisions
  based off of the information that Blizzard hasn't locked down. And that's where our delta is gonna be."

  THE FACT: UNIT_COMBAT names, plainly and in a fight, WHO was hit or healed, the KIND (WOUND / HEAL) and the SCHOOL. The
  amount is hidden and is never touched here. From that alone, learned while you fight:
  - HITS: how often each person of your group is hit (BE.Hits). The deck puts the tank who takes clearly the most hits on
    top at the next layout (RD.MainFirst) - the raid's own Main Tank mark still wins.
  - BOUNCES: how often your Chain Heals land on each person (BE.Bounce, from RD.BounceJudge).
  - BEATS: the same school hitting the same person at a steady pace (BE.Step): NEED hits in a row, one pace, a missed one
    forgiven. Hellfire is fire, every second. Kept per zone in the save as school + pace + how long + how many people had
    it (BE.Keep) - never who - so a rhythm can be given its name later. `/bish beats` reads it.

  LIMITS: two effects of one school on one person at once blur each other; a group slot that changes hands in a fight is
  asked again and left out when the game hides the name. Hits and bounces go when you leave the group.
  COST: heard only in a fight, in a group, with the switch `learn` on; one table look-up for anybody not in your group.
  Nothing ticks. ]]
local _, NS = ...
NS = NS or {}
local BE = {}
NS.BE = BE

BE.NEED = 4                 -- hits in a row at one pace = a beat
BE.SAME = 0.25              -- closer than this = one hit in two parts
BE.SLOWEST = 10             -- seconds: slower is no rhythm
BE.OFF = 0.12               -- how far off the pace a hit may come (a share of it) ...
BE.JITTER = 0.10            -- ... and seconds on top
BE.PER_ZONE, BE.ZONES = 40, 30
BE.TANK_MIN, BE.TANK_MORE = 20, 1.25   -- so many hits, and so many times the next tank's: they are the one being hit
BE.SCHOOL = { [1] = "physical", [2] = "holy", [4] = "fire", [8] = "nature", [16] = "frost", [32] = "shadow", [64] = "arcane" }

BE.names = {}               -- group token -> whole name
BE.hits, BE.bounces = {}, {}   -- whole name -> how often, this group
BE.lanes = {}               -- group token -> school -> { last, pace, n, from }
BE.found = {}               -- this fight's beats

local function plain(v) if v == nil or (NS.Secret and NS.Secret(v)) then return nil end return v end
local function yes(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, ...)
    return ok and plain(v) == true
end

--- Who stands on which token: a raid by raidN alone (you and your party come under two names there), else you and party1-4.
function BE.Roster()
    local out, RD = {}, NS.RD
    if not (RD and RD.PlainName) then return out end
    local raid = yes(IsInRaid)
    for i = 1, raid and 40 or 5 do
        local u = raid and ("raid" .. i) or (i == 5 and "player" or "party" .. i)
        if yes(UnitExists, u) then out[u] = RD.PlainName(u) end
    end
    BE.names = out
    return out
end

--- One hit of a school on somebody. Answers the pace once it is steady.
function BE.Step(unit, school, now)
    local mine = BE.lanes[unit]
    if not mine then mine = {} BE.lanes[unit] = mine end
    local l = mine[school]
    if not l then mine[school] = { last = now, n = 1, from = now } return nil end
    local dt = now - l.last
    if dt < BE.SAME then return nil end
    local pace = l.pace
    local steps = pace and math.floor(dt / pace + 0.5) or 1
    if pace and steps >= 1 and steps <= 2 and math.abs(dt / steps - pace) <= pace * BE.OFF + BE.JITTER then
        l.n, l.last = l.n + steps, now
        l.pace = (now - l.from) / (l.n - 1)
        return l.n >= BE.NEED and l.pace or nil
    end
    BE.Close(unit, school)
    if dt > BE.SLOWEST then mine[school] = { last = now, n = 1, from = now }
    else mine[school] = { last = now, n = 2, from = l.last, pace = dt } end      -- the last hit may have begun a new one
    return nil
end
--- A lane is over: a steady one is written down for this fight.
function BE.Close(unit, school)
    local l = BE.lanes[unit] and BE.lanes[unit][school]
    if l and l.pace and l.n >= BE.NEED then
        BE.found[#BE.found + 1] = { unit = unit, school = school, pace = l.pace, len = l.last - l.from }
    end
end

--- The fight's beats into the save, by zone: school + pace (to a tenth) -> the longest seen, the most people, how many fights.
function BE.Keep(zone)
    for unit, schools in pairs(BE.lanes) do for school in pairs(schools) do BE.Close(unit, school) end end
    local d = NS.DB and NS.DB()
    local seen, n = {}, 0
    for _, f in ipairs(BE.found) do
        local key = string.format("%d:%.1f", f.school, f.pace)
        local s = seen[key] or { who = {}, people = 0, len = 0 }
        seen[key] = s
        if not s.who[f.unit] then s.who[f.unit] = true s.people = s.people + 1 end
        s.len = math.max(s.len, f.len)
    end
    BE.lanes, BE.found = {}, {}
    if type(d) ~= "table" or not next(seen) then return 0 end
    d.beats = type(d.beats) == "table" and d.beats or {}
    zone = type(zone) == "string" and zone ~= "" and zone or "?"
    if not d.beats[zone] then
        local zones = 0
        for _ in pairs(d.beats) do zones = zones + 1 end
        if zones >= BE.ZONES then return 0 end
        d.beats[zone] = {}
    end
    local book, size = d.beats[zone], 0
    for _ in pairs(book) do size = size + 1 end
    for key, s in pairs(seen) do
        local b = book[key]
        if not b and size < BE.PER_ZONE then b = { len = 0, people = 0, fights = 0 } book[key] = b size = size + 1 end
        if b then
            b.len = math.max(b.len, math.floor(s.len * 10 + 0.5) / 10)
            b.people, b.fights = math.max(b.people, s.people), b.fights + 1
            n = n + 1
        end
    end
    return n
end

function BE.Hits(name) return name and BE.hits[name] or 0 end
--- Your Chain Heal landed on this unit.
function BE.Bounce(unit)
    local name = BE.names[unit]
    if name then BE.bounces[name] = (BE.bounces[name] or 0) + 1 end
end
--- Of these tanks (places into `units`), the one who is clearly being hit the most, or nil.
function BE.TankHit(tanks, units)
    local best, bestN, nextN = nil, 0, 0
    for _, i in ipairs(tanks) do
        local n = BE.Hits(NS.RD.PlainName(units[i]))
        if n > bestN then best, bestN, nextN = i, n, bestN elseif n > nextN then nextN = n end
    end
    if bestN >= BE.TANK_MIN and bestN >= nextN * BE.TANK_MORE then return best end
    return nil
end
function BE.Forget() BE.hits, BE.bounces = {}, {} end

local ev = CreateFrame("Frame")
BE.events = ev
function BE.Listen(on)
    if on then pcall(ev.RegisterEvent, ev, "UNIT_COMBAT") else ev:UnregisterEvent("UNIT_COMBAT") end
    BE.listening = on and true or false
end
for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "GROUP_LEFT" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, unit, action, _, _, school)
    if event == "UNIT_COMBAT" then
        if NS.Secret and NS.Secret(unit) then return end
        local name = BE.names[unit]
        if not name or plain(action) ~= "WOUND" then return end
        BE.hits[name] = (BE.hits[name] or 0) + 1
        school = plain(school)
        if type(school) == "number" then BE.Step(unit, school, GetTime()) end
    elseif event == "PLAYER_REGEN_DISABLED" then
        local RD = NS.RD
        if RD and RD.Sw and RD.Sw("learn") and yes(IsInGroup) then
            BE.lanes, BE.found = {}, {}
            BE.Listen(true)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if BE.listening then
            BE.Listen(false)
            local ok, zone = pcall(GetRealZoneText)
            BE.Keep(ok and plain(zone) or nil)
        end
        BE.Roster()
    elseif event == "GROUP_LEFT" then
        if not yes(IsInGroup) then BE.Forget() end
    else BE.Roster() end
end)

--- /bish beats: the hits, the bounces and this zone's rhythms.
function BE.Say()
    local P = NS.Print or print
    local function top(t, word)
        local list = {}
        for name, n in pairs(t) do list[#list + 1] = { name, n } end
        table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
        local out = {}
        for i = 1, math.min(5, #list) do out[i] = list[i][1] .. " " .. list[i][2] end
        P("%s: %s", word, #out > 0 and table.concat(out, ", ") or "nothing yet")
    end
    top(BE.hits, "hit the most")
    top(BE.bounces, "your Chain Heals land on")
    local ok, zone = pcall(GetRealZoneText)
    zone = ok and plain(zone) or "?"
    local d = NS.DB and NS.DB()
    local book = type(d) == "table" and type(d.beats) == "table" and d.beats[zone] or {}
    local keys = {}
    for k in pairs(book) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) if book[a].fights ~= book[b].fights then return book[a].fights > book[b].fights end return a < b end)
    P("rhythms in %s: %d", zone, #keys)
    for i = 1, math.min(8, #keys) do
        local b, school, pace = book[keys[i]], keys[i]:match("^(%d+):(.+)$")
        P("  %s every %s s, up to %s s long, on %d at once, in %d fights", BE.SCHOOL[tonumber(school)] or ("school " .. school), pace,
            tostring(b.len), b.people, b.fights)
    end
    return #keys
end
