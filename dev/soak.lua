-- A RAID NIGHT IN A MINUTE: the suite's pretend client, the real files, and every event they listen to in random order, in and out of fights.
-- It looks for two things: an error, and a call the game refuses in a fight (written down even where a pcall swallows it).
-- From BiSHealing: lua dev/soak.lua <class> <people> <seed> <steps>      (1000 steps = about 15 s; a last line per kind of trouble)
local CLASS, N, SEED, STEPS = arg[1] or "SHAMAN", tonumber(arg[2] or 20), tonumber(arg[3] or 1), tonumber(arg[4] or 3000)
local PLACE = arg[5] or (N > 5 and "raid" or "party")      -- "pvp" = a battleground, with everybody's enemies on
local src = assert(io.open("dev/tests.lua", "rb")):read("*a"):gsub("\r\n", "\n")
-- what the lockdown refuses is written down even where a pcall swallows it: the game shows it to the player all the same
src = src:gsub('error%("(ADDON_ACTION_BLOCKED: [^"]*)"', function(w) return 'BLOCKLOG("' .. w .. '") error("' .. w .. '"' end)
src = src:gsub('error%("ADDON_ACTION_BLOCKED: " %.%. m', 'BLOCKLOG(m) error("ADDON_ACTION_BLOCKED: " .. m')
_G.BLOCKED, _G.BLOCKN = {}, 0
function _G.BLOCKLOG(w) local at = debug.traceback("", 3):gsub("\n%s*%[C%][^\n]*", "") BLOCKN = BLOCKN + 1 local k = w .. " <- " .. (at:match("(%u%a+%.lua:%d+)") or "?") .. " " .. (at:match("%u%a+%.lua:%d+.-(%u%a+%.lua:%d+)") or "") BLOCKED[k] = (BLOCKED[k] or 0) + 1 end
local cut1 = assert(src:find("local LOADED = {}", 1, true))
local cut2 = assert(src:find("ok(#LOADED >= 8", 1, true))
local lk = assert(io.open("dev/look.lua", "rb")):read("*a"):gsub("\r\n", "\n")
local before = lk:match("local before = %[==%[(.-)%]==%]")
before = before .. [==[
QUEUE = {}
_G.C_Timer = { After = function(s, f) QUEUE[#QUEUE + 1] = { GetTime() + (tonumber(s) or 0), f } end }
function _G.C_Timer.NewTimer(s, f) local t = { GetTime() + s, f } QUEUE[#QUEUE + 1] = t return { Cancel = function() t[2] = nil end, IsCancelled = function() return t[2] == nil end } end
function _G.C_Timer.NewTicker(s, f) local on = true local h = { Cancel = function() on = false end, IsCancelled = function() return not on end } local function again() if on then f(h) _G.C_Timer.After(s, again) end end _G.C_Timer.After(s, again) return h end
]==]
local sc = assert(io.open("dev/lookscenes.lua", "rb")):read("*a"):gsub("\r\n", "\n")
local endAt = assert(sc:find("local want = {}", 1, true))
local body = [==[
local CLASS, N, SEED, STEPS, PLACE = %q, %d, %d, %d, %q
math.randomseed(SEED) for _ = 1, 5 do math.random() end
local R = math.random
local bad, order = {}, {}
local function trap(what, f, ...)
    local a = { ... }
    local n = select("#", ...)
    local ok, err = xpcall(function() return f(unpack(a, 1, n)) end, function(e) return tostring(e) .. "\n" .. debug.traceback("", 2) end)
    if not ok then
        local head = err:match("^[^\n]*")
        if not bad[head] then bad[head] = { n = 0, what = what, err = err } order[#order + 1] = head end
        bad[head].n = bad[head].n + 1
    end
end
shaman()
if N > 5 then raid(N) else party() end
STATE.classes.player = CLASS
if N > 5 then STATE.classes.raid1 = CLASS end
local BOOKS = NSX.Studio.BOOKS and NSX.Studio.BOOKS[CLASS]
if CLASS ~= "SHAMAN" and BOOKS then
    for i = 1, 500 do BOOK[i] = nil end
    local i = 0
    for k, v in pairs(BOOKS) do i = i + 1 BOOK[i] = { name = type(v) == "string" and v or type(k) == "string" and k or type(v) == "table" and (v.name or v[1]) or "Attack", rank = "Rank 1" } end
    STATE.learnTotems(CLASS == "SHAMAN")
end
if CLASS == "SHAMAN" then for i, n in ipairs({ "Cure Poison", "Cure Disease", "Earth Shock" }) do BOOK[480 + i] = { name = n, rank = "Rank 1" } end NSX.FM.BookChanged() end
STATE.instance = %q
for _, k in ipairs({ "eats", "rollboxes", "rollbars", "hotrow", "dotrow", "rollin", "gtag", "barwords", "tanktgt", "smart", "sparks", "sparkrow", "sparkdry", "sparklit" }) do if RD.SwOn or true then pcall(RD.SetSw, k, true) end end
RD.Active = function() return true end
AuraContainerSortMethod = { ExpirationOnly = 5 }
AnchorUtil = { FlowDirection = { Right = 1, Up = 2 } }
do
    local HAVE = { [20520] = 6, [20747] = 3, [250341] = 7, [13511] = 1 }
    local n0 = C_Item.GetItemCount
    C_Item.GetItemCount = function(id, _, uses) if R(30) == 1 and HAVE[id] and HAVE[id] > 0 then HAVE[id] = HAVE[id] + R(-1, 1) end return HAVE[id] and HAVE[id] * (uses and id == 20747 and 5 or 1) or n0 and n0(id) or 0 end
    GetInstanceInfo = function() return "Molten Core" end
    BiSToolsAPI = { Consumes = function() local o = { spec = "x" } for i, id in ipairs({ 20520, 20747, 250341, 13511 }) do o[i] = { group = "x", kind = id == 20747 and "weapon" or "buff", ids = { id }, need = 5 } end return o end }
    local sp0 = C_Item.GetItemSpell
    C_Item.GetItemSpell = function(id) if id == 20747 then return "Oil", 25123 end return sp0(id) end
    UnitCastingInfo = function(u) if R(2) == 1 then return "Oil", "Oil", 1, GetTime() * 1000, (GetTime() + 3) * 1000 end end
end
-- every switch the deck has, half of them of one's own choosing (what is off by default was never played, 29 Dec 2026)
for _, w in ipairs(RD.SW) do if w.key == "rez" or R(2) == 1 then pcall(RD.SetSw, w.key, true) end end
if PLACE == "pvp" then for _, k in ipairs({ "foerow", "foetop", "foejump" }) do RD.SetSw(k, true) end end
UnitIsPlayer = UnitIsPlayer or function(u) return type(u) == "string" and not u:find("pet") and not u:find("nameplate") end
-- enemies: whom your people have targeted, and they cast
STATE.casting = STATE.casting or {}
STATE.hostile.target = true
for i = 1, N do for _, t in ipairs({ "raid" .. i .. "target", "party" .. i .. "target" }) do STATE.units[t], STATE.hostile[t] = true, R(4) > 1 end end
if CLASS == "SHAMAN" then
    local i = 1 while i < 500 and BOOK[i] do i = i + 1 end
    BOOK[i] = { name = "Earth Shock", rank = "Rank 1" }
end
do
    local c0, h0 = UnitCastingDuration, UnitChannelDuration
    -- (as the client's object: its seconds are asked of it, and hidden; one in nine will not answer)
    local function secs() if R(9) == 1 then error("refused") end return R(2) == 1 and SECRET.number(R(3)) or R(30) / 10 end
    UnitCastingDuration = function(u) return STATE.casting[u] == "cast" and { duration = 3, GetRemainingDuration = secs } or c0 and c0(u) or nil end
    UnitChannelDuration = function(u) return STATE.casting[u] == "channel" and { duration = 3 } or h0 and h0(u) or nil end
end
-- WHO GETS HIT NEXT (Tempo.lua): one of the targets is a boss, it turns from one to the next, and everybody is hit by all kinds of things
local HELD, HITS = 1, { blow = 0, landed = 0, face = 0, line = 0, cast = 0 }
do
    local b0 = UnitIsBossMob
    UnitIsBossMob = function(u) if u == "raid3target" or u == "party1target" then return true end return b0 and b0(u) or false end
    UnitThreatSituation = function(u) return u == (N > 5 and "raid" or "party") .. HELD and 3 or 0 end
    local TE = NSX.TE
    local i0 = C_Spell.GetSpellInfo
    C_Spell.GetSpellInfo = function(id) local t = i0(id) if type(t) == "table" then t.castTime = R(3) == 1 and SECRET.number(2500) or 1500 + 500 * R(0, 3) end return t end
    local heard, face, begin, dress = TE.Heard, TE.Face, TE.Begin, TE.Dress
    local SX = NSX.SX
    local row, pop = SX.Row, SX.Pop
    SX.Row = function(...) local r = row(...) if r then HITS.under = (HITS.under or 0) + 1 end return r end
    SX.Pop = function(...) local r = pop(...) if r then HITS.pops = (HITS.pops or 0) + 1 end return r end
    SX.Heard = (function(heard) return function(...) local r = heard(...) if r == "dry" then HITS.dry = (HITS.dry or 0) + 1 end return r end end)(SX.Heard)
    TE.Heard = function(...) if R(12) == 1 then HELD = R(N > 5 and N or 4) end local r = heard(...) if r then HITS[r] = HITS[r] + 1 end return r end
    TE.Face = function(...) local r = face(...) if r then HITS.face = HITS.face + 1 end return r end
    TE.Begin = function(...) HITS.cast = HITS.cast + 1 return begin(...) end
    TE.Dress = function(w, a, m, ...) if m then HITS.line = HITS.line + 1 end return dress(w, a, m, ...) end
end
if PLACE == "pvp" then local g0 = UnitGUID UnitGUID = function(u) return g0(ON and ON[u] or u) end end      -- (an enemy's target is one of us)
NSX.FM.BookChanged()
local function boot(e, ...) for _, f in ipairs({ unpack(FRAMES) }) do if f.__events and f.__events[e] then trap(e, fire, f, e, ...) end end end
boot("ADDON_LOADED", "BiSHealing") boot("PLAYER_LOGIN") boot("PLAYER_ENTERING_WORLD", true, false)
trap("grid", function() if NSX.FG.Build then NSX.FG.Build() end if NSX.FG.Layout then NSX.FG.Layout() end end)
BLOCKED = {}
NSX.SX.Role = function() return "heal" end
trap("Arm", RD.Arm)
RD.frame:Show()
do      -- two trinkets on, nine in the bags, one or two of them cooling
    STATE.worn = { [13] = 501, [14] = 503 }
    local TR = NSX.TR
    TR.IsTrinket = function(id) return type(id) == "number" and id > 500 and id < 520 end
    TR.Name = function(id) return R(20) > 1 and "Trinket number " .. id or nil end
    TR.Owned = function() local t = {} for i = 501, 511 do t[#t + 1] = i end return t end
    TR.Places = function() local t = {} for i = 501, 511 do t[i] = { 0, i - 500 } end return t end
    TR.Left = function(id) return id %% 4 == 0 and R(90) or 0 end
end
local UNITS = { "player", "target", "targettarget", "pet", "nameplate1", "nameplate2", "focus" }
for i = 1, N do UNITS[#UNITS + 1] = (N > 5 and "raid" .. i) or (i < 5 and "party" .. i) or "player" end
local plain = { h = UnitHealth, p = UnitPower, hp = UnitHealthPercent, n = GetUnitName }
PROT = {}
-- protected in a fight: every secure button, whatever holds one, and whatever one hangs on (the anchor chain). The client refuses to move, size, show or re-hang any of them.
local MOVES = { "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth", "SetHeight", "SetParent", "SetScale", "Show", "Hide", "SetShown", "SetFrameLevel", "SetFrameStrata" }
local wrapped = {}
local function protect()
    PROT = {}
    local function add(f)
        if type(f) == "string" then f = _G[f] end
        if type(f) ~= "table" or not f.__kind or f == UIParent or f == _G.WorldFrame or PROT[f] then return end
        PROT[f] = true
        add(f.__parent)
        for _, q in ipairs(f.points or {}) do if type(q[2]) == "table" or type(q[2]) == "string" then add(q[2]) end end
        if type(f.__allpoints) == "table" then add(f.__allpoints) end
    end
    for _, f in ipairs(FRAMES) do if f.__secure then add(f) end end
    PROTN = 0
    for f in pairs(PROT) do
        PROTN = PROTN + 1
        if not wrapped[f] then
            wrapped[f] = true
            for _, m in ipairs(MOVES) do
                local real = f[m]
                if type(real) == "function" then
                    f[m] = function(self, ...)
                        if STATE.inCombat and PROT[self] and not WATCH then BLOCKLOG(m) return end
                        return real(self, ...)
                    end
                end
            end
        end
    end
end
-- A HARD FIGHT (every other one): whatever the game may hide about somebody else is hidden, each with its right kind (29 Dec 2026)
local HARD = { UnitIsDeadOrGhost = 1, UnitIsDead = 1, UnitIsUnit = 1, UnitCanAttack = 1, UnitIsEnemy = 1, UnitIsFriend = 1, UnitInRange = 2, UnitIsAFK = 1,
    UnitIsConnected = 1, UnitHasIncomingResurrection = 1, UnitThreatSituation = "n", GetRaidTargetIndex = "n", UnitGetIncomingHeals = "n", UnitGetTotalAbsorbs = "n",
    UnitGetTotalHealAbsorbs = "n", UnitHealthMax = "n", UnitPowerMax = "n", UnitName = "s", UnitClass = "ss", UnitGUID = "s" }
local open, hard = {}, 0
for k in pairs(HARD) do open[k] = _G[k] end
open.cast, open.reach = UnitCastingInfo, C_Spell.IsSpellInRange
local yes = SECRET.yesno
local function hide(on)
    for k, how in pairs(HARD) do
        local real = open[k]
        if real then
            _G[k] = not on and real or function(u, ...)
                local o = ...
                if u == "player" and (k ~= "UnitIsUnit" or o == "player") then return real(u, ...) end
                if (k == "UnitClass" or k == "UnitGUID" or k == "UnitName") and not (type(u) == "string" and (u:find("target") or u:find("nameplate"))) then return real(u, ...) end
                if real(u, ...) == nil then return nil end
                if how == 1 then return yes() elseif how == 2 then return yes(), yes() elseif how == "n" then return secretNumber()
                elseif how == "s" then return secretString() end
                return secretString(), secretString()
            end
        end
    end
    UnitCastingInfo = not on and open.cast or function(u)
        if u == "player" then return open.cast(u) end
        if R(2) == 1 then return secretString(), secretString(), secretNumber(), secretNumber(), secretNumber(), false, secretString(), yes(), secretNumber() end
    end
    C_Spell.IsSpellInRange = not on and open.reach or function(s, u) if u == "player" or open.reach(s, u) == nil then return open.reach(s, u) end return yes() end
end
local function world(fight)
    if fight then hard = hard + 1 end
    hide(fight and hard %% 2 == 1)
    if fight then protect() end
    STATE.inCombat, STATE.lazyAuras = fight, nil
    if fight then
        UnitHealth = function() return secretNumber(1) end
        UnitPower = function() return secretNumber(1) end
        STATE.classSecret = false
        -- who a target is, is hidden in a fight; nobody there answers nil (29 Dec 2026: a label that once held it stays hidden)
        GetUnitName = function(u, ...)
            if type(u) == "string" and u:find("target$") then return STATE.units[u] and secretString() or nil end
            return plain.n(u, ...)
        end
    else
        UnitHealth, UnitPower = plain.h, plain.p
        GetUnitName = function(u, ...) if type(u) == "string" and u:find("target$") and not STATE.units[u] then return nil end return plain.n(u, ...) end
    end
end
local function all(event, ...)
    for _, f in ipairs(FRAMES) do
        if f.__events and f.__events[event] then local a = { ... } trap(event, fire, f, event, unpack(a)) end
    end
end
local SPELLS = { 331, 1064, 8004, 774, 8936, 139, 2006, 25123, 57994, 1000 + 61, 1000 + 1, 1000 + 5 }
local function args(e, fight)
    local u = UNITS[R(#UNITS)]
    if e:find("^UNIT_SPELLCAST") then return u, "guid" .. R(9), (fight and u ~= "player") and secretNumber(5) or SPELLS[R(#SPELLS)] end
    if e == "UNIT_COMBAT" then return u, ({ "WOUND", "HEAL", "DODGE" })[R(3)], ({ "", "CRITICAL", "CRUSHING" })[R(3)], fight and secretNumber(7) or R(900), R(3) == 1 and 4 or 1 end
    if e == "MODIFIER_STATE_CHANGED" then local k = ({ "LSHIFT", "LCTRL", "LALT" })[R(3)] STATE.shift = R(2) == 1 return k, STATE.shift and 1 or 0 end
    if e == "UNIT_AURA" then return u, { isFullUpdate = R(3) == 1 } end
    if e == "ENCOUNTER_START" then return R(9), "Boss" .. R(3), 9, N end
    if e == "ENCOUNTER_END" then return R(9), "Boss" .. R(3), 9, N, R(0, 1) end
    if e == "CHAT_MSG_ADDON" then return "BiS", "x:" .. R(99), "RAID", "Orlo" end
    if e:find("^CHAT_MSG") then return "the text", "Orlo" end
    if e:find("^NAME_PLATE") then return "nameplate" .. R(2) end
    if e:find("^ADDON_") then return "Somebody", "Show()" end
    if e:find("^UNIT_") or e == "INCOMING_RESURRECT_CHANGED" or e == "PLAYER_ROLES_ASSIGNED" then return u, "MANA" end
    if e == "PLAYER_TOTEM_UPDATE" then return R(4) end
    if e == "UI_ERROR_MESSAGE" then return 50, ({ "Out of range.", "Target not in line of sight", "Interrupted" })[R(3)] end
    if e == "COMBAT_TEXT_UPDATE" then return ({ "HEAL", "SPELL_AURA_END", "DAMAGE" })[R(3)] end
    return nil
end
local SKIP = { PLAYER_LOGIN = 1, PLAYER_LOGOUT = 1, PLAYER_REGEN_DISABLED = 1, PLAYER_REGEN_ENABLED = 1, ADDON_LOADED = 1, GLOBAL_MOUSE_DOWN = 1 }
local fight, since, fired, updates, fights = false, 0, 0, 0, 0
local realUnits = STATE.units
for step = 1, STEPS do
    since = since + 1
    if R(60) == 1 or since > 150 then
        since = 0
        if not fight then
            all("PLAYER_REGEN_DISABLED") world(true) fight = true fights = fights + 1
        else world(false) fight = false all("PLAYER_REGEN_ENABLED") end
    end
    -- (a random command may put the classic look on or hide the deck: played for a while, then the deck again)
    if step %% 40 == 0 and not fight and (not NSX.RU.On() or not RD.frame:IsShown()) then
        CLASSIC = (CLASSIC or 0) + 1
        d.look, NSX.RU.old, RD.shownFor, RD.FORCE_DISC, d.radar.sw, d.radar.hidden = "radar", false, true, false, type(d.radar.sw) == "table" and d.radar.sw or {}, nil
        trap("deck again", RD.Apply) trap("Arm", RD.Arm) RD.frame:Show()
    end
    -- people die, go away, change places; you get another target; a cast begins
    local u = UNITS[R(#UNITS)]
    if R(8) == 1 then STATE.dead[u] = R(3) == 1 or nil end
    if R(10) == 1 then HP[u] = R(100) end
    if R(12) == 1 then STATE.units.target = R(4) > 1 or nil STATE.units.targettarget = STATE.units.target and R(3) > 1 or nil all("PLAYER_TARGET_CHANGED") end
    if R(40) == 1 and N > 5 then local v = "raid" .. R(2, N) STATE.units[v] = (not STATE.units[v]) or nil all("GROUP_ROSTER_UPDATE") end
    if PLACE == "pvp" then                                     -- the enemies turn to somebody else; now and then you leave, and come again
        for i = 1, 2 do STATE.units["nameplate" .. i], STATE.hostile["nameplate" .. i], STATE.units["nameplate" .. i .. "target"] = true, true, true
            if R(6) == 1 then ON = ON or {} ON["nameplate" .. i .. "target"] = (N > 5 and "raid" or "party") .. R(2, 3) end end
        local t = (N > 5 and "raid" or "party") .. R(N) .. "target" STATE.units[t] = R(5) > 1 or nil STATE.hostile[t] = R(4) > 1 or nil
        if R(80) == 1 then STATE.instance = STATE.instance == nil and "pvp" or nil all("PLAYER_ENTERING_WORLD") end
        local W = NSX.WH if W.on then WHO = (WHO or 0) + 1 end
        for _, sp in ipairs(RD.spokes) do if sp.foeBar and sp.foeBar:IsShown() then WHOROW = (WHOROW or 0) + 1 end if sp.jumpN then WHORED = (WHORED or 0) + 1 end end
    end
    STATE.casting[u .. (R(2) == 1 and "target" or "")] = ({ "cast", "channel" })[R(5)]
    -- three events, each to every frame that asks for it
    for _ = 1, 3 do
        local f = FRAMES[R(#FRAMES)]
        for _ = 1, 40 do if f.__events and next(f.__events) and f.__scripts.OnEvent then break end f = FRAMES[R(#FRAMES)] end
        if f.__events and next(f.__events) and f.__scripts.OnEvent then
            local l = {} for e, on in pairs(f.__events) do if on and not SKIP[e] then l[#l + 1] = e end end
            table.sort(l)
            if #l > 0 then local e = l[R(#l)] fired = fired + 1 all(e, args(e, fight)) end
        end
    end
    -- THE BOSS: she swings at whoever has her, turns, casts at somebody, and it lands a moment after (30 Dec 2026)
    if fight and PLACE ~= "pvp" then
        local her, whom = N > 5 and "raid3target" or "party1target", (N > 5 and "raid" or "party") .. HELD
        STATE.units[her], STATE.hostile[her] = R(50) > 1 or nil, true
        local turn = step %% 40
        STATE.casting[her] = turn >= 24 and turn < 34 and "cast" or nil
        if turn == 22 or R(90) == 1 then HELD = R(N > 5 and N or 4) end
        if turn < 24 and turn %% 4 == 0 then all("UNIT_COMBAT", whom, R(4) == 1 and "DODGE" or "WOUND", "", secretNumber(7), 1) end
        if turn == 37 and R(4) > 1 then all("UNIT_COMBAT", whom, "WOUND", "", secretNumber(7), 4) end
    end
    -- THE NUMBERS THAT POP (Sparks.lua): everybody is healed and hit all the time, some of the heals are ours, before our cast is told or after
    if fight then
        local who = R(6) == 1 and "player" or (N > 5 and "raid" .. R(N) or "party" .. R(4))
        local mine, first = R(3) == 1 and NSX.RD.BounceSpoke(who), R(2) == 1
        if mine and first then trap("spark", NSX.SX.Landed, mine) end
        all("UNIT_COMBAT", who, R(4) == 1 and "WOUND" or "HEAL", R(5) == 1 and "CRITICAL" or "", secretNumber(7), R(3) == 1 and 32 or 1)
        if mine and not first then trap("spark", NSX.SX.Landed, mine) end
        if R(200) == 1 then NSX.SX.Role = (function(r) return function() return r end end)(({ "heal", "tank", "damage", "heal" })[R(4)]) end
    end
    -- the mouse walks over the deck; a click
    if R(3) == 1 then
        local f = FRAMES[R(#FRAMES)]
        if f.__shown and (f.__kind == "Button" or f.__kind == "Frame") then
            for _, k in ipairs({ "OnEnter", "OnLeave" }) do local h = f.__scripts[k] if h then trap(k .. " " .. tostring(f.__name), h, f) end end
        end
    end
    -- A KEY HELD AND LET GO (30 Dec 2026: a press on a cure threw 25 times in an evening and no practice raid had ever pressed one), secure ones
    -- too: only what WE hung on the press runs here, never the cast
    if R(2) == 1 then
        KEYS = KEYS or {}
        if #KEYS == 0 or R(40) == 1 then KEYS = {} for _, f in ipairs(FRAMES) do if f.__scripts and f.__scripts.OnMouseDown and f.__scripts.OnMouseUp then KEYS[#KEYS + 1] = f end end end
        local cure = {}
        for _, sp in ipairs(RD.spokes or {}) do for _, q in ipairs(sp.cures or {}) do if q.box and q.box.__scripts.OnMouseDown then cure[#cure + 1] = q.box end end end
        local f = #cure > 0 and R(3) == 1 and cure[R(#cure)] or KEYS[R(math.max(1, #KEYS))]
        if f then
            PRESSED, CURED = (PRESSED or 0) + 1, (CURED or 0) + (#cure > 0 and f == cure[1] and 1 or 0)
            trap("press " .. tostring(f.__name) .. (fight and " (fight)" or ""), f.__scripts.OnMouseDown, f, "LeftButton")
            trap("let go " .. tostring(f.__name) .. (fight and " (fight)" or ""), R(6) == 1 and f.__scripts.OnHide or f.__scripts.OnMouseUp, f, "LeftButton")
        end
    end
    -- Shift over a trinket: the menu, a row of it, the other button, the mouse away
    if R(5) == 1 then
        local TR, chip = NSX.TR, RD["trink" .. R(2)]
        if chip and chip:IsShown() then
            trap("trinket menu" .. (fight and " (fight)" or ""), function()
                TR.flyOver = chip
                if TR.OpenFly(chip) then
                    MENUS, NAMED = (MENUS or 0) + 1, (NAMED or 0) + (TR.col.named and 1 or 0)
                    local b = TR.col.b[R(TR.col.count)]
                    b.__scripts.OnEnter(b)
                    if R(2) == 1 then b.__scripts.OnClick(b, ({ "LeftButton", "RightButton" })[R(2)]) else b.__scripts.OnLeave(b) end
                end
                TR.flyOver = nil
            end)
        end
    end
    -- a command typed, a button of ours clicked (never a secure one), in a fight or out of one
    if R(12) == 1 then
        COMMANDS = COMMANDS or (function() local l = {} for k, f in pairs(NSX.DO) do if type(f) == "function" then l[#l + 1] = k end end table.sort(l) return l end)()
        local c = COMMANDS[R(#COMMANDS)]
        SAID = (SAID or 0) + 1
        local pr = print print = function() end
        trap("/bish " .. c .. (fight and " (fight)" or ""), SlashCmdList.BISHEALING, c .. ({ "", " on", " off", " 3", " party1" })[R(5)])
        print = pr
    end
    if R(4) == 1 then
        for _ = 1, 60 do
            local f = FRAMES[R(#FRAMES)]
            local h = f.__scripts and f.__scripts.OnClick
            local up = f while up and up.__shown ~= false do up = up.__parent end
            if h and not f.__secure and not up and f.__kind ~= "Slider" then
                CLICKED = (CLICKED or 0) + 1
                trap("click " .. tostring(f.__name) .. (fight and " (fight)" or ""), h, f, ({ "LeftButton", "RightButton" })[R(2)], false) break
            end
        end
    end
    -- time goes on
    TICKER(0.1)
    local due = {}
    for i = #QUEUE, 1, -1 do if QUEUE[i][1] <= GetTime() then due[#due + 1] = table.remove(QUEUE, i) end end
    for _, q in ipairs(due) do if q[2] then TIMERS = (TIMERS or 0) + 1 trap("timer", q[2]) end end
    if step %% 3 == 0 then
        for _, f in ipairs(FRAMES) do local h = f.__scripts and f.__scripts.OnUpdate if h and f.__shown then updates = updates + 1 trap("OnUpdate " .. tostring(f.__name), h, f, 0.3) end end
    end
end
if fight then world(false) all("PLAYER_REGEN_ENABLED") end
do local a, b, ev, t = 0, 0, 0, {} for _, f in ipairs(FRAMES) do if f.__scripts and f.__scripts.OnUpdate then a = a + 1 if f.__shown then b = b + 1 end end if f.__events and next(f.__events) then ev = ev + 1 end end
print("WORLD sparks: under people", HITS.under or 0, "hit and no heal", HITS.dry or 0, "beside you", HITS.pops or 0) print("WORLD boss: blows", HITS.blow, "casts", HITS.cast, "landed", HITS.landed, "face shown", HITS.face, "green line set", HITS.line) print("WORLD deck", tostring(NSX.RU.On()), "look", tostring(NSX.FG.Look()), "OnUpdate frames", a, "shown", b, "listeners", ev, "eats", #NSX.EA.list, "spokes", #RD.spokes, "driver", tostring(NSX.FG.anchor), "active", tostring(RD.Active()), "frame", tostring(RD.frame:IsShown()), "ticker", tostring(RD.ticker), "timers", TIMERS, "waiting", #QUEUE, "protected", PROTN, "commands", SAID, "clicks", CLICKED, "back to the deck", CLASSIC) end
print("WORLD keys held", PRESSED, "a first cure", CURED, "trinket menus", MENUS, "with names", NAMED)
if PLACE == "pvp" then print("WORLD battleground: steps on", WHO, "rows shown", WHOROW, "red numbers", WHORED) end
print(("SOAK %%s %%d seed %%d: %%d events, %%d fights, %%d updates, %%d frames, %%d kinds of error"):format(CLASS, N, SEED, fired, fights, updates, #FRAMES, #order))
for k, n in pairs(BLOCKED) do print("BLOCK x" .. n .. " " .. k) end
for _, h in ipairs(order) do local b = bad[h] print("ERR x" .. b.n .. " [" .. b.what .. "] " .. h) for l in b.err:gmatch("[^\n]+") do if l:find("%%.lua:") and not l:find("tests") then print("      " .. l:sub(1, 150)) end end end
]==]
body = body:format(CLASS, N, SEED, STEPS, PLACE, PLACE)
local world = "STATE, FRAMES, TICKER, SECRET, FIRE_, NSX = STATE, frames, TICK, secretMeta, nil, NS\n"
arg = { [0] = "dev/tests.lua", "." }
local whole = src:sub(1, cut1 - 1) .. before .. src:sub(cut1, cut2 - 1) .. world .. ";(function(...)\n" .. sc:sub(1, endAt - 1) .. body .. "\nend)(unpack(arg))\n"
assert(loadstring(whole, "=soak"))()
