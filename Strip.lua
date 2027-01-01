--[[
  BiSHealing / Forever :: Strip.lua - WHAT STANDS ROUND THE BOXES (27 Dec 2026), on the ruler's pixels (Ruler.lua).

  ON TOP, exactly as wide as the boxes: YOUR mana, a notch for each big heal it still holds, the boss's health behind it,
  and at its right end your regen, the party's mana, your Chain Heal jumps and the switches button. YOUR notices stand on
  it too - out of sight, too far, wasted heal, locked out, a sure crit - on solid ground, and the mana steps aside for them.
  Nothing empty waits there any more (the old row of empty boxes between the mana and the people is gone).

  THE HANDLES, right of the boxes, seen while the mouse is near: the corner makes it all bigger or smaller, the bar in the
  middle makes it wider or narrower (more or fewer people in a row). The strip is what you drag it by. In a fight none of
  the three takes the mouse.
]]
local ADDON, NS = ...
NS = NS or {}
local RU, RD, EN = NS.RU, NS.RD, NS.EN
if not (RU and RD and EN) then return end

RU.MANA = { 0.651, 0.275, 0.749 }                  -- art
RU.LOW = { 0.761, 0.227, 0.322 }                   -- art (under RU.LOW_AT of it)
RU.BOSS = { 0.42, 0.13, 0.15 }                     -- art (the boss behind your mana)
RU.LOW_AT = 0.30
RU.STRIP = 17                                      -- its height at 100%
RU.NOTCHES = 14                                    -- more heals than this: the quarters are marked instead
RU.BIG = { SHAMAN = "Chain Heal", PRIEST = "Greater Heal", DRUID = "Healing Touch", PALADIN = "Holy Light" }

local function secret(v) return NS.Secret and NS.Secret(v) or false end
local function plain(v) if v == nil or secret(v) then return nil end return v end
local function combat() return InCombatLockdown and InCombatLockdown() and true or false end

-- ------------------------------------------------------------------ your mana

--- Your mana's colour by how much is left (hidden in a fight: the client picks it off the curve).
function RU.ManaCurve()
    if RU.manaCurve then return RU.manaCurve end
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor) then return nil end
    local ok, c = pcall(C_CurveUtil.CreateColorCurve)
    if not (ok and c and c.AddPoint) then return nil end
    if c.SetType and Enum and Enum.LuaCurveType then pcall(c.SetType, c, Enum.LuaCurveType.Linear) end
    local L, M, x = RU.LOW, RU.MANA, RU.LOW_AT
    pcall(c.AddPoint, c, 0, CreateColor(L[1], L[2], L[3], 1))
    pcall(c.AddPoint, c, x, CreateColor(L[1], L[2], L[3], 1))
    pcall(c.AddPoint, c, x + 0.0001, CreateColor(M[1], M[2], M[3], 1))
    pcall(c.AddPoint, c, 1, CreateColor(M[1], M[2], M[3], 1))
    RU.manaCurve = c
    return c
end

--- Its number and its colour. With every change of your mana (RD.PaintMana), three calls.
function RU.PaintMana()
    local s, g = RU.strip, RD.gauge
    if not (s and s.on and g and UnitPowerPercent) then return false end
    local full = CurveConstants and CurveConstants.ScaleTo100
    if s.pct.on and not (full and pcall(function() s.pct:SetFormattedText("%d%%", UnitPowerPercent("player", 0, true, full)) end)) then
        s.pct:SetText("")
    end
    local curve = RU.ManaCurve()
    local ok, col = false, nil
    if curve then ok, col = pcall(UnitPowerPercent, "player", 0, true, curve) end
    if not (ok and type(col) == "table" and col.GetRGBA and pcall(function() g.mana:SetStatusBarColor(col:GetRGBA()) end)) then
        g.mana:SetStatusBarColor(RU.MANA[1], RU.MANA[2], RU.MANA[3], 1)
    end
    return true
end

--- What you just spent: a second bar under your mana, the same numbers, but the client lets it glide after them (RO.Trail's
--- way with health). Your mana itself says the truth at once. The switch is the health's own.
function RU.ManaTrail()
    local s, g = RU.strip, RD.gauge
    if not (s and s.on and g) then return false end
    local ease = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
    local t = s.trail
    if not (ease and RU.On() and RD.Sw("trail")) then
        if t then t:Hide() end
        s.trailed = nil
        return false
    end
    if not t then
        t = CreateFrame("StatusBar", nil, g)
        t:SetAllPoints(g)
        t:SetStatusBarTexture(EN.TEX)
        local P = NS.RO.PALE
        t:SetStatusBarColor(P[1], P[2], P[3], 1)
        t:SetFrameLevel(g.mana:GetFrameLevel() - 1)      -- over the boss's bar, under your mana
        s.trail = t
    end
    t:Show()
    local okM, mx = pcall(UnitPowerMax, "player", 0)
    local okV, v = pcall(UnitPower, "player", 0)
    if not (okM and okV and pcall(t.SetMinMaxValues, t, 0, mx)) then t:Hide() s.trailed = nil return false end
    local glides = s.trailed
    if not (glides and pcall(t.SetValue, t, v, ease)) and not pcall(t.SetValue, t, v) then t:Hide() s.trailed = nil return false end
    s.trailed = true
    return glides and "glides" or "level"
end

--- How many of your big heals a full bar holds, and how wide one is (a share of it): plain only out of a fight, kept.
function RU.Learn()
    if combat() then return RU.one end
    RU.one = nil
    local ok, cls = false, nil
    if UnitClass then
        local fine, _, token = pcall(NS.UnitClass, "player")
        ok, cls = fine, plain(token)
    end
    local spell = ok and RU.BIG[cls or ""]
    local get = C_Spell and C_Spell.GetSpellPowerCost
    if not (spell and get and UnitPowerMax) then return nil end
    local okC, costs = pcall(get, spell)
    local okM, most = pcall(UnitPowerMax, "player", 0)
    most = okM and plain(most)
    if not (okC and type(costs) == "table" and type(most) == "number" and most > 0) then return nil end
    for _, c in ipairs(costs) do
        local cost = plain(c.cost)
        if plain(c.type) == 0 and type(cost) == "number" and cost > 0 then RU.one = cost / most break end
    end
    return RU.one
end

--- ONE SMOOTH BAR (29 Dec 2026, Arn: "can we not do the mana bar as segments and make it smooth, the animation is better
--- like the health getting hit"): the notches are a switch now, off by default; what you spent stays pale and drains away.
--- The notches: one per big heal, from the empty end; too many of them (or no such heal): the quarters.
function RU.Notch(M, w, h)
    local g, s = RD.gauge, RU.strip
    local one = RU.Learn()
    local n = one and math.floor(1 / one + 0.001) or 0
    local fits = n >= 2 and n <= RU.NOTCHES and one * w >= 6 or false
    if not fits then one, n = 0.25, 3 end
    if not RD.Sw("notches") then fits, n = false, 0 end
    s.notch = s.notch or {}
    local thin = math.max(1, math.floor(M.k + 0.25))
    for i = 1, math.max(n, #s.notch) do
        local t = s.notch[i]
        if not t and i <= n then
            t = g.tickFrame:CreateTexture(nil, "OVERLAY")
            RU.Fill(t, RU.GROUND)
            s.notch[i] = t
        end
        local x = math.floor(i * one * w + 0.5)
        local on = i <= n and x < w - 2
        if on then
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", g, "TOPLEFT", x * M.u, 0)
            t:SetSize(thin * M.u, h * M.u)
        end
        if t then t:SetShown(on) end
    end
    s.heals = fits and n or nil
end

-- ------------------------------------------------------------------ the strip

function RU.StripBuild()
    if RU.strip then return RU.strip end
    local f = RD.frame
    local s = CreateFrame("Frame", nil, f)               -- the strip's place, there with or without your mana in it
    RU.strip = s
    s:SetFrameLevel(f:GetFrameLevel() + 1)
    local r = CreateFrame("Frame", nil, s)               -- your mana and what stands beside it
    r:SetAllPoints(s)
    r:SetFrameLevel(f:GetFrameLevel() + 1)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints(r)
    RU.Fill(r.bg, RU.GROUND)
    s.rail = r
    s.pct = r:CreateFontString(nil, "OVERLAY")
    s.pct:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
    s.regen = r:CreateFontString(nil, "OVERLAY")
    s.regen:SetTextColor(RD.COL.cyan[1], RD.COL.cyan[2], RD.COL.cyan[3], 1)
    local function snap() if RU.On() then RU.Snap() end end
    if f.HookScript then f:HookScript("OnDragStop", snap) end
    if RD.topGrip and RD.topGrip.HookScript then RD.topGrip:HookScript("OnDragStop", snap) end
    return s
end

--- Where it stands now, in screen pixels: l, t, r, b. Right over the boxes (over the lost shield's band, when that shows).
function RU.StripAt(M)
    local a = RU.at
    if not a then return nil end
    local h = math.max(M.tag, math.floor(RU.STRIP * M.k + 0.5))
    local b = a.top - math.floor(RU.TOP * M.k + 0.5)
    return a.l, b - h, a.l + a.w, b, h
end
--- How far it reaches over the window's own top (the screen's edge must not cut it), in units.
function RU.Over()
    local M = RU.sizes
    if not (M and RU.at) then return 0 end
    local _, t = RU.StripAt(M)
    local up = -t * M.u
    if RU.strip and RU.strip.high then up = up + RU.strip.high end
    return math.max(0, up)
end

--- Your mana and the cells beside it, from the right: the switches button's place, jumps, party mana, regen. What does not
--- fit goes, the regen first: your own mana keeps at least a hundred pixels. Out of a fight.
function RU.Strip()
    local g, M = RD.gauge, RU.sizes
    if not (g and M and RU.at) then return false end
    local s = RU.StripBuild()
    local l, t, r, b, h = RU.StripAt(M)
    RU.Put(s, M, l, t, r, b)
    s:Show()
    if EN.rail and EN.rail ~= s.rail then EN.rail:Hide() end
    EN.rail = s.rail
    local on = RD.Sw("fuel") and true or false
    s.on = on
    s.rail:SetShown(on)
    g:SetShown(on)
    for _, x in ipairs({ g.regen, g.hud, g.readout, g.chev }) do x:Hide() end
    for _, x in ipairs(g.ticks or {}) do x:Hide() end
    if not on then
        g.fsr:Hide()
        if EN.manaHost then EN.manaHost:Hide() end
        if EN.jmpHost then EN.jmpHost:Hide() end
        EN.ManaPaint()                                     -- (no bars: the Mana Tide button's glow off with them)
        return true
    end
    local font, u = M.name, M.u
    local gap, at = M.edge, r
    local room = r - l - math.max(100, 5 * font)
    local function cell(w)                                 -- a cell `w` wide at the right end, or nil: no room
        if room < w + gap then return nil end
        room = room - w - gap
        at = at - w
        local x = at
        at = at - gap
        return x, x + w
    end
    local function place(fr, x0, x1, inn)
        fr:ClearAllPoints()
        fr:SetPoint("TOPLEFT", s, "TOPLEFT", (x0 - l) * u, -(inn or 0) * u)
        fr:SetSize((x1 - x0) * u, (h - 2 * (inn or 0)) * u)
        if fr.edges then for _, e in ipairs(fr.edges) do e:Hide() end end
    end
    s.sw = { cell(h) }
    local pctW = math.ceil(font * 2.7)
    s.pct.on = room >= pctW
    if s.pct.on then room = room - pctW end
    local alone = #(RD.units or {}) < 2                     -- nobody to jump to, nobody else's mana: no empty cells
    local j = EN.JmpHost(s.rail)
    if j and alone then j:Hide() elseif j then
        local x0, x1 = cell(math.ceil(font * 4))
        if x0 then
            place(j, x0, x1)
            RU.Letters(j.word, M, RU.LEAST)
            RU.Letters(j.num, M, font)
            j.word:SetTextColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], 1)
        else
            j:Hide()
        end
    end
    local p = EN.ManaHost(s.rail)
    if p and alone then p:Hide() elseif p then
        local x0, x1 = cell(math.floor(EN.GAUGE.mana * M.k + 0.5))
        if x0 then place(p, x0, x1) else p:Hide() end
    end
    local x0, x1 = cell(math.ceil(font * 3))
    s.regen:SetShown(x0 ~= nil)
    g.fsr:SetShown(x0 ~= nil)
    if x0 then
        RU.Letters(s.regen, M, font)
        s.regen:ClearAllPoints()
        s.regen:SetPoint("CENTER", s, "TOPLEFT", ((x0 + x1) / 2 - l) * u, -h / 2 * u)
        g.fsr:ClearAllPoints()
        g.fsr:SetPoint("BOTTOM", s, "BOTTOMLEFT", ((x0 + x1) / 2 - l) * u, 0)
        g.fsr:SetFrameLevel(s.rail:GetFrameLevel() + 3)
    end
    s.pct:SetShown(s.pct.on)
    RU.Letters(s.pct, M, font)
    s.pct:ClearAllPoints()
    s.pct:SetPoint("LEFT", s, "LEFT", 4 * u, 0)
    local from = s.pct.on and l + pctW or l
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", s, "TOPLEFT", (from - l) * u, 0)
    RD.ShapeTape((at - from) * u, h * u)
    RU.Fill(g.track, RU.LOST, 0)
    g.boss:SetStatusBarColor(RU.BOSS[1], RU.BOSS[2], RU.BOSS[3], 1)
    RU.Notch(M, at - from, h)
    EN.ManaLayout()
    RD.PaintMana()
    RD.PaintRegen()
    return true
end

--- Back to the old strip or the radar: what only this one set, put back.
function RU.StripOff()
    local s, g = RU.strip, RD.gauge
    if not (s and s:IsShown()) then return false end
    s:Hide()
    s.on = nil
    if EN.rail == s.rail then EN.rail = nil end
    for _, t in ipairs(s.notch or {}) do t:Hide() end
    for _, x in ipairs(g.ticks or {}) do x:Show() end
    g.track:SetColorTexture(0.02, 0.09, 0.05, 0.9)         -- art (buildGauge's own)
    g.fsr:ClearAllPoints()
    g.fsr:SetPoint("TOP", g.regen, "BOTTOM", 0, -2)
    for _, h in ipairs({ EN.manaHost, EN.jmpHost }) do
        for _, e in ipairs(h and h.edges or {}) do e:Show() end
    end
    if s.trail then s.trail:Hide() end
    s.trailed = nil
    for _, sp in ipairs(RD.spokes or {}) do
        RU.WordsBack(sp)
    end
    if RU.wide then RU.wide:Hide() end
    if RD.grip then
        RD.grip:ClearAllPoints()
        RD.grip:SetPoint("TOPLEFT", RD.hull or RD.frame, "BOTTOMRIGHT", -RD.GRIP_PX + 4, RD.GRIP_PX - 4)
        RD.grip:SetAlpha(1)
    end
    return true
end

-- ------------------------------------------------------------------ your notices, on the strip

--- Solid ground behind a notice's word, `inn` px round it (it goes where the word goes).
local function ground(fr, fs, M, inn)
    local t = fr.ruGround
    if not t then
        t = fr:CreateTexture(nil, "BACKGROUND")
        RU.Fill(t, RU.GROUND)
        fr.ruGround = t
    end
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", fs, "TOPLEFT", -inn * M.u, 2 * M.u)
    t:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", inn * M.u, -2 * M.u)
    t:Show()
    return t
end

--[[ WHAT WENT WRONG STANDS WITH THE PERSON IT IS ABOUT (29 Dec 2026, in a raid, Arn: "ovh is under the bar, los rng are all stacked
  on the left side, lets just use the recource bar for each person range los overheal"). They shared the strip with your mana and
  lay on its number. Now each person's own row under the health says it, at the row's left end, where its number stands:
    LOS, RNG   the whole row red for a moment: the answer to your click on that person, over everything in the row
    OVH        amber on solid ground, over their mana, under a boss's debuff, the interrupt and the cures
  No such row (switched off, a pet), or the switch `alerts` off: on the health, under the name. ]]
function RU.WordRow(sp)
    if not (sp and sp.ru and EN.HasFoot(sp) and RD.Sw("alerts")) then return nil end
    return sp.foot
end
--- Where a notice stands (EN.HeadSpot's answer).
function RU.Spot(kind, sp)
    local s, M = RU.strip or RU.StripBuild(), RU.sizes
    local row = RU.WordRow(sp)
    if row then return "LEFT", row, "LEFT", 0, 0 end
    if sp and sp.ru then
        if kind == "over" then return "LEFT", sp.heal, "LEFT", 2 * M.u, RU.Mid(sp) end
        return "CENTER", sp.heal, "CENTER", 0, RU.Mid(sp)
    end
    if kind == "over" then return "LEFT", s, "CENTER", 0, 0 end
    return "LEFT", s, "LEFT", 0, 0
end
--- The old strip again: both words as they were made (Radar.lua, Overheal.lua).
function RU.WordsBack(sp)
    local los, o, OV = sp.los, sp.over, NS.OV
    local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    if los and los.ruOn then
        local F = NS.FG and NS.FG.FLASH_RED or RD.COL.red
        los.ruOn = nil
        los:SetSize(40, 16)
        los.word:SetFont(font, 14, "THICKOUTLINE")
        los.word:SetTextColor(F[1], F[2], F[3], 1)
        los.word:ClearAllPoints()
        los.word:SetPoint("CENTER", los, "CENTER", 0, 0)
        if los.ruGround then los.ruGround:Hide() end
    end
    if o and OV then
        o.win:SetSize(OV.W, OV.H)
        o.word:SetFont(font, 12, "THICKOUTLINE")
        o.word:SetTextColor(OV.COLOUR[1], OV.COLOUR[2], OV.COLOUR[3], 1)
        o.word:ClearAllPoints()
        o.word:SetPoint("LEFT", o.bar:GetStatusBarTexture(), "RIGHT", 4, 0)
        if o.win.ruGround then o.win.ruGround:Hide() end
    end
end
local function level(sp, up)
    local l = sp.heal.GetFrameLevel and sp.heal:GetFrameLevel()
    return type(l) == "number" and l + up or nil
end

--- The word for a wasted heal, dressed for its place; also the first time somebody needs one (OV.Build, maybe in a fight).
--- AMBER here (29 Dec 2026, Arn: "its the same color as the mana bar"): magenta was picked beside a green mana bar.
function RU.OverWord(sp)
    local M, o = RU.sizes, sp.over
    if not (M and o and sp.ru and RU.at and RU.On()) then return false end
    local A, row = RD.ATTN_AMBER, RU.WordRow(sp)
    o.win:SetSize(row and row.rowW or math.ceil(M.name * 3.4) * M.u, row and row.rowH or (M.name + 6) * M.u)
    RU.Letters(o.word, M, row and math.min(M.name, M.foot - 2) or M.name)
    o.word:ClearAllPoints()
    o.word:SetPoint("LEFT", o.bar:GetStatusBarTexture(), "RIGHT", 5 * M.u, 0)
    o.word:SetTextColor(A[1], A[2], A[3], 1)
    ground(o.win, o.word, M, 5)
    NS.OV.Anchor(sp)
    return true
end

--- Every person's two words laid out: sizes, letters, their ground. Out of a fight.
function RU.Notices()
    local M = RU.sizes
    local F = NS.FG and NS.FG.FLASH_RED or RD.COL.red
    for _, sp in ipairs(RD.spokes or {}) do
        local los, o = sp.los, sp.over
        if sp.ru and los then
            local row = RU.WordRow(sp)
            los:SetSize(row and row.rowW or math.ceil(M.name * 3.4) * M.u, row and row.rowH or (M.name + 6) * M.u)
            RU.Letters(los.word, M, row and math.min(M.name, M.foot - 2) or M.name)
            local t = ground(los, los.word, M, 5)
            los.word:ClearAllPoints()
            if row then
                los.word:SetPoint("LEFT", los, "LEFT", 5 * M.u, 0)
                los.word:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
                t:ClearAllPoints()
                t:SetAllPoints(los)
                RU.Fill(t, { F[1] * RU.WORD_RED, F[2] * RU.WORD_RED, F[3] * RU.WORD_RED })
            else
                los.word:SetPoint("CENTER", los, "CENTER", 0, 0)
                los.word:SetTextColor(F[1], F[2], F[3], 1)
                RU.Fill(t, RU.GROUND)
            end
            local l = level(sp, row and RD.ROW_UP + 10 or 25)
            if l then los:SetFrameLevel(l) end
            los.ruOn = true
            EN.PlaceWord(sp, "LOS")
        end
        if sp.ru and o then RU.OverWord(sp) end
    end
end
RU.WORD_RED = 0.70                                  -- how strong the red of a row that says LOS or RNG

--- The two wide ones over the whole strip: locked out, and a sure crit (or the old synergy bar, a row of its own over it).
function RU.Heads(set)
    local s, M = RU.StripBuild(), RU.sizes
    if not (s and M and RU.at) then return end
    local _, _, _, _, h = RU.StripAt(M)
    s.high = nil
    for key, q in pairs(set) do
        for _, e in ipairs(q.edges or {}) do e:Hide() end
        q:ClearAllPoints()
        if key == "cc" then
            q:SetAllPoints(s)
            q:SetFrameLevel(s:GetFrameLevel() + 8)
            local L = EN.LossBuild(q)
            if not L.ground then
                L.ground = L.bar:CreateTexture(nil, "BACKGROUND")
                L.ground:SetAllPoints(q)
                RU.Fill(L.ground, RU.GROUND)
            end
            RU.Letters(L.word, M, M.name)
            L.icon:SetSize((h - 4) * M.u, (h - 4) * M.u)
        elseif key == "rip" then
            q:SetFrameLevel(s:GetFrameLevel() + 9)
            if EN.BarUp() then                              -- the time on the boxes is switched off: the bar over the strip
                for _, e in ipairs(q.edges or {}) do e:Show() end
                q:SetPoint("BOTTOMLEFT", NS.TP and NS.TP.Head() or s, "TOPLEFT", 0, 2 * M.u)
                q:SetSize(EN.HEAD_DECK[5].w, EN.HEAD_DECK_H)
                if q:IsShown() then s.high = EN.HEAD_DECK_H + 2 * M.u end
            else
                q:SetPoint("CENTER", s, "CENTER", 0, 0)
                q:SetSize(EN.HEAD_LINE[5].w, h * M.u)
            end
        else
            q:Hide()                                        -- (nothing empty waits: a word brings its own ground)
        end
    end
end

-- ------------------------------------------------------------------ the handles

local function near(on)
    local a = on and 1 or 0
    if RD.grip and RD.grip.sizing then a = 1 end
    if RU.wide then RU.wide:SetAlpha(a) end
    if RD.grip then RD.grip:SetAlpha(a) end
end
RU.Near = near
--- The corner's strokes in the width bar's own grey (they came in the old scope's green).
local function soft(a)
    for _, t in ipairs(RD.grip and RD.grip.lines or {}) do t:SetVertexColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], a) end
end

function RU.WideBuild()
    if RU.wide then return RU.wide end
    local f = RD.frame
    local w = CreateFrame("Frame", nil, f)
    w:SetFrameLevel(f:GetFrameLevel() + 30)
    w.bg = w:CreateTexture(nil, "BACKGROUND")
    w.bg:SetAllPoints(w)
    RU.Fill(w.bg, RU.GROUND)
    w.mark = w:CreateTexture(nil, "ARTWORK")
    RU.Fill(w.mark, RU.SOFT)
    w:SetAlpha(0)
    w:SetScript("OnEnter", function(self)
        near(true)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("WIDER / NARROWER")
        GameTooltip:AddLine("Drag: more or fewer people in a row. Right-click: its own width again.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    w:SetScript("OnLeave", function() near(false) if GameTooltip then GameTooltip:Hide() end end)
    w:SetScript("OnMouseDown", function(_, button)
        if combat() then return end
        if button == "RightButton" then RD.SetDeckWidth(nil) RD.Arm() return end
        if button ~= "LeftButton" then return end
        local k, l, t = f:GetEffectiveScale(), f:GetLeft(), f:GetTop()
        if type(k) == "number" and type(l) == "number" and type(t) == "number" and RD.grip then
            RD.StartWidthDrag(RD.grip, f, k, l, t, (GetCursorPosition()))
        end
    end)
    w:SetScript("OnMouseUp", function() RD.EndGrip() end)
    w:SetScript("OnHide", function() RD.EndGrip() end)
    RU.wide = w
    return w
end

--- The strip's drag, the size corner and the width bar, on the ruler; no mouse on them in a fight.
function RU.Handles()
    local M, a, s = RU.sizes, RU.at, RU.strip
    if not (M and a and s) then return end
    local l, t, r, b, h = RU.StripAt(M)
    local w, g, v = RU.WideBuild(), RD.grip, RD.viewBtn
    local right, foot = a.l + a.w + M.edge + 2, a.top + a.h
    local tall = math.max(24, math.min(a.h - 24, math.floor(44 * M.k)))
    local mid = a.top + math.floor((a.h - 20 - tall) / 2)
    RU.Put(w, M, right, mid, right + 8, mid + tall)
    w.mark:ClearAllPoints()
    w.mark:SetPoint("TOPLEFT", w, "TOPLEFT", 3 * M.u, -4 * M.u)
    w.mark:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3 * M.u, 4 * M.u)
    w:Show()
    if g then
        g:ClearAllPoints()
        g:SetPoint("BOTTOMLEFT", RD.frame, "TOPLEFT", right * M.u, -foot * M.u)
        if not g.ruHook then
            g.ruHook = true
            g:HookScript("OnEnter", function() if RU.On() then near(true) soft(1) end end)
            g:HookScript("OnLeave", function() if RU.On() then near(false) soft(1) end end)
        end
        soft(1)
        g:SetAlpha(0)
    end
    local bar = RD.topGrip
    if bar then
        RU.Put(bar, M, l, t, (s.sw and s.sw[1] or r - h) - 1, b)
        if not bar.ruHook then
            bar.ruHook = true
            bar:HookScript("OnEnter", function() if RU.On() then near(true) end end)
            bar:HookScript("OnLeave", function() if RU.On() then near(false) end end)
        end
    end
    if v then
        RU.Put(v, M, (s.sw and s.sw[1] or r - h), t, r, b)
        if not v.ruBg then
            v.ruBg = v:CreateTexture(nil, "BACKGROUND")
            v.ruBg:SetAllPoints(v)
            RU.Fill(v.ruBg, RU.GROUND)
        end
        for _, e in ipairs(v.edges or {}) do e:Hide() end
        for _, d in ipairs(v.grid or {}) do d:SetVertexColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], 1) end
    end
    RU.Mouse(combat())
end

--- In a fight a click must never land on a handle: only what is a person or a button takes it.
function RU.Mouse(fight)
    if not RU.On() then return end
    for _, x in pairs({ RU.wide or false, RD.grip or false, RD.topGrip or false }) do
        if x then x:EnableMouse(not fight) end
    end
    if fight then near(false) end
end

-- ------------------------------------------------------------------ hooked in

local ev = CreateFrame("Frame")
RU.events = ev
for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then RU.Mouse(true)
    elseif event == "PLAYER_REGEN_ENABLED" then RU.Mouse(false)
    elseif RU.On() and not combat() then RU.key = nil RD.Arm() end        -- (in a fight: the layout after it asks anew)
end)
