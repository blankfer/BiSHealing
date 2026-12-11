--[[ BiSHealing / BossWarn.lua (NS.BW) - THE BOSS'S WARNINGS ON THE DECK (11 Dec 2026).

  Arn, 11 Dec, after a raid with the ForeverAuras Fojji Hyjal pack: "need a toggle on our deck to show boss warnings by
  lighting up the box". The pack reads nobody's auras: it listens to ENCOUNTER_WARNING, the game's OWN boss warning, which
  hands addons a table - text, casterName, targetName, iconFileID, severity (0 minor, 1 medium, 2 critical), duration,
  shouldShowWarning (studied learn-only: the pack's `aura_env.onWarning`, FojjiCore_RaidTools/RaidPacks.lua `fight.warn`).
  We take the same event and light the TARGET'S deck box: a thick pulsing outline round the whole box (red = critical,
  amber = the rest - the deck's two warning colours) and the warning's icon in the middle of the bar, for the warning's own
  time (BW.HOLD_MIN..BW.HOLD_MAX seconds). A warning with no one named lights nothing. Nothing is said in chat.

  WHO IT IS, tried in order (each only while the answer is PLAIN - a secret value is never compared):
    1 targetGUID == a box's UnitGUID      2 UnitTokenFromGUID(targetGUID) names a box's unit
    3 targetName == a box's name (whole names on Forever, a realm cut off both sides)
  UNTESTED LIVE: which of these the game leaves readable in a raid fight (a group member's GUID can be secret inside an
  instance). So every warning heard while the switch is on is LOGGED (BW.Log: which fields came, plain or secret, which
  road found the box) - `/bish bosswarn log` after the next raid answers it. No names are kept in the log.

  SWITCH: "Boss warnings" (bosswarn, group BOSS), off until ticked. Off = the event is not even registered.
  COST: one event per boss warning (a few a minute in a raid); one OnUpdate only while a box is lit (the pulse).
  `/bish bosswarn test` lights your own box for a few seconds, to see the look out of a raid. ]]
local _, NS = ...
local RD, EN = NS.RD, NS.EN
if not (RD and EN) then return end
local BW = {}
NS.BW = BW

BW.HOLD_MIN, BW.HOLD_MAX = 3, 8     -- seconds a box stays lit (the warning's own duration, kept inside these)
BW.EDGE = 3                         -- the outline's thickness
BW.OUT = 2                          -- how far outside the box it sits
BW.PULSE = 0.6                      -- seconds for one pulse, low to high and back
BW.LOW = 0.35                       -- the pulse's dimmest alpha
BW.ICON_MAX, BW.ICON_MIN = 28, 12
BW.LOG_KEEP = 20
BW.RED = RD.ATTN_RED or { 1.00, 0.15, 0.15, 1 }     -- the deck's own two warning colours -- art
BW.AMBER = RD.ATTN_AMBER or { 1.00, 0.70, 0.15, 1 } -- art
BW.FIELDS = { "targetGUID", "targetName", "casterGUID", "casterName", "text", "iconFileID", "spellID", "tooltipSpellID",
              "severity", "duration", "shouldShowWarning", "isDeadly" }

table.insert(RD.SW, (function()
    local at
    for i, s in ipairs(RD.SW) do if s.group == "DEAD" or s.group == "CLASS ROW" then at = i end end
    return (at or #RD.SW) + 1
end)(), { key = "bosswarn", group = "BOSS", name = "Boss warnings", off = true,
    tip = "When the game's own boss warning names someone in your group, their box lights up: a pulsing outline (red = critical, amber = the rest) and the warning's icon, for a few seconds." })
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.bosswarn = true

local function plain(v) if NS.Plain then return NS.Plain(v) end return v end
local function secret(v) return NS.Secret and NS.Secret(v) or false end
local function now() return (GetTime and GetTime()) or 0 end
local function db()
    local d = NS.DB and NS.DB()
    if not d then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    return d.radar
end
--- A field of the warning: its plain value, or nil (missing or secret); second value = it came but secret.
local function field(info, k)
    local ok, v = pcall(function() return info[k] end)
    if not ok or type(v) == "nil" then return nil, false end
    if secret(v) then return nil, true end
    return v, false
end
local function bare(name)
    if type(name) ~= "string" then return nil end
    return (name:match("^([^%-]+)") or name)
end

function BW.On() return RD.Sw("bosswarn") and RD.Deck and RD.Deck() or false end

-- ------------------------------------------------------------------ who it is

--- The deck boxes that hold someone now.
local function boxes()
    local out = {}
    for _, sp in ipairs(RD.spokes or {}) do
        if sp.unit and sp.deckPlate and sp.deckPlate:IsShown() then out[#out + 1] = sp end
    end
    return out
end

--- The box the warning names, and the road that found it ("guid" / "token" / "name"), else nil and why
--- ("secret": a target came but could not be read; "none": nobody named).
function BW.Find(info)
    local list = boxes()
    local guid, gHidden = field(info, "targetGUID")
    if type(guid) == "string" and guid ~= "" then
        for _, sp in ipairs(list) do
            local ok, g = pcall(UnitGUID, sp.unit)
            if ok and not secret(g) and g == guid then return sp, "guid" end
        end
    end
    -- the client turns a GUID into a unit token itself (it may take a GUID it will not let us read)
    local rawOk, raw = pcall(function() return info.targetGUID end)
    if rawOk and type(raw) ~= "nil" and UnitTokenFromGUID then
        local ok, tok = pcall(UnitTokenFromGUID, raw)
        if ok and type(tok) == "string" and not secret(tok) and tok ~= "" then
            for _, sp in ipairs(list) do
                if sp.unit == tok then return sp, "token" end
            end
            for _, sp in ipairs(list) do
                local okU, same = pcall(UnitIsUnit, sp.unit, tok)
                if okU and not secret(same) and same == true then return sp, "token" end
            end
        end
    end
    local name, nHidden = field(info, "targetName")
    name = bare(name)
    if name and name ~= "" then
        for _, sp in ipairs(list) do
            local ok, n = pcall(UnitName, sp.unit)
            if ok and not secret(n) and bare(n) == name then return sp, "name" end
        end
    end
    if gHidden or nHidden or guid or name then return nil, "secret" end
    return nil, "none"
end

-- ------------------------------------------------------------------ the light

local function edges(f, w)
    local out = {}
    for _, s in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
                         { "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false } }) do
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(1, 1, 1, 1)                -- white, tinted by SetVertexColor -- art
        t:SetPoint(s[1]) t:SetPoint(s[2])
        if s[3] then t:SetHeight(w) else t:SetWidth(w) end
        out[#out + 1] = t
    end
    return out
end

--- The box's light, built on first need: a plain frame on the box's plate (takes no click), over the name and the icons.
function BW.Light(sp)
    local p = sp and RD.DeckPlate(sp)
    if not p then return nil end
    local f = sp.bwLight
    if not f then
        f = CreateFrame("Frame", nil, p)
        f:SetPoint("TOPLEFT", p, "TOPLEFT", -BW.OUT, BW.OUT)
        f:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", BW.OUT, -BW.OUT)
        f.edges = edges(f, BW.EDGE)
        f.icon = f:CreateTexture(nil, "OVERLAY")
        f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
        if f.icon.SetTexCoord then f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        f:Hide()
        sp.bwLight = f
    end
    local lvl = sp.heal and sp.heal.GetFrameLevel and sp.heal:GetFrameLevel()
    if type(lvl) == "number" then f:SetFrameLevel(lvl + 9) end        -- over the name (+5) and the attention outlines (+8)
    return f
end

--- Light one box: "red" or "amber", the icon (a file id, may be nil), for `hold` seconds.
function BW.Show(sp, which, icon, hold)
    local f = BW.Light(sp)
    if not f then return nil end
    local c = (which == "red") and BW.RED or BW.AMBER
    for _, e in ipairs(f.edges) do e:SetVertexColor(c[1], c[2], c[3], c[4]) end
    local h = sp.deckPlate.GetHeight and sp.deckPlate:GetHeight()
    if type(h) ~= "number" or h <= 0 then h = BW.ICON_MAX end
    local s = math.max(BW.ICON_MIN, math.min(BW.ICON_MAX, math.floor(h * 0.6)))
    f.icon:SetSize(s, s)
    local okT = icon ~= nil and pcall(f.icon.SetTexture, f.icon, icon)
    if okT then f.icon:Show() else f.icon:Hide() end
    f.which = which
    f.untilAt = now() + hold
    f:SetAlpha(1)
    f:Show()
    BW.lit = BW.lit or {}
    BW.lit[sp] = true
    BW.Tick(true)
    return f
end

function BW.Clear(sp)
    local f = sp and sp.bwLight
    if f then f:Hide() f.untilAt = nil f.which = nil end
    if BW.lit then BW.lit[sp] = nil end
end
function BW.ClearAll()
    for sp in pairs(BW.lit or {}) do BW.Clear(sp) end
    BW.lit = {}
    BW.Tick(false)
end

--- The pulse and the end of each light: one OnUpdate, only while a box is lit.
BW.ticker = CreateFrame("Frame")
function BW.Step()
    local t, any = now(), false
    for sp in pairs(BW.lit or {}) do
        local f = sp.bwLight
        if not f or not f.untilAt or t >= f.untilAt or not (sp.deckPlate and sp.deckPlate:IsShown()) then
            BW.Clear(sp)
        else
            any = true
            local phase = (t % BW.PULSE) / BW.PULSE                 -- 0..1
            local up = phase < 0.5 and phase * 2 or (1 - phase) * 2 -- 0..1..0
            f:SetAlpha(BW.LOW + (1 - BW.LOW) * up)
        end
    end
    if not any then BW.Tick(false) end
end
function BW.Tick(on)
    if on and not BW.ticking then
        BW.ticker:SetScript("OnUpdate", BW.Step)
        BW.ticking = true
    elseif not on and BW.ticking then
        BW.ticker:SetScript("OnUpdate", nil)
        BW.ticking = false
    end
end

-- ------------------------------------------------------------------ the warning

--- What one warning brought, for the log: each known field "p" plain, "s" secret, "-" missing.
function BW.Shape(info)
    local parts = {}
    for _, k in ipairs(BW.FIELDS) do
        local v, hidden = field(info, k)
        parts[#parts + 1] = k .. "=" .. (hidden and "s" or (v ~= nil and "p" or "-"))
    end
    return table.concat(parts, " ")
end
function BW.Log(entry)
    local d = db()
    local log = type(d.bwLog) == "table" and d.bwLog or {}
    table.insert(log, 1, entry)
    while #log > BW.LOG_KEEP do table.remove(log) end
    d.bwLog = log
    return entry
end

--- The game's warning (ENCOUNTER_WARNING's table). Lights the named box; answers the box and the road.
function BW.OnWarning(info, test)
    if not (BW.On() or test) then return nil end
    if type(info) ~= "table" then
        if not test then BW.Log({ at = time and time() or 0, how = secret(info) and "info secret" or "no table" }) end
        return nil, "no table"
    end
    local show = field(info, "shouldShowWarning")
    local sp, how = BW.Find(info)
    local sev = field(info, "severity")
    local spell = field(info, "spellID") or field(info, "tooltipSpellID")
    if not test then
        BW.Log({ at = time and time() or 0, how = how, sev = type(sev) == "number" and sev or nil,
                 spell = type(spell) == "number" and spell or nil, shape = BW.Shape(info), skipped = show == false or nil })
    end
    if show == false or not sp then return nil, how end
    local dur = field(info, "duration")
    local hold = (type(dur) == "number" and dur > 0) and dur or BW.HOLD_MIN
    hold = math.max(BW.HOLD_MIN, math.min(BW.HOLD_MAX, hold))
    local okI, icon = pcall(function() return info.iconFileID end)  -- a secret icon is still handed to the texture
    BW.Show(sp, sev == 2 and "red" or "amber", okI and icon or nil, hold)
    return sp, how
end

--- /bish bosswarn test: your own box (else the first box), critical, five seconds.
function BW.Test()
    local guid = UnitGUID and UnitGUID("player")
    local info = { targetGUID = guid, targetName = UnitName and UnitName("player"), severity = 2, duration = 5,
                   iconFileID = 135808, text = "Test warning on %2$s" }
    local sp, how = BW.OnWarning(info, true)
    if not sp then
        local first = boxes()[1]
        if first and BW.Show(first, "red", 135808, 5) then sp, how = first, "first box" end
    end
    return sp, how
end

--- The switch: listen, or stop and put every light out.
BW.ev = CreateFrame("Frame")
function BW.Arm()
    local on = BW.On()
    if on and not BW.armed then
        BW.armed = pcall(BW.ev.RegisterEvent, BW.ev, "ENCOUNTER_WARNING") and true or false
    elseif not on and BW.armed then
        BW.ev:UnregisterEvent("ENCOUNTER_WARNING")
        BW.armed = false
        BW.ClearAll()
    end
    return BW.armed == true
end
BW.ev:SetScript("OnEvent", function(_, e, info)
    if e == "ENCOUNTER_WARNING" then
        local ok, err = pcall(BW.OnWarning, info)
        if not ok then BW.err = err end
    elseif e == "PLAYER_LOGIN" or e == "PLAYER_ENTERING_WORLD" then
        BW.Arm()
    end
end)
pcall(BW.ev.RegisterEvent, BW.ev, "PLAYER_LOGIN")
pcall(BW.ev.RegisterEvent, BW.ev, "PLAYER_ENTERING_WORLD")

-- a switch flipped (RD.SetSw / a preset / RESET go through RD.SwApply), or the deck look changed: listen, or stop
if RD.SwApply then
    local swApply = RD.SwApply
    function RD.SwApply(...)
        local r = swApply(...)
        BW.Arm()
        return r
    end
end
-- the deck emptied (a layout, the look changed): the lights go with their boxes
if RD.DeckClear then
    local deckClear = RD.DeckClear
    function RD.DeckClear(...)
        local r = deckClear(...)
        BW.ClearAll()
        BW.Arm()
        return r
    end
end
