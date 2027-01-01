--[[ BiSHealing :: Whom.lua (NS.WH) - WHO EVERYBODY IS ON, in a battleground (29 Dec 2026).

  Classic has had it since 1.0 (the target cell beside each person, gold on the enemy most of the team is on); the deck did not,
  and classic cannot go before it does. Arn's picks of https://claude.ai/artifact/QeovWMaP3mXxNA3ZeQMpkb: both looks, the red
  number, battlegrounds only - "all these are toggable", so each is a switch:

    foerow   the enemy a teammate is on, in the row under their health: class colour, name, health. It lies over their mana and
             leaves it alone while they are on nobody we can fight. The interrupt and the cures light up over it as always.
    foetop   one line between your mana and the boxes: the enemy most of the team is on, its health, how many are on it. The
             strip moves up for it; the boxes never do.
    foejump  a red number at the left of a health: so many enemies are on them. Counted off the enemy name plates in sight.
    foeall   the same in dungeons and raids (off).

  WHAT WE MAY KNOW: health, name and "can I fight it" are handed to the game's own bars and labels, hidden or not. The gold and
  both counts need plain ids (UnitGUID): hidden ones are not counted, and nothing is guessed. ASK "HIDDEN?" FIRST, everywhere.
  Plain frames only, built at the layout; nothing of it runs outside its places. ]]
local _, NS = ...
local WH = {}
NS.WH = WH
local RD, RU, EN, FG = NS.RD, NS.RU, NS.EN, NS.FG

WH.EVERY = 0.5
WH.MANY = 2                                              -- from so many on
WH.ALARM = 2
WH.BACK = { 0.125, 0.075, 0.060 }                        -- art
WH.FILL = { 0.486, 0.149, 0.125 }                        -- art
WH.GOLD = { 1.00, 0.84, 0.04 }                           -- art
WH.RED = { 1.00, 0.25, 0.22 }                            -- art
WH.WHITE = { 1, 1, 1 }

local function hidden(v) return NS.Secret and NS.Secret(v) or false end
local function plain(v) if hidden(v) or v == nil then return nil end return v end
local function fight() return InCombatLockdown and InCombatLockdown() and true or false end

-- ------------------------------------------------------------------ the switches
local at
for i, s in ipairs(RD.SW) do if s.key == "pvpmvp" then at = i end end
for i, s in ipairs({
    { key = "foerow", name = "Their target under them", tip = "In a battleground: the enemy each teammate is on, in the row under their health. Off: their mana stays there." },
    { key = "foetop", name = "Most of us are on", tip = "In a battleground: one line over the boxes with the enemy most of your team is on, and how many." },
    { key = "foejump", name = "Enemies on a friend", tip = "In a battleground: a red number on a friend two or more enemies are on. It counts the enemy name plates you see." },
    { key = "foeall", name = "In dungeons too", off = true, tip = "All three in dungeons and raids as well." },
}) do
    s.group, s.layout = "PVP", true
    table.insert(RD.SW, (at or #RD.SW) + i, s)
end
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.foeall = true
local MINE = { foerow = true, foetop = true, foejump = true, foeall = true }
local listed = RD.SwInList
function RD.SwInList(s) if MINE[s.key] and RU.old then return false end return listed(s) end                  -- (the new deck's)

--- Is this a place for it? Nothing below runs where it says no.
function WH.Here()
    if not (RU.On() and RD.On and RD.On()) then return false end
    if not (RD.Sw("foerow") or RD.Sw("foetop") or RD.Sw("foejump")) then return false end
    local ok, _, kind = pcall(IsInInstance)
    kind = ok and plain(kind) or nil
    if kind == "pvp" or kind == "arena" then return true end
    return RD.Sw("foeall") and (kind == "party" or kind == "raid") or false
end
function WH.Want(key) return WH.on and RD.Sw(key) and true or false end

-- ------------------------------------------------------------------ what we ask (the studio puts its own people in here)

--- Can I fight it (yes, no, or hidden) and its id.
function WH.Foe(tok)
    local ok, foe = pcall(UnitCanAttack, "player", tok)
    if not ok then return false end
    if not hidden(foe) and foe ~= true then return false end
    local okG, id = pcall(UnitGUID, tok)
    return foe, okG and plain(id) or nil
end
function WH.Name(tok)
    local ok, name = pcall(UnitName, tok)
    local okC, _, cls = pcall(UnitClass, tok)
    return ok and name or nil, okC and plain(cls) or nil
end
--- Its health, straight into a bar. `same` = still the one it showed: how much they have at most is known.
function WH.Fill(bar, tok, same)
    if not same then
        local okM, max = pcall(UnitHealthMax, tok)
        if okM then pcall(bar.SetMinMaxValues, bar, 0, max) end
    end
    local okH, now = pcall(UnitHealth, tok)
    if okH then pcall(bar.SetValue, bar, now) end
end
--- Who an enemy's name plate is on, by id. nil = no enemy, nobody, or hidden.
function WH.PlateOn(plate)
    local ok, foe = pcall(UnitCanAttack, "player", plate)
    if not ok or hidden(foe) or foe ~= true then return nil end
    local okG, id = pcall(UnitGUID, plate .. "target")
    return okG and plain(id) or nil
end
--- Dead: whatever they had targeted, they are on nobody. (Hidden = we say alive.)
function WH.Dead(unit)
    local ok, dead = pcall(UnitIsDeadOrGhost, unit)
    return ok and plain(dead) == true
end
function WH.Id(unit)
    local ok, id = pcall(UnitGUID, unit)
    return ok and plain(id) or nil
end

-- ------------------------------------------------------------------ the parts (built and laid with the deck, out of a fight)

local function rim(host, c, px)
    local out = {}
    for i, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = host:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(c[1], c[2], c[3], 1)
        t:SetPoint(e[1]) t:SetPoint(e[2])
        out[i] = t
    end
    out.size = function(w) for i, t in ipairs(out) do if i <= 2 then t:SetHeight(w) else t:SetWidth(w) end end end
    out.show = function(on) for _, t in ipairs(out) do t:SetShown(on) end end
    out.size(px or 1)
    return out
end

--- One bar with a class chip, a name that is cut clean at its end, and a gold rim: a teammate's row and the line on top.
function WH.Bar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:EnableMouse(false)
    b:SetStatusBarTexture(EN.TEX)
    b:SetStatusBarColor(WH.FILL[1], WH.FILL[2], WH.FILL[3], 1)
    b:SetMinMaxValues(0, 1)
    b:SetValue(0)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    RU.Fill(b.bg, WH.BACK)
    b.clip = CreateFrame("Frame", nil, b)                -- (a hidden name cannot be cut by us: it runs on and ends here)
    b.clip:EnableMouse(false)
    if b.clip.SetClipsChildren then b.clip:SetClipsChildren(true) end
    b.name = b.clip:CreateFontString(nil, "OVERLAY")
    b.name:SetFont(RU.FONT, 11, "")
    if b.name.SetWordWrap then b.name:SetWordWrap(false) end
    b.name:SetJustifyH("LEFT")
    b.chip = b.clip:CreateTexture(nil, "ARTWORK")
    b.rim = rim(b, WH.GOLD)
    b.rim.show(false)
    b:Hide()
    return b
end
--- Its letters and places for a bar `w` x `h` screen pixels, `keep` of them at the right end for somebody else.
function WH.Dress(b, M, w, h, keep)
    local u, px = M.u, math.min(M.name, h - 2)
    local cw, ch = math.max(3, math.floor(h * 0.28)), math.max(5, h - 5)
    b.chip:ClearAllPoints()
    b.chip:SetPoint("LEFT", b, "LEFT", 4 * u, 0)
    b.chip:SetSize(cw * u, ch * u)
    RU.Letters(b.name, M, px)
    b.room = math.max(0, w - (4 + cw + 4) - 4 - (keep or 0)) * u
    b.x0, b.x1 = 5 * u, (4 + cw + 4) * u
    b.clip:ClearAllPoints()
    b.clip:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    b.clip:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -(3 + (keep or 0)) * u, 0)
    b.rim.size(u)                                        -- (one pixel: a thick edge on the deck says "look here")
    b.said = nil
end
--- Name and class on it. The same person again: nothing to do.
function WH.Say(b, tok, id)
    if id and b.said == id then return false end
    b.said = id
    local name, cls = WH.Name(tok)
    local c = cls and FG.CLASS_COLOR and FG.CLASS_COLOR[cls]
    b.chip:SetShown(c ~= nil and c ~= false)
    if c then b.chip:SetColorTexture(c[1], c[2], c[3], 1) end
    b.name:ClearAllPoints()
    b.name:SetPoint("LEFT", b, "LEFT", c and b.x1 or b.x0, 0)
    if not hidden(name) and type(name) ~= "string" then name = "" end
    RU.Cut(b.name, name, b.room)
    return true
end
function WH.Gild(b, on)
    on = on and true or false
    if b.gold == on then return end
    b.gold = on
    b.rim.show(on)
    local c = on and WH.GOLD or WH.WHITE
    b.name:SetTextColor(c[1], c[2], c[3], 1)
end

--- One of us on a box of the new deck: no pet, not the target pair. (A unit's word is looked at once.)
local pets = {}
local function crew(sp)
    local u = sp.ru and not sp.pair and sp.tok and sp.unit
    if not u then return false end
    if pets[u] == nil then pets[u] = u:find("pet", 1, true) ~= nil end
    return not pets[u]
end

--- One box, from the ruler's own hand.
function WH.Lay(sp, M)
    if fight() then return end
    sp.whoId, sp.foeId = nil, nil
    if not (WH.Here() and sp.ru) then WH.Drop(sp) return end
    if EN.HasFoot(sp) then
        local b = sp.foeBar
        if not b then b = WH.Bar(sp.foot) sp.foeBar = b end
        b:ClearAllPoints()
        b:SetAllPoints(sp.foot)
        local lvl = sp.foot:GetFrameLevel()
        if type(lvl) == "number" then b:SetFrameLevel(lvl + 1) b.clip:SetFrameLevel(lvl + 2) end
        local row = sp.ru.row
        if row then WH.Dress(b, M, row[3] - row[1], M.foot) end
        b:Hide()
    end
    local n = sp.jumpTag
    if not n then
        n = CreateFrame("Frame", nil, sp.deckPlate)
        n:EnableMouse(false)
        n.bg = n:CreateTexture(nil, "BACKGROUND")
        n.bg:SetAllPoints(n)
        RU.Fill(n.bg, WH.RED)
        n.num = n:CreateFontString(nil, "OVERLAY")
        n.num:SetTextColor(1, 1, 1, 1)
        n.num:SetPoint("RIGHT", n, "RIGHT", 0, 0)
        n.arrow = {}                                     -- a small arrow down: they come at this one (drawn, no font has it for sure)
        for i = 1, 4 do n.arrow[i] = n:CreateTexture(nil, "ARTWORK") n.arrow[i]:SetColorTexture(1, 1, 1, 1) end
        sp.jumpTag = n
    end
    local px, u = RU.LEAST, M.u
    RU.Letters(n.num, M, px)
    n.num:ClearAllPoints()
    n.num:SetPoint("RIGHT", n, "RIGHT", -4 * u, 0)
    for i, t in ipairs(n.arrow) do
        t:ClearAllPoints()
        t:SetPoint("TOP", n, "LEFT", 8 * u, (3 - i) * u)
        t:SetSize((9 - 2 * i) * u, u)
    end
    n.w1, n.w2 = (14 + math.ceil(px * 0.55) + 4) * u, (14 + math.ceil(px * 1.1) + 4) * u
    n:SetSize(n.w1, (px + 3) * u)
    local lvl = sp.heal:GetFrameLevel()
    if type(lvl) == "number" then n:SetFrameLevel(lvl + 7) end
    n:Hide()
    sp.jumpN = nil
end
function WH.Drop(sp)
    if sp.foeBar then sp.foeBar:Hide() end
    if sp.jumpTag then sp.jumpTag:Hide() end
    sp.foeId, sp.jumpN = nil, nil
end
local lay = RU.Lay
function RU.Lay(sp, M, ...) local c = lay(sp, M, ...) WH.Lay(sp, M) return c end
local drop = RU.Drop
function RU.Drop(sp, ...) WH.Drop(sp) return drop(sp, ...) end

--- The number takes the left of the health: what else stands there (the cue, our MVP) starts after it.
local spot = RU.At
function RU.At(sp, dead)
    local a = spot(sp, dead)
    local n = a and sp.jumpN and sp.jumpTag
    if not n then return a end
    a.jump = a.x
    if dead then return a end
    local w = (sp.jumpN > 9 and n.w2 or n.w1) + 2 * a.m.u
    a.x, a.room = a.x + w, math.max(0, a.room - w)
    return a
end

-- ------------------------------------------------------------------ the line on top

--- How much the strip gives up for it, in screen pixels.
function WH.High(M) return M.name + 7, M.gap end
local stripAt = RU.StripAt
function RU.StripAt(M)
    local l, t, r, b, h = stripAt(M)
    if not (l and WH.stands) then return l, t, r, b, h end
    local high, gap = WH.High(M)
    return l, t - high - gap, r, b - high - gap, h
end
function WH.LayLine()
    local M, b = RU.sizes, WH.line
    if fight() then return end
    if not (WH.stands and M and RU.at) then if b then b:Hide() end return end
    if not b then
        b = WH.Bar(RD.conLayer or RD.frame)
        b.n = b:CreateFontString(nil, "OVERLAY")
        b.n:SetTextColor(WH.GOLD[1], WH.GOLD[2], WH.GOLD[3], 1)
        WH.line = b
    end
    local l, _, r, foot = stripAt(M)
    local high = WH.High(M)
    RU.Put(b, M, l, foot - high, r, foot)
    local lvl = (RD.conLayer or RD.frame):GetFrameLevel()
    if type(lvl) == "number" then b:SetFrameLevel(lvl + 2) b.clip:SetFrameLevel(lvl + 3) end
    RU.Letters(b.n, M, M.name)
    b.n:ClearAllPoints()
    b.n:SetPoint("RIGHT", b, "RIGHT", -6 * M.u, 0)
    WH.Dress(b, M, r - l, high, math.ceil(M.name * 3.4))
    b:Show()
    WH.PaintLine()
end
local strip, away = RU.Strip, RU.StripOff
function RU.Strip(...)
    WH.stands = WH.Here() and RD.Sw("foetop") and true or false      -- (first: the strip asks where it stands)
    local r = strip(...)
    WH.LayLine()
    return r
end
function RU.StripOff(...) WH.stands = false if WH.line then WH.line:Hide() end return away(...) end

function WH.PaintLine()
    local b = WH.line
    if not (b and WH.stands) then return false end
    local id, tok = WH.best, WH.via
    if id and tok then
        WH.Fill(b, tok, not WH.Say(b, tok, id))
        b.n:SetText(WH.count .. " on it")
        WH.Gild(b, true)
        b.idle = nil
        return true
    end
    -- nobody - said only when we can know it: where the ids are hidden the line stays empty
    local word = WH.blind and "" or "Your team is spread out"
    if b.idle ~= word then
        b.idle, b.said = word, nil
        b:SetMinMaxValues(0, 1) b:SetValue(0)
        b.chip:Hide()
        b.name:ClearAllPoints()
        b.name:SetPoint("LEFT", b, "LEFT", b.x0, 0)
        b.name:SetText(word)
        b.n:SetText("")
        WH.Gild(b, false)
        b.name:SetTextColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], 1)
    end
    return false
end

-- ------------------------------------------------------------------ the looks

--- One teammate's row. Keeps their enemy's id for the count.
function WH.Row(sp)
    local b = sp.foeBar
    if not crew(sp) then sp.foeId = nil if b then b:Hide() end return end
    local foe, id = false, nil
    if not WH.Dead(sp.unit) then foe, id = WH.Foe(sp.tok) end
    local veiled = hidden(foe)
    sp.foeId = id
    if veiled or foe == true and not id then WH.sawVeil = true end
    if not b then return end
    if not (WH.Want("foerow") and EN.HasFoot(sp)) or not veiled and foe ~= true then b:Hide() return end
    WH.Fill(b, sp.tok, not WH.Say(b, sp.tok, id))
    if veiled then b.veil = true if b.SetAlphaFromBoolean then pcall(b.SetAlphaFromBoolean, b, foe, 1, 0) end
    elseif b.veil then b.veil = nil b:SetAlpha(1) end
    if not b:IsShown() then b:Show() end
end
--- The enemy more of us are on than any other (two at least; a tie is nobody).
function WH.Count()
    local n, best, top, tie, via = {}, nil, WH.MANY - 1, false, {}
    for _, sp in ipairs(RD.spokes or {}) do
        local id = crew(sp) and sp.foeId
        if id then
            n[id] = (n[id] or 0) + 1
            via[id] = via[id] or sp.tok
            if n[id] > top then best, top, tie = id, n[id], false elseif n[id] == top and id ~= best and top >= WH.MANY then tie = true end
        end
    end
    if tie then best = nil end
    WH.best, WH.count, WH.via = best, best and top or 0, best and via[best] or nil
    for _, sp in ipairs(RD.spokes or {}) do
        if sp.foeBar then WH.Gild(sp.foeBar, best ~= nil and sp.foeId == best) end
    end
    return best, WH.count
end
--- How many enemies in sight are on each of us, by id.
function WH.Hits()
    local n = {}
    for plate in pairs(WH.plates or {}) do
        local id = WH.PlateOn(plate)
        if id then n[id] = (n[id] or 0) + 1 end
    end
    return n
end
function WH.Jump(sp, n)
    local t = sp.jumpTag
    n = t and n and n >= WH.ALARM and math.min(n, 99) or nil
    if sp.jumpN == n then return false end
    local was = sp.jumpN
    sp.jumpN = n
    if t and not n then t:Hide() end
    if n then
        local a = RU.At(sp)
        t.num:SetText(tostring(n))
        t:SetWidth(n > 9 and t.w2 or t.w1)
        t:ClearAllPoints()
        t:SetPoint("LEFT", sp.en and sp.en.bar or sp.heal, "LEFT", a and a.jump or 0, a and a.y or 0)
        t:Show()
    end
    -- the cue's word makes room, or takes it back
    if sp.cue and (was == nil or n == nil or (was > 9) ~= (n > 9)) then if sp.cue.on then RD.CueShow(sp, true) else RD.CueSpot(sp) end end
    return true
end
function WH.Jumps()
    local hits = WH.Want("foejump") and WH.Hits() or nil
    local any = hits and next(hits) ~= nil
    for _, sp in ipairs(RD.spokes or {}) do
        local n
        if any and crew(sp) then
            if not sp.whoId then sp.whoId = WH.Id(sp.unit) end
            n = sp.whoId and hits[sp.whoId]
        end
        if n and WH.Dead(sp.unit) then n = nil end
        if n or sp.jumpN then WH.Jump(sp, n) end
    end
end
function WH.Look()
    if not WH.on then return false end
    WH.sawVeil = false
    for _, sp in ipairs(RD.spokes or {}) do WH.Row(sp) end
    WH.blind = WH.sawVeil
    WH.Count()
    WH.PaintLine()
    WH.Jumps()
    return true
end

-- ------------------------------------------------------------------ on and off

local ev = CreateFrame("Frame")
WH.ev = ev
local LIVE = { "UNIT_TARGET", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED" }
--- The deck laid out once more; in a fight when it is over.
function WH.Again()
    if not (RD.frame and RD.Active and RD.Active()) then return end
    if fight() or RD.inFight then RD.pending = true else RD.Arm() end
end
--- Turned on or off by the place and the switches. The line wants its room: the deck lays itself out again (after the fight).
function WH.Arm()
    local on = WH.Here()
    if on ~= (WH.on or false) then
        WH.on = on
        for _, e in ipairs(LIVE) do if on then pcall(ev.RegisterEvent, ev, e) else pcall(ev.UnregisterEvent, ev, e) end end
        WH.plates = {}
        if on then
            for i = 1, 40 do local ok, there = pcall(UnitExists, "nameplate" .. i) if ok and plain(there) == true then WH.plates["nameplate" .. i] = true end end
            if not WH.ticker and C_Timer and C_Timer.NewTicker then WH.ticker = C_Timer.NewTicker(WH.EVERY, WH.Look) end
        else
            if WH.ticker then WH.ticker:Cancel() WH.ticker = nil end
            for _, sp in ipairs(RD.spokes or {}) do WH.Drop(sp) end
            WH.best, WH.via, WH.count = nil, nil, 0
        end
        WH.Again()
    elseif on and (RD.Sw("foetop") and true or false) ~= (WH.stands or false) then WH.Again() end
    if on then WH.Look() end
    return on
end
ev:SetScript("OnEvent", function(_, e, unit)
    if e == "UNIT_TARGET" then
        local u = plain(unit)
        for _, sp in ipairs(RD.spokes or {}) do
            if u and sp.unit == u then WH.Row(sp) WH.Count() WH.PaintLine() return end
        end
    elseif e == "PLAYER_TARGET_CHANGED" then WH.Look()
    elseif e == "GROUP_ROSTER_UPDATE" then
        for _, sp in ipairs(RD.spokes or {}) do sp.whoId = nil end                 -- (a place may hold somebody else now)
    elseif e == "NAME_PLATE_UNIT_ADDED" then local u = plain(unit) if u and WH.plates then WH.plates[u] = true end
    elseif e == "NAME_PLATE_UNIT_REMOVED" then local u = plain(unit) if u and WH.plates then WH.plates[u] = nil end
    else WH.Arm() end
end)
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
-- the other look, or the deck put away and back: on and off with it
local look = RD.Apply
function RD.Apply(...) local r = look(...) WH.Arm() return r end
local apply = RD.SwApply
function RD.SwApply(...) local r = apply(...) WH.Arm() return r end
