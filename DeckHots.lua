--[[
  BiSHealing / Forever :: DeckHots.lua - YOUR HEALS OVER TIME IN THE DECK BOX'S NAME HEADER (9 Dec 2026).

  Arn, 9 Dec, a druid on the deck: "rejuvinations is not on the frames". They never were: the classic and cockpit cells
  have carried your heals over time since October (Auras.lua, FA.HOTS), and the deck boxes never got them. His pick of
  three (bar's row under it / on the bar / the header): "In the name header".

  THE ROW: one AuraContainer per box, on the box's name tag (which clips: nothing runs into the next box), one fixed slot
  per family you have trained (FA.Hots + FA.HotIds - the same families, ranks and book as the cells), "HELPFUL|PLAYER" so
  only YOUR casts. Right to left from the header's right end, left of the mana % when it shows: the
  first family (Rejuvenation, Renew, Light's Vigil, Riptide) the rightmost. The client draws each icon only while that
  heal is on them, with its own countdown sweep (FA.HotIcon); nothing here reads an aura. Nothing in the row is
  clickable - the whole box still takes your heal.

  The header off (switch `head`): the same row at the health's bottom left (never its right end, 27 Dec 2026). `/bish hots` off: no row. A box too narrow keeps the first families only (half its width at most).

  UNTESTED LIVE: an icon drawn over a long name's last letters on a narrow raid box (by design: the name keeps its width).
]]
local ADDON, NS = ...
NS = NS or {}

local DH = {}
NS.DH = DH

DH.GAP = 1                                   -- px between two icons
DH.TOP = 3                                   -- px from the box's top edge to the icons' top, in the header

--- The families this character casts that the book (or the list) gives ids for: { { key, ids } }, in FA.HOTS order.
function DH.Families()
    local FA = NS.FA
    if not (FA and FA.Hots and FA.HotIds) then return {} end
    local out = {}
    for _, fam in ipairs(FA.Hots()) do
        local ids = FA.HotIds(fam)
        if next(ids) ~= nil then out[#out + 1] = { key = fam.key, ids = ids } end
    end
    return out
end

--- What a box's row was built for: the families and their ids. LEAN: read at most once a second, and never in a fight
--- (a row is not rebuilt there anyway) - the deck repaints boxes many times a second and this walks the book.
DH.SIG_EVERY = 1
function DH.Sig()
    local now = GetTime and GetTime() or 0
    if DH.sig and ((InCombatLockdown and InCombatLockdown()) or now - (DH.sigAt or 0) < DH.SIG_EVERY) then
        return DH.sig, DH.fams
    end
    local fams = DH.Families()
    local parts = {}
    for _, f in ipairs(fams) do
        local ids = {}
        for id in pairs(f.ids) do ids[#ids + 1] = id end
        table.sort(ids)
        parts[#parts + 1] = f.key .. ":" .. table.concat(ids, ",")
    end
    DH.sig, DH.sigAt, DH.fams = table.concat(parts, "|"), now, fams
    return DH.sig, fams
end

--- The icons' size and whether they sit in the header: the header's own (its height less 2), else the debuff row's size.
--- THE RULER'S BOXES: small icons bottom left of the health, each on its own dark square, a fixed place a family - so the
--- cue's word beside them never moves. A Riptide or a Vigil whose time runs as the line under the health needs no icon.
DH.LINED = { Riptide = true, Vigil = true }
function DH.Own(sp, fams)
    if not (sp.ru and NS.RD and NS.RD.Sw and NS.RD.Sw("timeline")) then return fams end
    local out = {}
    for _, f in ipairs(fams) do if not DH.LINED[f.key] then out[#out + 1] = f end end
    return out
end
function DH.Places(sp)
    local s = NS.RU and NS.RU.Small(sp) or 0
    if s == 0 or not (NS.FA and NS.FA.AddSlot) then return 0 end
    local _, fams = DH.Sig()
    return math.min(#DH.Own(sp, fams or {}), math.floor(sp.ru.w * 0.45 / (s + 1)))
end
function DH.Px(sp)
    if sp.ru then return NS.RU.Small(sp) * NS.RU.sizes.u, false end
    local DC = NS.DC
    if DC and DC.Px then return DC.Px(sp) end
    return 12, false
end

--- Where the row goes: { point, relative, x, y }. In the header: its right end, left of the % (when it shows). No header:
--- the health's bottom-left, never its right end (the missing health shows there).
function DH.Spot(sp, inHead)
    local RD, EN, t = NS.RD, NS.EN, sp.deckTag
    local corner = (t and t.group and t.group.IsShown and t.group:IsShown() and RD and RD.CornerW(true)) or 0
    if inHead and t then
        local pct = (EN and EN.PctReserve and EN.PctReserve(sp, sp.deckW, corner)) or 0
        return "TOPRIGHT", t, -(3 + pct), -DH.TOP
    end
    if sp.ru then return "BOTTOMLEFT", (sp.en and sp.en.bar) or sp.heal, 0, 0 end
    return "BOTTOMLEFT", sp.heal, 2, 2
end

--- How many families fit: never more than half the box's width.
function DH.Fit(sp, n, px)
    if sp.ru then return DH.Places(sp) end
    local w = sp.deckW
    if type(w) ~= "number" or w <= 0 then return n end
    return math.max(0, math.min(n, math.floor((w / 2) / (px + DH.GAP))))
end

local function off(h)
    if h and h.row and h.row.SetEnabled then pcall(h.row.SetEnabled, h.row, false) end
end

--- The icon: a dark edge, a texture handed to the client (DebuffCues' lesson: a bare button draws only into one), and the
--- client's countdown sweep (FA.HotIcon, the cells' own).
local function dress(button)
    local DC, FA = NS.DC, NS.FA
    if DC and DC.Dress then DC.Dress(button) end
    if FA and FA.HotIcon then FA.HotIcon(button) end
end

--- One box's row: built for its unit and families, kept while they hold (a fight keeps what it has).
function DH.Arm(sp)
    local FA = NS.FA
    local h = sp and sp.dh
    if not (sp and sp.heal and sp.unit and FA and FA.Available and FA.Available() and FA.AddSlot) then
        off(h)
        return false
    end
    local sig, fams = DH.Sig()
    if sp.ru then fams = DH.Own(sp, fams) end
    if #fams == 0 then off(h) return false end
    local px, inHead = DH.Px(sp)
    local n = DH.Fit(sp, #fams, px)
    if n == 0 then off(h) return false end
    local p, rel, x, y = DH.Spot(sp, inHead)
    local full = sig .. "|" .. px .. (inHead and "h" or "b") .. "|" .. n
    local fight = InCombatLockdown and InCombatLockdown()
    if h and h.row and (h.sig == full or fight) then
        if h.unit ~= sp.unit then pcall(h.row.SetUnit, h.row, sp.unit) h.unit = sp.unit end
        if not fight and h.x ~= x then                   -- the % or the G tag came or went: the row moves with them
            h.row:ClearAllPoints()
            h.row:SetPoint(p, rel, p, x, y)
            h.x = x
        end
        if h.row.SetEnabled then pcall(h.row.SetEnabled, h.row, true) end
        return true
    end
    off(h)
    local host = sp.deckTag or sp.heal
    local okR, row = pcall(CreateFrame, "AuraContainer", nil, host, "CustomAuraContainerTemplate")
    if not (okR and row) then sp.dh = nil return false end
    row:SetSize(n * (px + DH.GAP), px)
    row:SetPoint(p, rel, p, x, y)
    local lvl = host.GetFrameLevel and host:GetFrameLevel()
    if type(lvl) == "number" and row.SetFrameLevel then row:SetFrameLevel(lvl + 6) end   -- over the name and the % fill
    row:SetUnit(sp.unit)
    h = { sig = full, unit = sp.unit, row = row, x = x, px = px, inHead = inHead, slots = {} }
    sp.dh = h
    DH.made = (DH.made or 0) + 1
    for i = 1, n do
        local f = fams[i]
        -- the first family the rightmost: slot i sits (i - 1) icons in from the row's right end. ON THE EDGE THE ROW STANDS ON: the
        -- client shrinks the row to nothing whatever SetSize said (28 Dec, a druid: hung from its top they stood over the mana)
        h.slots[f.key] = FA.AddSlot(row, "BiSDH" .. f.key .. DH.made, "HELPFUL|PLAYER", {
            candidateFilters = { includeSpellIDs = f.ids },
            initializeFrame = sp.ru and FA.Placed(dress, px, "BOTTOMLEFT", row, (i - 1) * (px + NS.RU.sizes.u), 0)
                or FA.Placed(dress, px, p, row, (p:find("LEFT") and 1 or -1) * (i - 1) * (px + DH.GAP), 0),
        })
    end
    if row.SetEnabled then pcall(row.SetEnabled, row, true) end
    if row.UpdateAllAuras then pcall(row.UpdateAllAuras, row) end
    return true
end

function DH.Paint(sp, shown)
    if not sp then return end
    if not (shown and sp.unit) then off(sp.dh) return end
    DH.Arm(sp)
end

--- Every box builds its row again at its next repaint (/bish hots, a new rank) - out of a fight.
function DH.Reset()
    if InCombatLockdown and InCombatLockdown() then return false end
    DH.sig = nil
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        off(sp.dh)
        sp.dh = nil
    end
    return true
end

--[[ THE HEAL CUE THE GAME PAINTS (28 Dec 2026, Arn in a fight: "in combat it hides the target of target cause i dont see the
  chain heal letter telling me that riptide iis on there" / "outside of combat all show"). Our cue goes by WHO is in the box
  (RD.RipKey), and in a fight the game hides who your target's target is. So on the two target boxes the game draws it: one
  AuraContainer with a slot per buff of yours that asks for a heal, and inside its button the word on its ground, the seconds
  written behind it (SetDurationText with a formatter that has the word in it), grey once a heal started now would land too
  late (a step curve on the time left) and the line under the health (SetDurationBar). Built out of a fight. It shows only
  while the box's person is hidden; one we can name has our own cue, which knows more (yellow, red, gone in time). ]]
DH.LATE = { 0.55, 0.58, 0.60 }                -- art (too late for this one)
function DH.CueList()
    local RD, FA = NS.RD, NS.FA
    local out = {}
    local function put(key, cast, show, col)
        if not (RD.Sw(col) and FA.HotIds) then return end
        local fam
        for _, f in ipairs(FA.Hots and FA.Hots() or {}) do if f.name == cast or f.key == cast then fam = f end end
        local ids = FA.HotIds(fam or { name = cast })
        if next(ids) ~= nil then out[#out + 1] = { key = key, ids = ids, word = show, lead = RD.CueLead(show), col = col } end
    end
    put("rip", RD.RIPTIDE, RD.CUE_WORD.rip, "rip")
    for _, d in ipairs(RD.CUE_DEFS) do if not d.gate then put(d.key, d.cast, d.show, d.sw) end end      -- (Swiftmend asks its cooldown too: ours alone)
    return out
end
--- The word as it fits the box: { text, size, wide, secs }.
function DH.CueWord(at, host, word)
    local RU = NS.RU
    local fs = DH.scratch
    if not fs then fs = host:CreateFontString(nil, "OVERLAY") fs:Hide() DH.scratch = fs end
    local short = NS.RD.CUE_SHORT[word] or word
    local size
    for _, try in ipairs({ { word, true }, { short, true }, { short } }) do
        fs:SetFont(RU.FONT, at.size, "")
        fs:SetText(try[1] .. (try[2] and " 88" or ""))
        local s, fits = RU.FitWord(fs, at)
        size = s
        if fits then
            local ok, w = pcall(fs.GetStringWidth, fs)
            if ok and type(w) == "number" then return { text = try[1], size = s, wide = w, secs = try[2] } end
        end
    end
    return { text = short, size = size or at.least, wide = at.room }
end
function DH.CueFormat(w)
    local make = w.secs and C_StringUtil and C_StringUtil.CreateNumericRuleFormatter
    if not make then return nil end
    local ok, f = pcall(make)
    if not (ok and f and f.SetBreakpoints) then return nil end
    local up = Enum and Enum.NumericRuleFormatRounding and Enum.NumericRuleFormatRounding.Up or nil
    local points = { { threshold = 0, step = 1, rounding = up, format = w.text .. " %.0f" }, { threshold = NS.EN.LINE_SECS, format = w.text } }
    return pcall(f.SetBreakpoints, f, points) and f or nil
end
function DH.CueCurve(lead)
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor and Enum and Enum.DurationTextBindingProperty) then return nil end
    local ok, c = pcall(C_CurveUtil.CreateColorCurve)
    if not (ok and c) then return nil end
    if c.SetType and Enum.LuaCurveType then pcall(c.SetType, c, Enum.LuaCurveType.Step) end
    local I, L = NS.RU.INK, DH.LATE
    pcall(c.AddPoint, c, 0, CreateColor(L[1], L[2], L[3], 1))
    pcall(c.AddPoint, c, lead, CreateColor(I[1], I[2], I[3], 1))
    return { curve = c, property = Enum.DurationTextBindingProperty.RemainingDuration }
end
--- The button's inside, made in its creation: the word, its ground, the line.
function DH.CueDress(button, sp, q, w, M, lvl)
    if button.GetRegions then for _, r in ipairs({ button:GetRegions() }) do if r.Hide then pcall(r.Hide, r) end end end
    for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do if button[m] then pcall(button[m], button, false) end end
    local out, RU, EN = {}, NS.RU, NS.EN
    local hold = CreateFrame("Frame", nil, button)
    hold:SetAllPoints(button)
    hold:SetFrameLevel(lvl)
    out.ground = hold:CreateTexture(nil, "BACKGROUND")
    RU.Fill(out.ground, RU.GROUND)
    out.word = hold:CreateFontString(nil, "OVERLAY")
    out.word:SetFont(RU.FONT, w.size, "")
    out.word:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
    out.word:SetPoint("LEFT", hold, "LEFT", 0, 0)
    out.word:SetText(w.text)
    out.ground:SetPoint("LEFT", hold, "LEFT", -4 * M.u, 0)
    out.ground:SetSize(w.wide + 8 * M.u, w.size + 2 * M.u)
    local f = DH.CueFormat(w)
    if f and button.SetDurationText then
        local ok, why = pcall(button.SetDurationText, button, out.word, { textFormatter = f, textColor = DH.CueCurve(q.lead) })
        if not ok then DH.refused = tostring(why):sub(1, 90) out.word:SetText(w.text) end
    end
    local line = sp.line
    if line and line.high and NS.RD.Sw("timeline") and button.SetDurationBar then
        local bar = CreateFrame("StatusBar", nil, hold)
        bar:SetFrameLevel(lvl)
        out.under = bar:CreateTexture(nil, "BACKGROUND")
        out.under:SetAllPoints(line)
        RU.Fill(out.under, RU.GROUND)
        local inn = math.floor((line.high / M.u - M.edge) / 2) * M.u
        bar:SetPoint("TOPLEFT", line, "TOPLEFT", 0, -inn)
        bar:SetPoint("TOPRIGHT", line, "TOPRIGHT", 0, -inn)
        bar:SetHeight(M.edge * M.u)
        bar:SetStatusBarTexture(NS.RD.WHITE)
        local c = EN.LINE_COL[q.col] or EN.LINE_COL.rip
        bar:SetStatusBarColor(c[1], c[2], c[3], 1)
        local way = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
        local ok, why = pcall(button.SetDurationBar, button, bar, way and { direction = way } or nil)
        if ok then out.bar = bar else DH.refused = tostring(why):sub(1, 90) bar:Hide() end
    end
    button.hc = out
end
--- One target box's painted cue, out of a fight: built again only when something it shows is another.
function DH.CueArm(sp)
    local FA, RU, RD, h = NS.FA, NS.RU, NS.RD, sp.hc
    if InCombatLockdown and InCombatLockdown() then return h ~= nil end
    local at = sp.pair and sp.ru and sp.unit and RD.Deck() and FA and FA.Available and FA.Available() and FA.AddSlot and RU.At(sp) or nil
    local list = at and DH.CueList() or {}
    if #list == 0 then
        if h then off(h) h.host:Hide() sp.hc = nil end
        return false
    end
    local M, on, parts = RU.sizes, (sp.en and sp.en.bar) or sp.heal, {}
    for i, q in ipairs(list) do
        local ids = {}
        for id in pairs(q.ids) do ids[#ids + 1] = id end
        table.sort(ids)
        q.lead = math.ceil(q.lead * 2) / 2                           -- (half seconds: haste does not build it again and again)
        parts[i] = q.key .. table.concat(ids, ",") .. "/" .. q.lead
    end
    local line = sp.line and RD.Sw("timeline") and sp.line.high or 0
    local sig = ("%s|%.2f|%.2f|%.2f|%.2f|%.4f|%.2f"):format(table.concat(parts, ";"), at.x, at.y, at.room, at.size, M.u, line)
    if h and h.sig == sig then
        if h.unit ~= sp.unit then pcall(h.row.SetUnit, h.row, sp.unit) h.unit = sp.unit end
        return true
    end
    if h then off(h) h.host:Hide() end
    sp.hc = nil
    local host = CreateFrame("Frame", nil, sp.deckPlate)
    host:SetAllPoints(sp.deckPlate)
    local lvl = sp.heal:GetFrameLevel()
    lvl = (type(lvl) == "number" and lvl or 1) + 8
    host:SetFrameLevel(lvl)
    host:SetAlpha(0)
    local ok, row = pcall(CreateFrame, "AuraContainer", nil, host, "CustomAuraContainerTemplate")
    if not (ok and row) then return false end
    row:SetSize(1, 1)
    row:SetPoint("LEFT", on, "LEFT", at.x, at.y)
    if row.SetFrameLevel then row:SetFrameLevel(lvl) end
    row:SetUnit(sp.unit)
    h = { sig = sig, unit = sp.unit, row = row, host = host, slots = {} }
    DH.made = (DH.made or 0) + 1
    for i, q in ipairs(list) do
        local w = DH.CueWord(at, host, q.word)
        h.slots[q.key] = FA.AddSlot(row, "BiSHC" .. q.key .. DH.made, "HELPFUL|PLAYER", {
            candidateFilters = { includeSpellIDs = q.ids },
            initializeFrame = FA.Placed(function(button) DH.CueDress(button, sp, q, w, M, lvl + #list - i) end,
                { at.room, w.size + 2 * M.u }, "LEFT", on, at.x, at.y),
        })
    end
    if row.SetEnabled then pcall(row.SetEnabled, row, true) end
    if row.UpdateAllAuras then pcall(row.UpdateAllAuras, row) end
    sp.hc = h
    return true
end
--- Is it the game's turn on this box? Its person hidden = yes (answers true: ours stays away). Only an alpha: free in a fight.
--- `quick` = the half second tick: nothing is built or looked up for it.
function DH.CueSee(sp, shown, quick)
    if quick and not sp.hc or not quick and not DH.CueArm(sp) then return false end
    local h = sp.hc
    local on = shown and NS.RD.RipKey(sp.unit) == sp.unit and not NS.FA.Nobody(sp.unit) and true or false
    if h.on ~= on then h.on = on h.host:SetAlpha(on and 1 or 0) end
    return on
end

-- ride on the deck's repaints (DebuffCues' road), and on /bish hots
do
    local EN = NS.EN
    if EN and not EN.__dhWrapped then
        EN.__dhWrapped = true
        local paint = EN.Paint
        if paint then EN.Paint = function(sp, ...) local r = paint(sp, ...) DH.Paint(sp, r) return r end end
    end
    local FA = NS.FA
    if FA and FA.SetHots and not FA.__dhWrapped then
        FA.__dhWrapped = true
        local set = FA.SetHots
        FA.SetHots = function(...) local r = set(...) DH.Reset() return r end
    end
end
