--[[ A DECK YOU CAN PRESS (29 Dec 2026, Arn, the mini action bars felt good live: "im curious how it would feel if we give everthing a
  tactile feel from top to bottom"; his picks on https://claude.ai/artifact/QMhwMSfk4GtYkxrAHXpbJC, each its own switch).

  ONE RULE: WHAT IS RAISED YOU CAN PRESS, WHAT IS SUNK IN ONLY TELLS YOU SOMETHING.
    keys     the button on top, the mini action bars (RU.Key, Bars.lua), the health boxes; the interrupt and the cures when they come up
    grooves  your mana, the row under each health

  - A pressed health box NEVER goes darker and its bar never moves: that would read as lost health. Only its lines swap.
  - Nothing of a secure button moves: plain frames of ours over it, built out of a fight. No timer, no OnUpdate anywhere here.
  - THE BUMP: a pale rim round the box your heal landed on. Whom a cast is for is settled when it is SENT (the game names them, else the
    box you pressed, else the one under the mouse) and kept by the cast's own id; Chain Heal bumps the boxes its path found, in turn.
    A hidden id or a spell that is no heal of ours: no bump, never a guess. ]]
local ADDON, NS = ...
local PS, RD, RU = {}, NS.RD, NS.RU
NS.PS = PS

local at
for i, s in ipairs(RD.SW) do if s.key == "press" then at = i end end
for i, s in ipairs({
    { key = "pressbox", name = "People press in", tip = "The health boxes feel like keys: a raised edge that swaps when you press. They never go darker." },
    { key = "pressrow", name = "Interrupt and cleanse stand out", tip = "When there is something to press, it comes up out of the row under the health as a key." },
    { key = "groove", name = "Bars are sunk in", tip = "Your mana and the row under each health lie a little deeper: they only tell you something." },
    { key = "bump", name = "Bump when your heal lands", tip = "A short pale rim round the box your heal landed on; Chain Heal shows each one it found." },
    { key = "clicksound", name = "Soft click sound", off = true, tip = "A soft click at every press of the deck." },
}) do
    s.group, s.layout = "LOOK", true
    table.insert(RD.SW, (at or #RD.SW - i + 1) + i, s)
end
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.clicksound = true

local function fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function plain(v) if NS.Plain then return NS.Plain(v) end return v end

-- ------------------------------------------------------------------ the keys

PS.BOX = { sw = "pressbox", up = 7, bare = true, flash = 0.18 }     -- a health box: lines only, a faint flash
PS.TOP = { sw = "press", up = 14 }                                  -- the button on top: over its bar, its word and its charge (TopRow.lua)
PS.SMALL = { sw = "press", up = 3 }
PS.SOUND = 1115                                                     -- the game's own small button click

function PS.Click()
    if not (RD.Sw("clicksound") and PlaySound) then return false end
    return (pcall(PlaySound, PS.SOUND, "SFX"))
end

--- A key in the row: the lines on `host`'s own face (the interrupt's lit part, a cure's marker), one pixel in from its coloured rim. The
--- game shows and hides the face, so they come up with it. Weak: a face that goes takes them along.
--- `once` = the host is the game's own aura button (a cure's marker): it may only be touched while it is handed over (29 Dec 2026, live, 25
--- times in an evening: "Attempt to access forbidden object"). So nothing here ever comes back to it: another switch = another marker
--- (its key in RU.CureMark carries PS.Sig), and pressed in is drawn on a frame of ours over it (PS.Dip).
PS.SIDES = { "top", "left", "low", "right" }
PS.rims = setmetatable({}, { __mode = "k" })
function PS.Rim(host, M, once)
    local r = host.psRim
    if not r then
        r = {}
        host.psRim = r
        if not once then PS.rims[host] = r end
    end
    RU.KeyLines(r, M, 1, host)
    PS.RimShow(r)
    return r
end
function PS.RimShow(r)
    local on = RD.Sw("pressrow") and true or false
    RU.KeyLook(r)
    for _, side in ipairs(PS.SIDES) do r[side]:SetShown(on) end
end
function PS.RimPress(host, down)
    local r = host and host.psRim
    if not (r and RD.Sw("pressrow")) or (r.down or false) == (down or false) then return false end
    r.down = down or nil
    RU.KeyLook(r)
    if down then PS.Click() end
    return true
end
--- What the look of a rim hangs on.
function PS.Sig() return (RD.Sw("pressrow") and "on" or "off") .. (NS.YO and NS.YO.Get("depth") or "") end
--- A cure's key goes in: the pressed lines on a plain frame of ours over the marker, there only while the button is held.
function PS.Dip(q, M)
    local d, want = q.psDip, q.want
    if not d then
        if fight() or not (q.box and want) then return nil end
        d = CreateFrame("Frame", nil, q.box)
        if d.EnableMouse then d:EnableMouse(false) end
        d.rim = { down = true }
        d:Hide()
        q.psDip = d
        q.box:HookScript("OnMouseDown", function()
            if not (RD.Sw("pressrow") and RU.On() and q.want) or d:IsShown() then return end
            d:Show()
            PS.Click()
        end)
        q.box:HookScript("OnMouseUp", function() d:Hide() end)
        q.box:HookScript("OnHide", function() d:Hide() end)
    end
    if not want then return d end
    d:ClearAllPoints()
    d:SetPoint("CENTER", q.box, "CENTER", want.off, 0)
    d:SetSize(want.w * M.u, M.foot * M.u)
    if q.box.GetFrameLevel then d:SetFrameLevel(q.box:GetFrameLevel() + PS.OVER) end
    RU.KeyLines(d.rim, M, 1, d)
    RU.KeyLook(d.rim)
    return d
end
PS.OVER = 12                                                        -- layers over the button: above the game's marker and its letters
--- The secure button that takes the click tells the face under it.
local function hear(b, face)
    if not b or b.psHears then return end
    b.psHears = true
    b:HookScript("OnMouseDown", function() PS.RimPress(face(), true) end)
    b:HookScript("OnMouseUp", function() PS.RimPress(face(), false) end)
    b:HookScript("OnHide", function() PS.RimPress(face(), false) end)
end

-- ------------------------------------------------------------------ the grooves

--- A bar that lies deep: dark along its top and left, a pale line along its bottom. A frame of ours over `host`, so what the row shows
--- (an enemy, RNG, a cast) lies in the same groove; the keys that come up stand over it. Out of a fight the first time.
function PS.Groove(host, M, up, show, right)
    local g = host.psGroove
    if not (show and RD.Sw("groove")) then
        if g then g:Hide() end
        return nil
    end
    if not g then
        if fight() then return nil end
        g = CreateFrame("Frame", nil, host)
        if g.EnableMouse then g:EnableMouse(false) end
        for _, side in ipairs({ "top", "left", "low" }) do g[side] = g:CreateTexture(nil, "OVERLAY") end
        RU.Fill(g.top, RU.GROUND, 0.6)
        RU.Fill(g.left, RU.GROUND, 0.45)
        RU.Fill(g.low, RU.INK, 0.14)
        host.psGroove = g
    end
    local a, z = RU.KeyDepth()
    local u = M.u
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    g:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -(right or 0) * u, 0)
    if host.GetFrameLevel then g:SetFrameLevel(host:GetFrameLevel() + up) end
    for _, side in ipairs({ "top", "left", "low" }) do g[side]:ClearAllPoints() end
    g.top:SetPoint("TOPLEFT", g, "TOPLEFT", 0, 0) g.top:SetPoint("TOPRIGHT", g, "TOPRIGHT", 0, 0) g.top:SetHeight(z * u)
    g.low:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", 0, 0) g.low:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", 0, 0) g.low:SetHeight(a * u)
    g.left:SetPoint("TOPLEFT", g, "TOPLEFT", 0, -z * u) g.left:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", 0, a * u) g.left:SetWidth(a * u)
    g:Show()
    return g
end

-- ------------------------------------------------------------------ the bump

PS.BUMP, PS.STEP = 0.24, 0.07                                       -- how long the rim fades; Chain Heal: from one box to the next
PS.ALONE = { ["Riptide"] = true, ["Swiftmend"] = true }             -- heals for one person that the lists of Heals.lua / Cues.lua leave out
PS.MANY = { ["Prayer of Healing"] = true, ["Holy Nova"] = true, ["Tranquility"] = true }
function PS.Heals(name)
    if type(name) ~= "string" or PS.MANY[name] then return false end
    if not PS.book then
        PS.book = {}
        for _, l in pairs(NS.FE and NS.FE.HEALS or {}) do for _, n in ipairs(l) do PS.book[n] = true end end
        for _, l in pairs(NS.CU and NS.CU.HINT or {}) do for _, n in ipairs(l) do PS.book[n] = true end if l.also then PS.book[l.also] = true end end
        for n in pairs(PS.ALONE) do PS.book[n] = true end
    end
    return PS.book[name] == true
end
--- The rim, built with its box (out of a fight), nothing seen until it plays.
function PS.BumpBuild(sp, M)
    local r = sp.psBump
    if not r then
        if fight() then return nil end
        r = CreateFrame("Frame", nil, sp.heal)
        if r.EnableMouse then r:EnableMouse(false) end
        r:SetAlpha(0)
        r.t = {}
        for i = 1, 4 do r.t[i] = r:CreateTexture(nil, "OVERLAY") RU.Fill(r.t[i], RU.INK, 0.85) end
        if r.CreateAnimationGroup then
            local ok, g = pcall(r.CreateAnimationGroup, r)
            if ok and g then
                local a = g:CreateAnimation("Alpha")
                a:SetFromAlpha(1) a:SetToAlpha(0) a:SetDuration(PS.BUMP)
                r.pop = g
            end
        end
        sp.psBump = r
    end
    local e, t, box = M.edge * M.u, r.t, sp.deckPlate or sp.heal
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", box, "TOPLEFT", -e, e)
    r:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", e, -e)
    r:SetFrameLevel(sp.heal:GetFrameLevel() + 8)
    for i = 1, 4 do t[i]:ClearAllPoints() end
    t[1]:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0) t[1]:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0) t[1]:SetHeight(e)
    t[2]:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0) t[2]:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0) t[2]:SetHeight(e)
    t[3]:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -e) t[3]:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, e) t[3]:SetWidth(e)
    t[4]:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -e) t[4]:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, e) t[4]:SetWidth(e)
    return r
end
function PS.Bump(sp)
    local r = sp and sp.ru and sp.psBump
    if not (r and r.pop and RD.Sw("bump")) then return false end
    r.pop:Stop()
    r.pop:Play()
    PS.bumped = (PS.bumped or 0) + 1
    return true
end
--- The box a cast of yours goes to, asked the moment it is sent.
PS.JUST = 0.4                                                       -- a press this fresh is the one that sent it (seconds)
function PS.For(target, now)
    target = plain(target)
    local hit = PS.press and PS.pressAt and now - PS.pressAt <= PS.JUST and PS.press or RD.over or nil
    if type(target) ~= "string" or target == "" then return hit end
    if hit and hit.unit and RD.BoxIsNamed(hit.unit, target) then return hit end
    for _, i in ipairs(RD.conOrder or {}) do
        local s = RD.spokes and RD.spokes[i]
        if s and s.unit and RD.BoxIsNamed(s.unit, target) then return s end
    end
    return nil                                                      -- (somebody without a box)
end
PS.aims = {}
local function nameOf(id)
    id = plain(id)
    if type(id) ~= "number" or not (C_Spell and C_Spell.GetSpellName) then return nil end
    local ok, n = pcall(C_Spell.GetSpellName, id)
    return ok and plain(n) or nil
end
function PS.Sent(target, guid, id, now)
    guid = plain(guid)
    if type(guid) ~= "string" or not (RU.On() and RD.Deck() and (RD.Sw("bump") or RD.Sw("sparkrow"))) then return nil end      -- (the numbers under people ask it too: Sparks.lua)
    local name = nameOf(id)
    if not PS.Heals(name) then return nil end
    local sp = PS.For(target, now)
    if not sp then return nil end
    for g, a in pairs(PS.aims) do if now - a.at > 15 then PS.aims[g] = nil end end      -- (casts that never went off)
    PS.aims[guid] = { sp = sp, unit = sp.unit, name = name, at = now }
    return sp
end
function PS.Landed(guid)
    guid = plain(guid)
    local a = type(guid) == "string" and PS.aims[guid]
    if not a then return false end
    PS.aims[guid] = nil
    if a.sp.unit ~= a.unit then return false end                    -- (somebody else stands there now)
    if a.name == "Chain Heal" and RD.BounceOn() then PS.chain = a.sp return "path" end
    return PS.Bump(a.sp)
end
--- Chain Heal's path (RD.BounceJudge): one after the other. Nothing found: the one it was sent to.
function PS.Path(path)
    local first = PS.chain
    PS.chain = nil
    if not (RU.On() and RD.Sw("bump")) then return 0 end
    if #path == 0 then return PS.Bump(first) and 1 or 0 end
    for i, sp in ipairs(path) do
        if i == 1 or not (C_Timer and C_Timer.After) then PS.Bump(sp) else C_Timer.After((i - 1) * PS.STEP, function() PS.Bump(sp) end) end
    end
    return #path
end
local ev = CreateFrame("Frame")
PS.events = ev
if ev.RegisterUnitEvent then
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SENT", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
end
ev:SetScript("OnEvent", function(_, event, _, a, b, c)
    if event == "UNIT_SPELLCAST_SENT" then PS.Sent(a, b, c, GetTime()) else PS.Landed(a) end
end)

-- ------------------------------------------------------------------ laid with the deck

local lay, drop, strip, flyLay = RU.Lay, RU.Drop, RU.Strip, RD.FlyLay
function RU.Lay(sp, M, ...)
    local c = lay(sp, M, ...)
    RU.Key(sp.heal, M, PS.BOX)
    if not sp.psHears and not fight() then
        sp.psHears = true
        sp.heal:HookScript("PreClick", function() PS.press, PS.pressAt = sp, GetTime() end)      -- (before the cast is sent; PostClick is after)
    end
    if sp.foot then PS.Groove(sp.foot, M, RD.ROW_UP - 1, sp.foot.placed) end
    PS.BumpBuild(sp, M)
    local k = sp.bogey
    if k and k.face and k.face.lit then
        PS.Rim(k.face.lit, M)
        hear(k, function() return k.face.lit end)
    end
    for _, q in ipairs(sp.cures or {}) do PS.Dip(q, M) end
    return c
end
function RU.Drop(sp, ...)
    if sp.ru then
        local k = sp.heal.ruKey
        if k then RU.KeyPress(sp.heal, false) k:Hide() end
        if sp.foot and sp.foot.psGroove then sp.foot.psGroove:Hide() end
    end
    return drop(sp, ...)
end
function RU.Strip(...)
    local r = strip(...)
    local M, s, v = RU.sizes, RU.strip, RD.viewBtn
    if M and s then
        PS.Groove(s, M, 12, s.on, s.sw and s.sw[1] and s.sw[2] - s.sw[1] + M.edge or 0)
        if v then RU.Key(v, M, PS.SMALL) end
    end
    if M and NS.TP.b and NS.TP.stands then RU.Key(NS.TP.b, M, PS.TOP) end
    local sig = PS.Sig()
    if M and sig ~= PS.rimSig then                                                              -- (the interrupts' faces are dressed once: only a changed switch comes back to them)
        PS.rimSig = sig
        for host, rim in pairs(PS.rims) do RU.KeyLines(rim, M, 1, host) PS.RimShow(rim) end
    end
    return r
end
--- What pops out of a totem or a trinket: keys too.
function RD.FlyLay(col, t, n, ...)
    flyLay(col, t, n, ...)
    if RU.On() and RU.sizes then for j = 1, n do RU.Key(col.b[j], RU.sizes, PS.SMALL) end end
end
