--[[ BiSHealing :: TopRow.lua (NS.TP) - YOUR CHARGES ON TOP OF THE DECK, AND YOU CLICK THEM THERE (28 Dec 2026).

  Arn: "what if the top is our buffs in combat clickable area, instead of having water shield up top thats just notification
  what if that box is the notification ... we clear up showing stuff double"; "before fight buffs on = all clear, with thier
  time remaining, water shield 1 charge left the timer turns amber water shield gone red flashing"; "lets keep it to things
  with charges"; and why it is on the deck alone: "showing it above your character ... button there lead to miss clicks".
  His pick of https://claude.ai/artifact/Lrwfzuco886NKRcB2PaaoW: low.

  WHAT STANDS HERE. A buff of your own with charges (`charges` in RollIn.lua's RI.FAM): Water Shield, Lightning Shield, Inner
  Fire. One place for it: its button leaves the mini action bars (RU.Buttons), the row that rolls in and the thin red band
  leave it alone (RI.Shown, RI.Stands).

  HOW IT KNOWS. It does not (the stabilizer's road, Radar.lua armShield). The red with the name is always there, underneath.
  The game's own aura button lies over it exactly while the buff is up, and the game writes on it: the picture, the time, the
  line running out, the charges. A second one, as big as the time's place, is an amber square on the last charge and nothing
  otherwise; a third writes "1 charge" on it. Nothing here reads a buff.

  A SECURE BUTTON: laid out, armed and shown out of a fight only; in a fight it keeps its place. It flashes in a fight, and
  stands still in a darker red outside one. ]]
local ADDON, NS = ...
NS = NS or {}
local RD, RU, RI, FA = NS.RD, NS.RU, NS.RI, NS.FA
if not (RD and RD.SW and RU and RI) then return end
local TP = { btn = {}, made = 0 }
NS.TP = TP

TP.LOW, TP.TALL = 24, 38                             -- its height at 100%, screen pixels
TP.RED, TP.DEEP = { 0.88, 0.13, 0.11 }, { 0.42, 0.06, 0.05 }                  -- art
TP.BAR, TP.AMBER, TP.INK = { 0.12, 0.35, 0.52 }, { 1.00, 0.69, 0.24 }, { 0.10, 0.07, 0.02 }      -- art (on amber)
TP.SOON = 60                                         -- seconds: the time itself turns amber
TP.CALM = 0.35                                       -- how bright the red is outside a fight

local function fight() return (InCombatLockdown and InCombatLockdown()) and true or false end

-- ------------------------------------------------------------------ the switches
local at
for i, s in ipairs(RD.SW) do if s.key == "rollin" then at = i end end
table.insert(RD.SW, (at or #RD.SW) + 1, { key = "toprow", group = "REMINDERS", name = "Charges on top", layout = true,
    tip = "Your buff with charges (Water Shield, Lightning Shield, Inner Fire) is a button over your mana: its time and charges, amber on the last charge, flashing red when it is gone. Click it there to cast it." })
table.insert(RD.SW, (at or #RD.SW) + 2, { key = "toptall", group = "REMINDERS", name = "Taller button on top", off = true, layout = true,
    tip = "Easier to hit in a fight, takes more of the screen." })
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.toptall = true
local sw = RD.Sw
function RD.Sw(key)
    if key == "toprow" then                                  -- (never touched: whoever has the mini action bars, where its button stood)
        local d = NS.DB and NS.DB()
        local mine = type(d) == "table" and type(d.radar) == "table" and type(d.radar.sw) == "table" and d.radar.sw or {}
        if RI.Mine().toprow == false then return false end      -- (this class said no)
        if mine.toprow == nil then return RD.Sw("tools") and true or false end
    end
    return sw(key)
end
--- "No" is this class's own: a priest without a button on top takes nobody's Water Shield away. "Yes" is for whoever did not say no.
local setSw = RD.SetSw
function RD.SetSw(key, on)
    if key ~= "toprow" then return setSw(key, on) end
    RI.Mine(true).toprow = nil
    if on then if not RD.Sw(key) then return setSw(key, true) end
    else RI.Mine(true).toprow = false end
    return RD.SwApply()
end

-- ------------------------------------------------------------------ which
--- Its entry of RI.FAM: the one you ticked, else the one the addon watches for you, else the first you know. Or nil.
function TP.Entry()
    local first
    for _, e in ipairs(RI.Plan()) do if e.charges then return e end end
    local name = RD.ShieldTarget and RD.ShieldTarget()
    for _, e in ipairs(RI.All()) do
        if e.charges then
            first = first or e
            if RI.Spell(e) == name then return e end
        end
    end
    return first
end
function TP.On()
    if TP.failed or not (RU.On() and RD.Deck() and RD.Sw("toprow")) then return false end
    if not (FA and FA.Available and FA.Available() and FA.AddSlot) then return false end
    return TP.Entry() ~= nil
end
--- Is this spell's place on top now?
function TP.Takes(name)
    local e = name and TP.On() and TP.Entry()
    return e and RI.Spell(e) == name or false
end

-- ------------------------------------------------------------------ the button
local function deaf(b)
    if b.GetRegions then for _, r in ipairs({ b:GetRegions() }) do if r.Hide then pcall(r.Hide, r) end end end
    for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do if b[m] then pcall(b[m], b, false) end end
end
local function write(host, font, px, c, just)
    local fs = host:CreateFontString(nil, "OVERLAY")
    fs:SetFont(font, px, "")
    fs:SetTextColor(c[1], c[2], c[3], 1)
    fs:SetJustifyH(just or "LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
end
local function wide(fs, text)
    fs:SetText(text)
    local ok, w = pcall(fs.GetStringWidth, fs)
    return ok and type(w) == "number" and w or 0
end
function TP.Build()
    if TP.b then return TP.b end
    local b = CreateFrame("Button", "BiSHealingTopRow", RD.frame, "SecureActionButtonTemplate")
    TP.b = b
    b:RegisterForClicks("AnyDown")
    b:SetFrameLevel(RD.frame:GetFrameLevel() + 4)
    local ground = b:CreateTexture(nil, "BACKGROUND")
    ground:SetAllPoints(b)
    RU.Fill(ground, TP.DEEP)
    b.glow = CreateFrame("Frame", nil, b)                    -- the bright red: what flashes
    b.glow:SetAllPoints(b)
    b.glow:SetFrameLevel(b:GetFrameLevel() + 1)
    b.glow.t = b.glow:CreateTexture(nil, "ARTWORK")
    b.glow.t:SetAllPoints(b.glow)
    RU.Fill(b.glow.t, TP.RED)
    if b.glow.CreateAnimationGroup then
        local g = b.glow:CreateAnimationGroup()
        local a = g:CreateAnimation("Alpha")
        a:SetFromAlpha(1) a:SetToAlpha(RI.LOW) a:SetDuration(RI.FLASH)
        g:SetLooping("BOUNCE")
        b.flash = g
    end
    b.over = CreateFrame("Frame", nil, b)
    b.over:SetAllPoints(b)
    b.over:SetFrameLevel(b:GetFrameLevel() + 2)
    b.pic = b.over:CreateTexture(nil, "ARTWORK")
    if b.pic.SetTexCoord then b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    b.word = write(b.over, RI.FONT, 12, RU.INK)
    b:HookScript("OnEnter", function(self)
        if not (GameTooltip and self.spell) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.spell)
        GameTooltip:AddLine("Click to cast it. Amber: the last charge. Red: it is gone.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:Hide()
    return b
end

--- A formatter of the game's from our rules, or nil.
function TP.Format(points)
    local make = C_StringUtil and C_StringUtil.CreateNumericRuleFormatter
    local ok, f = pcall(make or error)
    if not (ok and f and f.SetBreakpoints) then return nil end
    return pcall(f.SetBreakpoints, f, points) and f or nil
end
function TP.TimeRules()
    local up = Enum and Enum.NumericRuleFormatRounding and Enum.NumericRuleFormatRounding.Up or nil
    return { { threshold = 0, step = 1, rounding = up, format = "%.0f" },
             { threshold = 60, format = "%.0f m", components = { { div = 60, step = 1, rounding = up } } },
             { threshold = 3600, format = "%.0f h", components = { { div = 3600, step = 1, rounding = up } } } }
end
function TP.TimeColour()
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor and Enum and Enum.DurationTextBindingProperty) then return nil end
    local ok, c = pcall(C_CurveUtil.CreateColorCurve)
    if not (ok and c) then return nil end
    if c.SetType and Enum.LuaCurveType then pcall(c.SetType, c, Enum.LuaCurveType.Step) end
    pcall(c.AddPoint, c, 0, CreateColor(TP.AMBER[1], TP.AMBER[2], TP.AMBER[3], 1))
    pcall(c.AddPoint, c, TP.SOON, CreateColor(RU.INK[1], RU.INK[2], RU.INK[3], 1))
    return { curve = c, property = Enum.DurationTextBindingProperty.RemainingDuration }
end
local function hand(what, button, ...)                        -- a refusal is remembered, the rest still stands
    if not button[what] then TP.refused = what return false end
    local ok, why = pcall(button[what], button, ...)
    if not ok then TP.refused = what .. ": " .. tostring(why):sub(1, 80) end
    return ok
end

--- While it is up: the picture, the name, the line running out, charges and time. `g` = the measures (units).
function TP.DressUp(button, g)
    deaf(button)
    local out, lvl = {}, g.lvl + 1
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(button)
    RU.Fill(bg, RU.GROUND)
    local bar = CreateFrame("StatusBar", nil, button)
    bar:SetPoint("TOPLEFT", button, "TOPLEFT", g.h, 0)
    bar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    bar:SetStatusBarTexture(RD.WHITE)
    bar:SetStatusBarColor(TP.BAR[1], TP.BAR[2], TP.BAR[3], 1)
    bar:SetFrameLevel(lvl)
    local way = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
    if hand("SetDurationBar", button, bar, way and { direction = way } or nil) then out.bar = bar else bar:Hide() end
    local top = CreateFrame("Frame", nil, button)
    top:SetAllPoints(button)
    top:SetFrameLevel(lvl + 1)
    out.pic = top:CreateTexture(nil, "ARTWORK")
    out.pic:SetPoint("TOPLEFT", top, "TOPLEFT", 0, 0)
    out.pic:SetSize(g.h, g.h)
    if out.pic.SetTexCoord then out.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    out.pic:SetTexture(g.tex)
    out.word = write(top, RU.FONT, g.wordPx, RU.INK, "CENTER")
    out.word:SetPoint("CENTER", top, "CENTER", g.wordX, 0)
    out.word:SetText(g.name)
    out.time = write(top, RU.FONT, g.px, RU.INK, "RIGHT")
    out.time:SetPoint("RIGHT", top, "RIGHT", -g.pad, 0)
    local f = TP.Format(TP.TimeRules())
    if f then hand("SetDurationText", button, out.time, { textFormatter = f, textColor = TP.TimeColour() }) end
    out.count = write(top, RU.FONT, g.px, RU.SOFT, "RIGHT")
    out.count:SetPoint("RIGHT", top, "RIGHT", -g.pad - g.timeW, 0)
    f = TP.Format({ { threshold = 0, format = "" }, { threshold = 2, format = "%.0f  \194\183" } })
    if f then hand("SetApplicationCount", button, out.count, { formatter = f }) end
    button.tp, TP.up = out, out
end
--- The last charge: an amber square bigger than the time's place, cut to it.
function TP.DressLast(button, g)
    deaf(button)
    local clip = CreateFrame("Frame", nil, button)
    clip:SetAllPoints(button)
    if clip.SetClipsChildren then clip:SetClipsChildren(true) end
    clip:SetFrameLevel(g.lvl + 4)
    local fs = write(clip, RI.FONT, g.chip, RU.INK, "CENTER")
    fs:SetPoint("CENTER", clip, "CENTER", 0, 0)
    local c, px = TP.AMBER, math.ceil(g.chip * RD.WASH_OVER)
    local rgb = { math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255) }
    local f = TP.Format({ { threshold = 0, format = "" }, { threshold = 1, format = RD.WashText(px, rgb) }, { threshold = 2, format = "" } })
    if f then hand("SetApplicationCount", button, fs, { formatter = f }) end
    button.tp = { text = fs }
end
function TP.DressWord(button, g)
    deaf(button)
    local top = CreateFrame("Frame", nil, button)
    top:SetAllPoints(button)
    top:SetFrameLevel(g.lvl + 6)
    local fs = write(top, RU.FONT, g.px, TP.INK, "CENTER")
    fs:SetPoint("CENTER", top, "CENTER", 0, 0)
    local f = TP.Format({ { threshold = 0, format = "" }, { threshold = 1, format = TP.LAST }, { threshold = 2, format = "" } })
    if f then hand("SetApplicationCount", button, fs, { formatter = f }) end
    button.tp = { text = fs }
end
TP.LAST = "1 charge"

local function wake(list, on)
    for _, c in ipairs(list or {}) do
        if c.SetEnabled then pcall(c.SetEnabled, c, on) end
        if on then
            if c.Show then pcall(c.Show, c) end
            if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
        elseif c.Hide then pcall(c.Hide, c) end
    end
end
local function off(list) wake(list, false) end
TP.KEEP = 6                                          -- widths remembered (a party, a raid, back): never built twice
--- One container of the game's on the button, its own button `w` wide at the right end or over it all.
local function cover(b, ids, g, dress, w)
    local ok, c = pcall(FA.NewRow, b)
    if not (ok and c) then return nil end
    c:SetSize(1, 1)
    c:SetPoint("RIGHT", b, "RIGHT", 0, 0)
    c:SetFrameLevel(g.lvl)
    c:SetUnit("player")
    TP.made = TP.made + 1
    c.slot = FA.AddSlot(c, "BiSTop" .. TP.made, "HELPFUL", {
        candidateFilters = { includeSpellIDs = ids },
        initializeFrame = FA.Placed(function(button) dress(button, g) end, { w, g.h }, "RIGHT", b, 0, 0),
    })
    if not c.slot then off({ c }) return nil end
    if c.SetEnabled then pcall(c.SetEnabled, c, true) end
    if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
    return c
end

--- The probe pretends a class (Studio.lua): what was built is put aside, answered, and handed back after (`kept`). A made-up row
--- must never be found again as your own.
function TP.Swap(kept)
    local b = TP.b
    if not b then return nil end
    off(b.covers)
    local was = b.kept
    b.sig, b.covers, b.kept = nil, nil, kept
    return was
end

--- THE NAME NEVER CHANGES (29 Dec 2026, Arn, of "WATER SHIELD" when gone and "Water Shield" when up: "dont like how much the
--- font changes center it in the bar"): the same letters, size and spot for both. In the middle; beside charges and time when
--- the bar is too narrow for that; smaller only when even that does not fit. Answers its size and how far from the middle.
function TP.Fit(fs, name, w, g, M)
    local right, left = g.chip + g.pad, g.h + g.pad
    local px, x = g.px, 0
    for s = g.px, RU.LEAST * M.u, -M.u do
        px = s
        fs:SetFont(RU.FONT, s, "")
        local n = wide(fs, name)
        x = -math.max(0, n / 2 - (w / 2 - right))
        if n <= w - left - right then break end
    end
    return px, x
end

-- ------------------------------------------------------------------ its place
--- Screen pixels: its height and the room under it.
function TP.High(M) return math.max(M.tag, math.floor((RD.Sw("toptall") and TP.TALL or TP.LOW) * M.k + 0.5)), M.gap end
--- What it adds over the strip, in units; the frame the lines above the deck stand on.
function TP.Over()
    local M = RU.sizes
    if not (TP.stands and M) then return 0 end
    local h, gap = TP.High(M)
    return (h + gap) * M.u
end
function TP.Head() return TP.stands and TP.b or nil end

function TP.Hide()
    TP.stands = false
    if TP.b and TP.b:IsShown() and not fight() then TP.b:Hide() end
end
--- Laid over the strip, armed, covered. Out of a fight only; the same again builds nothing.
function TP.Lay()
    if fight() then return TP.stands or false end
    local M = RU.sizes
    if not (M and RU.at and TP.On()) then TP.Hide() return false end
    local e, b = TP.Entry(), TP.Build()
    local l, t, r, foot = RU.StripAt(M)
    if not RD.Sw("fuel") then t = foot else t = t - M.gap end         -- (no mana shown: its row is free)
    local h = TP.High(M)
    RU.Put(b, M, l, t - h, r, t)
    local name = RI.Spell(e)
    b.spell = name
    b:SetAttribute("*type1", "macro")
    b:SetAttribute("*macrotext1", "/cast " .. name)
    local list = {}
    for id in pairs(RI.Ids(e)) do list[#list + 1] = id end
    table.sort(list)
    local tex
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, x = pcall(NS.SpellPic, name)
        tex = ok and NS.Plain(x) or nil
    end
    local sig = ("%s|%s|%s|%d|%d|%.4f"):format(name, table.concat(list, ","), tostring(tex), r - l, h, M.u)
    if sig ~= b.sig and NS.SG and NS.SG.Dragging() then TP.Hide() return false end      -- (pulled to a new size: once, when you let go)
    if sig ~= b.sig then
        off(b.covers)
        local px = math.max(M.name, math.min(math.floor(h * 0.5), math.floor((r - l) / 14))) * M.u
        local g = { h = h * M.u, px = px, pad = 5 * M.u, name = name, tex = tex, lvl = b:GetFrameLevel() + 6 }
        b.word:SetFont(RU.FONT, px, "")
        g.timeW = wide(b.word, "88 m") + 4 * M.u
        g.chip = math.max(wide(b.word, TP.LAST), g.timeW + wide(b.word, "8  \194\183")) + 2 * g.pad
        b.pic:ClearAllPoints()
        b.pic:SetPoint("TOPLEFT", b.over, "TOPLEFT", 0, 0)
        b.pic:SetSize(g.h, g.h)
        b.pic:SetTexture(tex)
        g.wordPx, g.wordX = TP.Fit(b.word, name, (r - l) * M.u, g, M)
        b.word:SetJustifyH("CENTER")
        b.word:ClearAllPoints()
        b.word:SetPoint("CENTER", b.over, "CENTER", g.wordX, 0)
        local want = RI.Ids(e)
        b.kept = b.kept or {}
        local old
        for i, k in ipairs(b.kept) do if k.sig == sig then old = table.remove(b.kept, i) break end end
        b.covers = old and old.covers or {}
        wake(old and old.covers, true)
        for _, q in ipairs(old and {} or { { TP.DressUp, (r - l) * M.u }, { TP.DressLast, g.chip }, { TP.DressWord, g.chip } }) do
            local c = cover(b, want, g, q[1], q[2])
            if not c then                                      -- a red nobody ever covers would lie: no row, the old button again
                off(b.covers)
                b.covers, b.sig, TP.failed = nil, nil, "the game would not take the buff"
                TP.Hide()
                if RU.BarsCheck then RU.BarsCheck() end
                return false
            end
            b.covers[#b.covers + 1] = c
        end
        b.sig = sig
        b.kept[#b.kept + 1] = { sig = sig, covers = b.covers }
        if #b.kept > TP.KEEP then table.remove(b.kept, 1) end
    end
    b:Show()
    TP.stands = true
    TP.See()
    return true
end
--- It flashes in a fight, while you are alive. No secure word here: free in a fight.
function TP.See(fighting)
    local b = TP.b
    if not (b and b.flash) then return false end
    if fighting == nil then fighting = fight() end
    local on = TP.stands and fighting and not TP.dead or false
    if on ~= b.on then
        b.on = on
        b.flash:Stop()
        if on then b.flash:Play() end
    end
    b.glow:SetAlpha(on and 1 or TP.CALM)
    return on
end
function TP.Report()
    local e = TP.Entry()
    return ("charges on top: %s%s%s"):format(TP.stands and "on, " or "off, ", e and RI.Spell(e) or "no buff with charges",
        (TP.failed or TP.refused) and " (" .. (TP.failed or TP.refused) .. ")" or "")
end

-- ------------------------------------------------------------------ one dark ground behind it all
--[[ (28 Dec 2026, in a raid on grass: "kinda need the background cause the stuff in the back is blending into it") One plain
  picture on the window, under every part: from the button on top to the last of the mini action bars. The parts keep their
  gaps, the gaps are dark now, and what is dimmed (out of range, not ready) dims into dark, not into the world. Takes no
  click. Switch `ground`, on; the row under it says how (Arn: "we can give people the option i guess transparant or only
  buld the background behing the health"), saved `radar.ground`, nil = all of it. ]]
TP.GROUND, TP.ROUND = { 0.025, 0.033, 0.042 }, 5                                                            -- art
TP.GROUNDS = { { key = "all", word = "All of it", a = 0.92 }, { key = "thin", word = "See-through", a = 0.5 },
               { key = "boxes", word = "Only the boxes", a = 0.92 } }
function TP.GroundOf()
    local d = NS.DB and NS.DB()
    local mine = type(d) == "table" and type(d.radar) == "table" and d.radar.ground
    for _, g in ipairs(TP.GROUNDS) do if g.key == mine then return g end end
    return TP.GROUNDS[1]
end
function TP.SetGround(key)
    local d = NS.DB()
    d.radar = d.radar or {}
    d.radar.ground = key ~= "all" and key or nil
    if not fight() then TP.Ground() end                        -- (in a fight: at the next layout)
    return TP.GroundOf().key
end
RD.SW_AFTER = RD.SW_AFTER or {}
RD.SW_AFTER.ground = function(p, y, font)
    local low, row = RD.ChoiceRow(p, y, font, TP.GROUNDS, TP.GroundOf, TP.SetGround)
    p.groundRow = row
    return low, row
end
table.insert(RD.SW, 1, { key = "ground", group = "LOOK", name = "Dark ground behind it", layout = true,
    tip = "One dark ground behind the whole deck, so the world does not shine through the gaps and the dimmed boxes." })
local listed = RD.SwInList
function RD.SwInList(s) if (s.key == "ground" or s.key == "notches") and RU.old then return false end return listed(s) end           -- (the old deck has its own)
function TP.Ground(off)
    local f, M, g = RD.frame, RU.sizes, TP.ground
    if off or not (f and M and RU.at and RU.On() and RD.Sw("ground")) then if g then g:Hide() end return false end
    if not g then
        g = f:CreateTexture(nil, "BACKGROUND", nil, -8)
        TP.ground = g
    end
    local l, t, r = RU.StripAt(M)
    if TP.stands then local h, gap = TP.High(M) t = t - h - gap end
    local x, how, foot = TP.ROUND, TP.GroundOf(), nil
    if how.key == "boxes" and RU.boxes then t, foot = RU.boxes[1] / M.u, (RU.boxes[1] + RU.boxes[2]) / M.u end
    g:SetColorTexture(TP.GROUND[1], TP.GROUND[2], TP.GROUND[3], how.a)
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", f, "TOPLEFT", (l - x) * M.u, (x - t) * M.u)
    if foot then g:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", (r + x) * M.u, -(foot + x) * M.u)
    else g:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", (r + x) * M.u, 0) end
    g:Show()
    return true
end

-- with the strip, wherever that goes; away with it
local strip, away, over = RU.Strip, RU.StripOff, RU.Over
function RU.Strip(...) local r = strip(...) TP.Lay() TP.Ground() return r end
function RU.StripOff(...) TP.Hide() TP.Ground(true) return away(...) end
function RU.Over(...) return over(...) + TP.Over() end
local let = RD.EndGrip
function RD.EndGrip(...) local r = let(...) if r and RU.at and RU.On() then TP.Lay() TP.Ground() end return r end      -- (it waited for the drag)

local ev = CreateFrame("Frame")
TP.ev = ev
for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, e)
    if e == "PLAYER_DEAD" then TP.dead = true
    elseif e ~= "PLAYER_REGEN_DISABLED" then
        local ok, d = pcall(UnitIsDeadOrGhost, "player")
        TP.dead = ok and NS.Plain(d) == true
    end
    if e == "PLAYER_REGEN_DISABLED" then TP.See(true) elseif e == "PLAYER_REGEN_ENABLED" then TP.See(false) else TP.See() end
end)
