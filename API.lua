--------------------------------------------------------------------------------
-- BiSHealingAPI: for other addons (16 Oct 2026, playbook 5a - shaped like BiSToolsAPI).
--
-- What BiS Healing is best at: what a click on a healing cell casts, and the BiS> now block. So
-- another addon may ASK what the player's mouse is bound to, whether the grid and the block are
-- up, who the player's tank is - and OPEN the bind window or the options, the same as a click on
-- the minimap button. A caller never reaches into NS.FM, NS.FN, BiSHealingDB or a frame name
-- (BiSHealingNowBlock): it asks here, and here stays the same while the insides change.
--
--   * BiSHealingAPI.major = 1. A caller checks api.major == 1 before using it.
--   * BiSHealingAPI.version goes up when something is added; nothing is changed or taken away
--     without a new major.
--   * Nothing here changes BiS Healing's settings: no bind, no switch, no position. Every call is
--     safe at any time: before login (the grid is built at PLAYER_LOGIN) it answers nil,
--     "not ready". It never errors.
--   * Every answer is a COPY - editing one changes nothing in the addon.
--
-- A bind (a table, copied):
--   { key      = "shift-left",            -- modifier .. slot, as the addon stores it
--     mod      = "shift-",                -- "", "shift-", "ctrl-" or "alt-"
--     slot     = "left",                  -- one of Slots()'s keys
--     cast     = "Nature's Swiftness+Healing Wave(Rank 10)",   -- the stored bind, untouched
--     spell    = "Healing Wave",          -- the heal's name, rank left off; nil for a ping
--     rank     = "Rank 10",               -- as the client words it, or nil (no rank / a ping)
--     boost    = "Nature's Swiftness",    -- the spell cast first, or nil
--     trinkets = {},                      -- always empty since 26 Nov 2026 (no trinkets on the binds;
--                                         --   kept so a reader of the field does not break)
--     ping     = "assist" | nil }         -- a ping bind: the ping's key, and spell is nil
--
-- FUNCTIONS (all since version 1)
--   BiSHealingAPI.Ready()
--       -> true, or nil, "not ready".
--   BiSHealingAPI.Shown()
--       -> true / false: the player's show/hide switch for the frames of their look, the deck's or the
--          classic cells' (/bish show, /bish hide),
--          or nil, "not ready".
--   BiSHealingAPI.CliqueOn()
--       -> true when the player has handed every click on the cells to Clique (then the binds
--          below do nothing on the cells), false otherwise, or nil, "not ready".
--   BiSHealingAPI.Slots()
--       -> a list of { key = "left", label = "Left click", wheel = false } - every mouse slot
--          a bind can sit on, in the bind window's order - or nil, "not ready". The modifiers
--          are always "", "shift-", "ctrl-", "alt-".
--   BiSHealingAPI.Binds()
--       -> a table of binds keyed by their key ({ ["shift-left"] = bind, ... }; {} when nothing
--          is bound), or nil, "not ready".
--   BiSHealingAPI.Bind(slot, mod)
--       slot: one of Slots()'s keys. mod: optional, "", "shift", "ctrl", "alt" (a trailing "-"
--             is fine too); nil = no modifier.
--       -> that bind, or nil and why: "not ready", "no such slot", "no such modifier",
--          "nothing bound".
--   BiSHealingAPI.Now()
--       -> { on = true|false,       -- the player's BiS> now switch
--            shown = true|false,    -- the block is on screen right now
--            buttons = { "help", "shield", ... },   -- the keys it holds now, in its learned order
--            tank = "Name Surname" | nil }          -- see Tank()
--          or nil, "not ready".
--   BiSHealingAPI.Tank()
--       -> the name of the player's chosen tank (BiS> now's Tank button), as the client wrote it,
--          or nil, "not ready" / "no tank".
--   BiSHealingAPI.OpenBinds()
--       -> true once the bind window (the picture of the mouse) is open - opened if it was not,
--          left alone if it was; or nil, "not ready" / "failed".
--   BiSHealingAPI.OpenOptions()
--       -> true once the options window is open; or nil, "not ready" / "failed".
--   BiSHealingAPI.RegisterCallback(owner, event, fn)
--       owner: any non-nil value (your addon's name or table); event: a name below; fn(event, ...).
--       -> true, or nil, "bad owner" / "no such event" / "not a function". One fn per owner+event.
--   BiSHealingAPI.UnregisterCallback(owner, event)
--       -> true, or nil, "not registered".
--
-- SINCE VERSION 2 (11 Nov 2026 - the radar look; Arn: "when i try and shift click the bis tools it trys to send the
-- window and anchor it to the radar but only the left side is right")
--   BiSHealingAPI.Look()
--       -> "classic", "cockpit" (classic in dark colours) or "radar" (the deck) - the look they picked; or nil, "not ready".
--   BiSHealingAPI.RadarEdge()
--       -> while the radar look is on screen: a FRAME to anchor to (never a texture: a box holding
--          secure buttons may only be pinned to a frame) - the radar's whole outline,
--          every rail included - then the soft edge's width in pixels beyond it, then the radar
--          frame (hook its SetPoint / SetScale to follow it: it moves and resizes out of a fight
--          only); nil, "not shown" otherwise. ONLY for SetPoint against it: never change it, show
--          it, hide it or parent to it.
--
-- SINCE VERSION 3 (18 Nov 2026 - BiS Tools' combo; Arn: "I click something and it changes the totems on my deck")
--   BiSHealingAPI.SetTotems(set)
--       set = { fire = "Flametongue Totem", earth = "Strength of Earth Totem", air = "Grace of Air Totem",
--               water = ... } (or slot numbers 1 fire, 2 earth, 3 water, 4 air; false clears one; one left out is left
--       alone). The deck's four totem boxes drop these from their next click. OUT OF A FIGHT ONLY.
--       -> true; or nil, "not ready" / "in a fight" / "no totems".
--   BiSHealingAPI.Totems()
--       -> { fire = name, earth = name, water = name, air = name } - what each box drops now (nil where none).
--
-- SINCE VERSION 4 (22 Nov 2026 - BiS Tools' BiS>totems):
--   BiSHealingAPI.SetCall(name)   which Call the deck's CALL button drops; nil = the old way. Out of a fight only.
--                                 -> true; or nil, "not ready" / "in a fight" / "not known".
--   BiSHealingAPI.Call()          -> the name of the one it drops now, or nil.
--
-- SINCE VERSION 5 (6 Dec 2026 - courtesy, so a neighbour can ask before it posts the same line):
--   BiSHealingAPI.SaysLossOfControl()   -> true when BiS Healing tells the party you are stunned / silenced / locked
--                                          out (its switch on and no other addon here already saying it), else false.
--
-- THE STUDIO (since version 6, 12 Dec 2026 - Studio.lua; the contract is _bisdev/studio/README.md):
--   BiSHealingAPI.StudioShots()
--       -> a list of { id, title, caption, files, wait, Stage, Clear } - the windows BiS Studio (a private addon,
--          never published) pictures for the gallery: the deck (a party, a boss warning, a raid, its window), the
--          classic cells (a raid) and the mouse binds. Stage() sets a window up with a PRETEND group (made-up names
--          and health, shown, never saved - the studio is a level 1 character alone) and answers the frame to crop
--          to, or nil and why ("in a fight"); Clear() puts everything back. Or nil, "not ready".
--
--   BiSHealingAPI.StudioShots("probe")  (since version 7, 28 Dec 2026)
--       -> what lights and what rolls, for the probe deck: { id, title, wait, Stage, Clear, Say } - Say() answers what
--          the stage found, one or two lines. Never pictures for the gallery.
--   BiSHealingAPI.StudioShots("tablet") (since version 8, 28 Dec 2026)
--       -> the same shape: every page of the one window (Tablet.lua). It opens them and changes nothing you set.
--   BiSHealingAPI.StudioShots("classes") (since version 9, 29 Dec 2026)
--       -> the same shape with Wrong(): the deck as every class has it, its spells pretend. Wrong() answers a list of
--          faults, or nil.
--
-- SINCE VERSION 10 (2 Jan 2027):
--   BiSHealingAPI.StudioShots("sounds") -> the same shape: every clip tried on the game, every name read, the page of sounds.
--   BiSHealingAPI.BuffOf(item)   -> the buff or debuff an item leaves: its name, its spell number, "buff" or "debuff"; nil = none.
--
-- EVENTS (since version 1). Each callback is pcalled: a listener's error stays its own.
--   "BiSHealing_BindsChanged"  fn(event) - the player changed a bind (dropped, cleared, stepped a
--                              rank). Ask Binds() for the new ones.
--   "BiSHealing_TankChanged"   fn(event, name) - the player chose a tank (name) or let go (nil).
--   "BiSHealing_Shown"         fn(event, shown) - the grid's show/hide switch was flipped.
--------------------------------------------------------------------------------
local _, NS = ...
NS = NS or {}

local API = { major = 1, version = 10 }
BiSHealingAPI = API

local EVENTS = { BiSHealing_BindsChanged = true, BiSHealing_TankChanged = true, BiSHealing_Shown = true }
local owners = {}    -- event -> { [owner] = fn }

local MODS = { [""] = "", shift = "shift-", ctrl = "ctrl-", alt = "alt-",
               ["shift-"] = "shift-", ["ctrl-"] = "ctrl-", ["alt-"] = "alt-" }

-- the grid is built at PLAYER_LOGIN (Core's boot -> FG.Start), after the saved table is in
local function ready()
    local FG = NS.FG
    if not (FG and FG.anchor and type(_G.BiSHealingDB) == "table" and NS.DB) then return nil, "not ready" end
    local ok, d = pcall(NS.DB)
    if not ok or type(d) ~= "table" then return nil, "not ready" end
    return d
end

-- a plain string we may hand on, or nil
local function plain(v)
    if type(v) ~= "string" or v == "" then return nil end
    if NS.Secret and NS.Secret(v) then return nil end
    return v
end

-- one call into the addon's insides, which may change: nil when it is missing or throws
local function try(fn, ...)
    if type(fn) ~= "function" then return nil end
    local res = { pcall(fn, ...) }
    if not res[1] then return nil end
    return unpack(res, 2, table.maxn(res))
end

local function slotOf(key)
    for _, s in ipairs((NS.FM and NS.FM.SLOTS) or {}) do
        if s.key == key then return s end
    end
    return nil
end

-- one stored bind, taken apart into fresh plain values
local function entry(key, cast)
    if type(key) ~= "string" or type(cast) ~= "string" then return nil end
    local FM = NS.FM or {}
    local mod, slot = key:match("^(%a+%-)(.+)$")
    if not (mod and MODS[mod]) then mod, slot = "", key end
    local e = { key = key, mod = mod, slot = slot, cast = cast, trinkets = {} }
    local ping = try(FM.PingOf, cast)
    if ping then
        e.ping = ping
        return e
    end
    local spell, rank = try(FM.Split, cast)
    e.spell = plain(spell) or cast
    e.rank = plain(rank)
    local _, boost = try(FM.Front, cast)
    e.boost = plain(boost)
    return e                                     -- (trinkets stays {}: since 26 Nov 2026 no bind uses one)
end

function API.Ready()
    local d, why = ready()
    if not d then return nil, why end
    return true
end

function API.Shown()
    local d, why = ready()
    if not d then return nil, why end
    return NS.IsShown()
end

function API.CliqueOn()
    local d, why = ready()
    if not d then return nil, why end
    return d.clique == true
end

function API.Slots()
    local d, why = ready()
    if not d then return nil, why end
    local out = {}
    for _, s in ipairs((NS.FM and NS.FM.SLOTS) or {}) do
        out[#out + 1] = { key = s.key, label = s.label, wheel = s.bind ~= nil }
    end
    return out
end

function API.Binds()
    local d, why = ready()
    if not d then return nil, why end
    local out = {}
    for key, cast in pairs(type(d.binds) == "table" and d.binds or {}) do
        local e = entry(key, cast)
        if e then out[key] = e end
    end
    return out
end

function API.Bind(slot, mod)
    local d, why = ready()
    if not d then return nil, why end
    if type(slot) ~= "string" or not slotOf(slot) then return nil, "no such slot" end
    local m = MODS[mod == nil and "" or mod]
    if not m then return nil, "no such modifier" end
    local key = m .. slot
    local cast = type(d.binds) == "table" and d.binds[key] or nil
    local e = entry(key, cast)
    if not e then return nil, "nothing bound" end
    return e
end

local function tank(d)
    local FN = NS.FN
    local t = FN and try(FN.Tank)
    if t == nil and type(d.tank) == "string" then t = d.tank end
    return plain(t)
end

function API.Now()
    local d, why = ready()
    if not d then return nil, why end
    local FN = NS.FN or {}
    local block = FN.block
    local shown = false
    if block and block.IsShown then shown = try(block.IsShown, block) and true or false end
    local buttons = {}
    if shown then
        local mine = try(FN.Mine)
        for _, k in ipairs(type(mine) == "table" and mine or {}) do
            if type(k) == "string" then buttons[#buttons + 1] = k end
        end
    end
    return { on = d.now == true, shown = shown, buttons = buttons, tank = tank(d) }
end

function API.Look()
    local d, why = ready()
    if not d then return nil, why end
    local FG = NS.FG
    local l = FG and try(FG.Look)
    return type(l) == "string" and l or "classic"
end

function API.RadarEdge()
    local d, why = ready()
    if not d then return nil, why end
    local RD = NS.RD
    local f = RD and RD.frame
    if not (RD and RD.hull and f and try(RD.Active) and try(f.IsShown, f)) then return nil, "not shown" end
    -- a FRAME, never the hull texture: a frame holding secure buttons may not be pinned to a texture (12 Nov 2026)
    return RD.edgeFrame or f, (RD.EDGE_N or 0) * (RD.EDGE_PX or 0), f
end

function API.SetTotems(set)
    local d, why = ready()
    if not d then return nil, why end
    local RD = NS.RD
    if not (RD and RD.SetTotems) then return nil, "not ready" end
    local ok, a, b = pcall(RD.SetTotems, set)
    if not ok then return nil, "failed" end
    return a, b
end

--- (v4) which Call the deck's CALL button drops: "Call of the Elements" / "... Ancestors" / "... Spirits". Out of a fight only.
function API.SetCall(name)
    local d, why = ready()
    if not d then return nil, why end
    if not (NS.CP and NS.CP.Choose) then return nil, "not ready" end
    local ok, a, b = pcall(NS.CP.Choose, name)
    if not ok then return nil, "failed" end
    return a, b
end
function API.Call()
    local d, why = ready()
    if not d then return nil, why end
    local c = NS.CP and NS.CP.Chosen and NS.CP.Chosen()
    return c or (NS.RD and NS.RD.call and NS.RD.call.spell) or nil
end

function API.Totems()
    local d, why = ready()
    if not d then return nil, why end
    local R = type(d.radar) == "table" and d.radar or {}         -- (the deck keeps its boxes in the radar's table)
    local out, slots = {}, type(R.totemSlots) == "table" and R.totemSlots or {}
    for name, slot in pairs({ fire = 1, earth = 2, water = 3, air = 4 }) do out[name] = plain(slots[slot]) end
    return out
end

function API.SaysLossOfControl()
    return NS.EN and NS.EN.SaysLoss and NS.EN.SaysLoss() or false
end

--- (v6) BiS Studio's shot list: a copy each time (the words and the files; Stage / Clear are the addon's own).
function API.StudioShots(kind)
    local d, why = ready()
    if not d then return nil, why end
    if not (NS.Studio and NS.Studio.Shots) then return nil, "not ready" end
    if kind == "probe" then return NS.Studio.Probes() end
    if kind == "tablet" then return NS.TB and NS.TB.Shots() end
    if kind == "classes" then return NS.Studio.Classes() end
    if kind == "sounds" then return NS.Studio.Sounds() end
    return NS.Studio.Shots()
end

--- (version 10, 2 Jan 2027) An item -> the buff or debuff it leaves: its name, its spell number, "buff" or "debuff". A trinket that sets
--- one off by itself counts. nil = it leaves none, or there is no such item.
function API.BuffOf(item)
    local ok, e = pcall(function() return NS.HR.OfItem(tonumber(item) or type(item) == "string" and item:match("item:(%d+)")) end)
    if not (ok and e) then return nil end
    return e.name, e.id, e.kind
end

function API.Tank()
    local d, why = ready()
    if not d then return nil, why end
    local t = tank(d)
    if not t then return nil, "no tank" end
    return t
end

-- Since 29 Dec 2026 both are pages of the one window (Tablet.lua). nil = no kit in the game: the older window.
local function tablet(page)
    if not NS.TB then return nil end
    return try(NS.TB.Door, page, true)
end

function API.OpenBinds()
    local d, why = ready()
    if not d then return nil, why end
    local done = tablet("clicks")
    if done ~= nil then return done or nil, not done and "failed" or nil end
    local FM = NS.FM or {}
    local w = try(FM.Window)
    if not (w and w.IsShown) then return nil, "failed" end
    if not try(w.IsShown, w) then
        if NS.DO and NS.DO.mouse then try(NS.DO.mouse) else try(FM.Toggle) end
    end
    if not try(w.IsShown, w) then return nil, "failed" end
    return true
end

function API.OpenOptions()
    local d, why = ready()
    if not d then return nil, why end
    local done = tablet()
    if done ~= nil then return done or nil, not done and "failed" or nil end
    local CFG = NS.CFG or {}
    local f = try(CFG.Build)
    if not (f and f.IsShown) then return nil, "failed" end
    if not try(f.IsShown, f) then try(CFG.Open) end
    if not try(f.IsShown, f) then return nil, "failed" end
    return true
end

function API.RegisterCallback(owner, event, fn)
    if owner == nil then return nil, "bad owner" end
    if not EVENTS[event] then return nil, "no such event" end
    if type(fn) ~= "function" then return nil, "not a function" end
    owners[event] = owners[event] or {}
    owners[event][owner] = fn
    return true
end

function API.UnregisterCallback(owner, event)
    local list = event and owners[event]
    if owner == nil or not (list and list[owner]) then return nil, "not registered" end
    list[owner] = nil
    return true
end

-- Mouse.lua, Now.lua and Core.lua call this when something worth announcing happened. Only plain
-- values are handed on, so a listener cannot reach the addon's tables through them.
function NS.Announce(event, ...)
    local list = owners[event]
    if not list then return end
    for _, fn in pairs(list) do
        pcall(fn, event, ...)
    end
end
