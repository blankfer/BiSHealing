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
function DH.Px(sp)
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
    return "BOTTOMLEFT", sp.heal, 2, 2
end

--- How many families fit: never more than half the box's width.
function DH.Fit(sp, n, px)
    local w = sp.deckW
    if type(w) ~= "number" or w <= 0 then return n end
    return math.max(0, math.min(n, math.floor((w / 2) / (px + DH.GAP))))
end

local function off(h)
    if h and h.row and h.row.SetEnabled then pcall(h.row.SetEnabled, h.row, false) end
    if h and h.more and h.more.SetEnabled then pcall(h.more.SetEnabled, h.more, false) end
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
    if sp.ru then return DH.Rule(sp) end                                        -- the ruler's boxes: the look you picked, below
    local sig, fams = DH.Sig()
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
            initializeFrame = FA.Placed(dress, px, p, row, (p:find("LEFT") and 1 or -1) * (i - 1) * (px + DH.GAP), 0),
        })
    end
    if row.SetEnabled then pcall(row.SetEnabled, row, true) end
    if row.UpdateAllAuras then pcall(row.UpdateAllAuras, row) end
    return true
end

function DH.Paint(sp, shown)
    if not sp then return end
    if not (shown and sp.unit) then off(sp.dh) off(sp.dd) return end
    DH.Arm(sp)
end

--- Every box builds its row again at its next repaint (/bish hots, a new rank) - out of a fight.
function DH.Reset()
    if InCombatLockdown and InCombatLockdown() then return false end
    DH.sig, DH.harmOf = nil, nil
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        for _, k in ipairs({ "dh", "dd" }) do
            off(sp[k])
            if sp[k] and sp[k].host then sp[k].host:Hide() end
            sp[k] = nil
        end
    end
    return true
end

--[[ SEVERAL SPELLS ON ONE PERSON (28 Dec 2026, Arn: "these druids track a bunch of dots how would we track mutiple"; a sketch
  of three, picked: `next`). On the ruler's boxes, your own spells only, and the game paints every second of it:
    next   one picture, the spell that ends first, its seconds beside it; the others small after it, in the order they end.
           The game sorts (AuraContainerSortMethod.ExpirationOnly: the soonest first, a lasting one last), nothing is read
    pics   a picture for each at its own fixed place, its seconds on it where the picture is big enough, else the sweep
    lines  a line for each under the health, in its own colour; the gap there grows by a line
  The same on your target's box for what you put on an enemy ("HARMFUL|PLAYER": Moonfire, Rip, Corruption, Flame Shock ...).
  The seconds: white, yellow under four, red under two. A game that cannot sort shows `pics`, a bare bar row makes `lines`
  into `next`. Two switches, one look for both, saved `radar.hotlook`. Built out of a fight. ]]
DH.LOOKS = { { key = "next", word = "Next to end" }, { key = "pics", word = "Every one" }, { key = "lines", word = "Lines" } }
DH.SOON, DH.NOW = 4, 2                                                       -- seconds: yellow, red
DH.SHARE = 0.5                                                               -- of a box's width, all of them together
DH.RED = { 1, 0.42, 0.37 }                                                   -- art
DH.INKS = { Rejuvenation = { 0.78, 0.49, 1 }, Regrowth = { 0.35, 0.85, 0.42 }, WildGrowth = { 1, 0.72, 0.30 }, Renew = { 0.55, 0.92, 0.62 },     -- art
            Shield = { 0.92, 0.94, 1 }, Mending = { 1, 0.86, 0.45 }, Riptide = { 0.24, 1, 0.75 }, Vigil = { 0.62, 0.80, 1 } }                    -- art
DH.MORE = { { 0.49, 0.71, 1 }, { 0.71, 0.85, 0.30 }, { 1, 0.60, 0.30 }, { 1, 0.45, 0.62 } }                                                      -- art (your damage, in its order)
--- What you put on an enemy that runs, by name: one that is not in your book is not there.
DH.HARM = {
    DRUID = { "Moonfire", "Insect Swarm", "Rake", "Rip", "Lacerate" }, PRIEST = { "Shadow Word: Pain", "Devouring Plague", "Holy Fire", "Vampiric Touch" },
    SHAMAN = { "Flame Shock" }, WARLOCK = { "Corruption", "Bane of Agony", "Immolate", "Siphon Life", "Unstable Affliction" },
    HUNTER = { "Serpent Sting" }, ROGUE = { "Rupture", "Garrote" }, WARRIOR = { "Rend" },
}
DH.SEEN = 20                                                                 -- a picture this big still shows under its seconds
DH.KEEP = 4                                                                  -- at most so many on one box
local NONE = {}
local function fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function sorter() local S = _G.AuraContainerSortMethod return type(S) == "table" and S.ExpirationOnly or nil end
function DH.Picked()
    local d = NS.DB and NS.DB()
    local mine = type(d) == "table" and type(d.radar) == "table" and d.radar.hotlook
    for _, l in ipairs(DH.LOOKS) do if l.key == mine then return l end end
    return DH.LOOKS[1]
end
--- The look as this game and this deck can show it.
function DH.Look()
    local look, M = DH.Picked().key, NS.RU and NS.RU.sizes
    if look == "lines" and not (M and M.foot > 0) then look = "next" end
    if look == "next" and not sorter() then look = "pics" end
    return look
end
function DH.SetLook(key)
    local d = NS.DB()
    d.radar = type(d.radar) == "table" and d.radar or {}
    d.radar.hotlook = key ~= DH.LOOKS[1].key and key or nil
    NS.RD.SwApply()
    return DH.Picked().key
end
--- Your spells that run on an enemy, those in your book.
function DH.Harm()
    local class = UnitClass and NS.Plain(select(2, NS.UnitClass("player"))) or ""
    local out = {}
    for _, name in ipairs(DH.HARM[class] or NONE) do
        local ids = {}
        for _, id in ipairs(NS.FM and NS.FM.BookIds and NS.FM.BookIds(name) or NONE) do ids[id] = true end
        if next(ids) ~= nil and #out < DH.KEEP then out[#out + 1] = { key = (name:gsub("[^%a]", "")), ids = ids, ink = DH.MORE[#out + 1] } end
    end
    return out
end
--- What stands on this box: your heals, or (`harm`) what you put on an enemy, and what it was read from.
function DH.Mine(sp, harm)
    local sw = NS.RD.Sw
    if DH.sample then return not harm and sp.unit == "player" and DH.sample or NONE, "sample" .. #DH.sample end     -- (the probe's pretend row)
    local sig, fams = DH.Sig()
    if not harm then return sw("hotrow") and DH.Own(sp, fams or NONE) or NONE, sig end
    if not (sw("dotrow") and NS.FA.PairOf(sp)) then return NONE, sig end
    if DH.harmOf ~= DH.sigAt then DH.harmOf, DH.harms = DH.sigAt, DH.Harm() end         -- (read when the heals are: once a second, never in a fight)
    local names = {}
    for i, f in ipairs(DH.harms) do names[i] = f.key for id in pairs(f.ids) do names[i] = names[i] .. id end end
    return DH.harms, table.concat(names, ",")
end
--- How many lines the gap under a health must hold (Ruler.lua, RU.Sizes): 1 = the deck as it always was.
function DH.Lanes()
    if DH.Picked().key ~= "lines" then return 1 end
    local RD, _, fams = NS.RD, DH.Sig()
    local n = RD.Sw("hotrow") and #DH.Own({ ru = true }, fams or NONE) or 0
    return math.max(1, math.min(DH.KEEP, math.max(n, RD.Sw("dotrow") and #DH.Harm() or 0)))
end
--- Two digits in letters this big, with their dark edge, in screen pixels.
function DH.NumWide(size)
    local M = NS.RU.sizes
    DH.wides = DH.wides or {}
    local key = size .. "/" .. M.u
    if not DH.wides[key] then
        local fs = DH.scratch
        if not fs then fs = NS.RD.frame:CreateFontString(nil, "OVERLAY") fs:Hide() DH.scratch = fs end
        fs:SetFont(NS.RU.FONT, size * M.u, "")
        fs:SetText("88")
        local ok, w = pcall(fs.GetStringWidth, fs)
        if not ok or type(w) ~= "number" or (NS.Secret and NS.Secret(w)) or w <= 0 then return size + 6 end
        DH.wides[key] = math.ceil(w / M.u) + 6
    end
    return DH.wides[key]
end
--- How `n` of them fit this box, in screen pixels: { look, n, pic, num, size, dot, dots, wide }.
function DH.Plan(sp, n)
    local RU = NS.RU
    local c, M = sp.ru, RU and RU.sizes
    if not (c and M) or n == 0 then return { n = 0, wide = 0 } end
    n = math.min(n, DH.KEEP)
    local look = DH.Look()
    if look == "lines" then return { look = look, n = math.min(n, M.lanes or 1), wide = 0 } end
    if RU.Small(sp) == 0 then return { n = 0, wide = 0 } end
    local room, big, secs = math.floor(c.w * DH.SHARE), c.under - 2, DH.Rules() ~= nil
    if look == "next" then
        local pic = math.min(M.icon + math.floor(M.icon / 4), big)
        local size = math.max(RU.LEAST, math.min(M.name, pic - 3))
        local num = secs and DH.NumWide(size) or 0
        if pic + num > room then num = 0 end
        local dot = math.max(5, math.floor(pic * 0.4))
        local dots = math.max(0, math.min(n - 1, math.floor((room - pic - num) / (dot + 1))))
        return { look = look, n = 1, pic = pic, num = num, size = size, dot = dot, dots = dots, wide = pic + num + dots * (dot + 1) }
    end
    n = math.min(n, math.floor(room / 13))
    if n == 0 then return { n = 0, wide = 0 } end
    local pic = math.min(M.icon + math.floor(M.icon / 2), big, math.floor(room / n) - 1)
    local size = RU.LEAST
    -- (a number over a small picture hides which spell it is: under twenty pixels the game's sweep tells the time)
    local num = secs and pic >= DH.SEEN and DH.NumWide(size) - 3 or 0
    if num > pic then num = 0 end
    return { look = look, n = n, pic = pic, num = num, size = size, wide = n * (pic + 1) }
end
--- What your heals take of the row at the health's bottom left (screen pixels): a word there starts after it.
function DH.Wide(sp)
    if not (NS.FA and NS.FA.AddSlot) then return 0 end
    return DH.Plan(sp, #DH.Mine(sp)).wide
end

--- The seconds as the game writes them, and their colour; made once.
function DH.Rules()
    if DH.rules == nil then
        local up = Enum and Enum.NumericRuleFormatRounding and Enum.NumericRuleFormatRounding.Up or nil
        DH.rules = NS.TP and NS.TP.Format({ { threshold = 0, step = 1, rounding = up, format = "%.0f" },
                                            { threshold = 60, format = "%.0fm", components = { { div = 60, step = 1, rounding = up } } } }) or false
    end
    return DH.rules or nil
end
function DH.Colours()
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor and Enum and Enum.DurationTextBindingProperty) then return nil end
    local ok, c = pcall(C_CurveUtil.CreateColorCurve)
    if not (ok and c) then return nil end
    if c.SetType and Enum.LuaCurveType then pcall(c.SetType, c, Enum.LuaCurveType.Step) end
    local R, A, I = DH.RED, NS.EN.LINE_NOW, NS.RU.INK
    pcall(c.AddPoint, c, 0, CreateColor(R[1], R[2], R[3], 1))
    pcall(c.AddPoint, c, DH.NOW, CreateColor(A[1], A[2], A[3], 1))
    pcall(c.AddPoint, c, DH.SOON, CreateColor(I[1], I[2], I[3], 1))
    return { curve = c, property = Enum.DurationTextBindingProperty.RemainingDuration }
end
--- A button's inside, made in its creation: the picture, and its seconds on their own dark ground (`beside` it or on it).
function DH.Dress(button, P, beside, M)
    local out, RU = {}, NS.RU
    button.dh = out
    if NS.DC and NS.DC.Dress then NS.DC.Dress(button) end
    if P.num == 0 then return NS.FA.HotIcon(button) end                       -- no room for a number: the game's sweep
    for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do if button[m] then pcall(button[m], button, false) end end
    out.ground = button:CreateTexture(nil, "OVERLAY")
    RU.Fill(out.ground, RU.GROUND)
    out.secs = button:CreateFontString(nil, "OVERLAY", nil, 2)
    out.secs:SetFont(RU.FONT, P.size * M.u, "")
    out.secs:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
    out.secs:SetPoint("CENTER", out.ground, "CENTER", 0, 0)
    if beside then
        out.ground:SetPoint("BOTTOMLEFT", button, "BOTTOMRIGHT", 0, 0)
        out.ground:SetSize(P.num * M.u, P.pic * M.u)
    else
        out.ground:SetPoint("BOTTOM", button, "BOTTOM", 0, M.u)
        out.ground:SetSize(P.num * M.u, (P.size + 1) * M.u)
    end
    local ok, why = pcall(button.SetDurationText, button, out.secs, { textFormatter = DH.Rules(), textColor = DH.Colours() })
    if not ok then
        DH.refused = tostring(why):sub(1, 90)
        out.ground:Hide() out.secs:Hide()
        NS.FA.HotIcon(button)
    end
end
--- One of the others: a small piece of its picture on a dark ground.
function DH.DressDot(button, P, M)
    for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do if button[m] then pcall(button[m], button, false) end end
    pcall(button.SetSize, button, (P.dot + 1) * M.u, (P.dot + 1) * M.u)
    local g = button:CreateTexture(nil, "BACKGROUND")
    g:SetAllPoints(button)
    NS.RU.Fill(g, NS.RU.GROUND)
    local t = button:CreateTexture(nil, "ARTWORK")
    t:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    t:SetSize(P.dot * M.u, P.dot * M.u)
    t:SetTexCoord(0.22, 0.78, 0.22, 0.78)
    pcall(button.SetIcon, button, t)
    button.dot = t
end
--- One line: its bar runs out with the spell.
function DH.DressLine(button, f, M, wide)
    for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do if button[m] then pcall(button[m], button, false) end end
    local bar = CreateFrame("StatusBar", nil, button)
    bar:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    bar:SetSize(wide * M.u, M.edge * M.u)
    bar:SetStatusBarTexture(NS.RD.WHITE)
    local g = bar:CreateTexture(nil, "BACKGROUND")
    g:SetAllPoints(bar)
    NS.RU.Fill(g, NS.RU.GROUND)
    local c = f.ink or DH.INKS[f.key] or DH.MORE[1]
    bar:SetStatusBarColor(c[1], c[2], c[3], 1)
    local way = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
    local ok, why = pcall(button.SetDurationBar, button, bar, way and { direction = way } or nil)
    if not ok then DH.refused = tostring(why):sub(1, 90) bar:Hide() end
    button.bar = bar
end

local function container(host, unit, lvl, point, on, x, y)
    local ok, row = pcall(NS.FA.NewRow, host)
    if not (ok and row) then return nil end
    row:SetSize(1, 1)
    row:SetPoint(point, on, point == "TOPLEFT" and "BOTTOMLEFT" or point, x, y)
    if row.SetFrameLevel then row:SetFrameLevel(lvl) end
    row:SetUnit(unit)
    return row
end
--- The row of one box: `key` = "dh" your heals, "dd" what you put on an enemy. Kept while what it shows holds; a fight keeps it.
function DH.Row(sp, key, fams, sig, filter)
    local FA, RU, h = NS.FA, NS.RU, sp[key]
    local P = sp.unit and #fams > 0 and FA.Available and FA.Available() and FA.AddSlot and DH.Plan(sp, #fams)
    if not P or P.n == 0 then off(h) return false end
    local M, on = RU.sizes, (sp.en and sp.en.bar) or sp.heal
    local full = ("%s|%s|%d|%d|%d|%d|%d|%d|%.4f|%d"):format(sig, P.look, #fams, P.n, P.pic or 0, P.num or 0, P.dots or 0, P.size or 0, M.u, P.look == "lines" and sp.ru.w or 0)
    if h and (h.sig == full or fight()) then
        for _, row in ipairs({ h.row, h.more }) do
            if h.unit ~= sp.unit then pcall(row.SetUnit, row, sp.unit) end
            if row.SetEnabled then pcall(row.SetEnabled, row, true) end
        end
        h.unit = sp.unit
        return true
    end
    if h then off(h) if h.host then h.host:Hide() end sp[key] = nil end
    if fight() then return false end
    local host = CreateFrame("Frame", nil, sp.deckPlate or sp.heal)
    host:SetAllPoints(sp.heal)
    local lvl = sp.heal:GetFrameLevel()
    lvl = (type(lvl) == "number" and lvl or 1) + 6
    host:SetFrameLevel(lvl)
    DH.made = (DH.made or 0) + 1
    h = { sig = full, unit = sp.unit, host = host, slots = {}, look = P.look, plan = P }
    local u = M.u
    local function slot(row, name, ids, dress, w, tall, point, x, y, sort)
        h.slots[name] = FA.AddSlot(row, "BiSDH" .. name .. DH.made, filter, {
            candidateFilters = { includeSpellIDs = ids }, sortMethod = sort,
            initializeFrame = FA.Placed(dress, { w, tall }, point, row, x, y),
        })
    end
    if P.look == "lines" then
        local from = math.floor((M.brk - (P.n * (M.edge + 1) - 1)) / 2)
        h.row = container(host, sp.unit, lvl, "TOPLEFT", on, 0, -from * u)
        if not h.row then return false end
        for i = 1, P.n do
            local f = fams[i]
            slot(h.row, f.key, f.ids, function(b) DH.DressLine(b, f, M, sp.ru.w) end, sp.ru.w * u, M.edge * u, "TOPLEFT", 0, -(i - 1) * (M.edge + 1) * u)
        end
    elseif P.look == "pics" then
        h.row = container(host, sp.unit, lvl, "BOTTOMLEFT", on, 0, 0)
        if not h.row then return false end
        for i = 1, P.n do
            local f = fams[i]
            slot(h.row, f.key, f.ids, function(b) DH.Dress(b, P, false, M) end, P.pic * u, P.pic * u, "BOTTOMLEFT", (i - 1) * (P.pic + 1) * u, 0)
        end
    else
        local all = {}
        for _, f in ipairs(fams) do for id in pairs(f.ids) do all[id] = true end end
        h.row = container(host, sp.unit, lvl + 3, "BOTTOMLEFT", on, 0, 0)
        if not h.row then return false end
        slot(h.row, "Next", all, function(b) DH.Dress(b, P, true, M) end, P.pic * u, P.pic * u, "BOTTOMLEFT", 0, 0, sorter())
        -- THE OTHERS: every one of them small, in the same order; the first is the big one's own, so it stands under that and is not seen
        if P.dots > 0 then
            local more = container(host, sp.unit, lvl, "BOTTOMLEFT", on, (P.pic + P.num - P.dot - 1) * u, 0)
            local ok = more and more.AddAuraGroup and pcall(function()
                local A = AnchorUtil
                more:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
                more:SetFlowLayoutGrowthDirection(A.FlowDirection.Right, A.FlowDirection.Up)
                more:AddAuraGroup("BiSDHmore" .. DH.made, filter, {
                    maxFrameCount = P.dots + 1, candidateFilters = { includeSpellIDs = all }, sortMethod = sorter(),
                    layout = { elementWidth = (P.dot + 1) * u, elementHeight = (P.dot + 1) * u },
                    initializeFrame = function(b) DH.DressDot(b, P, M) end,
                })
            end)
            if ok then h.more = more elseif more then DH.refused = "the game would not line up the others" pcall(more.SetEnabled, more, false) end
        end
    end
    for _, row in ipairs({ h.row, h.more }) do
        if row.SetEnabled then pcall(row.SetEnabled, row, true) end
        if row.UpdateAllAuras then pcall(row.UpdateAllAuras, row) end
    end
    sp[key] = h
    return true
end
function DH.Rule(sp)
    local a = DH.Row(sp, "dh", select(1, DH.Mine(sp)), select(2, DH.Mine(sp)), "HELPFUL" .. (DH.sample and "" or "|PLAYER"))
    if NS.FA.PairOf(sp) then DH.Row(sp, "dd", select(1, DH.Mine(sp, true)), select(2, DH.Mine(sp, true)), "HARMFUL|PLAYER") end
    return a
end

-- the two switches and the look (Radar.lua's list; the settings window's line = Pages.lua's "hotlook")
do
    local RD = NS.RD
    if RD and RD.SW then
        local at = #RD.SW + 1
        for i, s in ipairs(RD.SW) do if s.key == "timeline" then at = i + 1 end end
        table.insert(RD.SW, at, { key = "hotrow", group = "LOOK", name = "Your heals over time", layout = true,
            tip = "Each box shows your own heals over time on them. Next to end: one picture with its seconds, the others small beside it. Every one: a picture each. Lines: a line each under the health." })
        table.insert(RD.SW, at + 1, { key = "dotrow", group = "LOOK", name = "Your damage over time", layout = true,
            tip = "The same on your target: what you put on it that runs, like Moonfire, Rip, Corruption or Flame Shock. Only yours, in the same look." })
        RD.SW_AFTER = RD.SW_AFTER or {}
        RD.SW_AFTER.hotrow = function(p, y, font)
            return RD.ChoiceRow(p, y, font, DH.LOOKS, DH.Picked, DH.SetLook)
        end
        local listed = RD.SwInList
        function RD.SwInList(s)                                                  -- (the old deck has its one way; a class without any: no switch)
            if s.key == "hotrow" and (NS.RU.old or #(NS.FA.Hots and NS.FA.Hots() or NONE) == 0) then return false end
            if s.key == "dotrow" and (NS.RU.old or not DH.HARM[UnitClass and NS.Plain(select(2, NS.UnitClass("player"))) or ""]) then return false end
            return listed(s)
        end
        -- in the lines look a druid's own line is one of the lines: not a second time
        local lineFor = RD.LineFor
        if lineFor then
            function RD.LineFor(...)
                local at2, len, lead, kind = lineFor(...)
                if kind == "swift" and RD.Sw("hotrow") and DH.Look() == "lines" then return nil end
                return at2, len, lead, kind
            end
        end
    end
end
--- A row of words under a switch, one of them lit: `list` = { { key, word } }, `now()` = the one that is on, `set(key)`.
function NS.RD.ChoiceRow(p, y, font, list, now, set)
    local RD = NS.RD
    local h, w = RD.SW_ROW_H or 18, (RD.SW_W or 200) - 8
    local row = CreateFrame("Frame", nil, p)
    row:SetPoint("TOPLEFT", p, "TOPLEFT", 4, y)
    row:SetSize(w, h)
    row.b = {}
    function row:Paint()
        local is = now()
        for i, b in ipairs(self.b) do
            local on = list[i] == is
            b.text:SetTextColor(on and 1 or 0.55, on and 1 or 0.6, on and 1 or 0.62, 1)
            b.under:SetShown(on)
        end
    end
    local x = 24
    for i, g in ipairs(list) do
        local b = CreateFrame("Button", nil, row)
        b.text = b:CreateFontString(nil, "OVERLAY")
        b.text:SetFont(font, 10, "")
        b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.text:SetText(g.word)
        local ok, tw = pcall(b.text.GetStringWidth, b.text)
        tw = math.min(ok and type(tw) == "number" and tw > 0 and tw or 60, (w - 24) / 3 + 8)
        b:SetPoint("LEFT", row, "LEFT", x, 0)
        b:SetSize(tw + 4, h)
        x = x + tw + 10
        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetAllPoints(b)
        b.hl:SetColorTexture(1, 1, 1, 0.14)
        b.under = b:CreateTexture(nil, "ARTWORK")
        b.under:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 1)
        b.under:SetSize(tw, 1)
        b.under:SetColorTexture(1, 1, 1, 0.8)
        b:SetScript("OnClick", function() set(g.key) row:Paint() end)
        row.b[i] = b
    end
    row:Paint()
    return y - h, row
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
        if next(ids) ~= nil then out[#out + 1] = { key = key, ids = ids, word = show, lead = RD.CueLead(show), col = col, pic = NS.CU and NS.CU.PicName and NS.CU.PicName(col) or nil } end
    end
    put("rip", RD.RIPTIDE, RD.CUE_WORD.rip, "rip")
    for _, d in ipairs(RD.CUE_DEFS) do if not d.gate then put(d.key, d.cast, d.show, d.sw) end end      -- (Swiftmend asks its cooldown too: ours alone)
    return out
end
--- The word as it fits the box: { text, size, wide, secs }.
function DH.CueWord(at, host, word, pic)
    local RU = NS.RU
    local tex = pic and NS.RD.SpellTex(pic)
    local fs = DH.scratch
    if not fs then fs = host:CreateFontString(nil, "OVERLAY") fs:Hide() DH.scratch = fs end
    if tex then                                                    -- its picture: the letters are the seconds alone
        fs:SetFont(RU.FONT, at.size, "")
        fs:SetText("88")
        local ok, w = pcall(fs.GetStringWidth, fs)
        local fits = ok and type(w) == "number" and at.pic + 3 * at.m.u + w <= at.room
        return { text = "", size = at.size, wide = fits and w or 0, secs = fits, tex = tex, pic = at.pic }
    end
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
    local points = { { threshold = 0, step = 1, rounding = up, format = w.tex and "%.0f" or w.text .. " %.0f" }, { threshold = NS.EN.LINE_SECS, format = w.tex and " " or w.text } }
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
    if w.tex then
        out.pic = hold:CreateTexture(nil, "ARTWORK")
        out.pic:SetTexture(w.tex)
        out.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        out.pic:SetSize(w.pic, w.pic)
        out.pic:SetPoint("LEFT", hold, "LEFT", -3 * M.u, 0)
        out.word:ClearAllPoints()
        out.word:SetPoint("LEFT", out.pic, "RIGHT", 3 * M.u, 0)
        out.ground:SetSize(w.pic + (w.secs and w.wide + 7 * M.u or 2 * M.u), w.pic + 2 * M.u)
    end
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
        parts[i] = q.key .. table.concat(ids, ",") .. "/" .. q.lead .. "/" .. (q.pic or "")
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
        local w = DH.CueWord(at, host, q.word, q.pic)
        h.slots[q.key] = FA.AddSlot(row, "BiSHC" .. q.key .. DH.made, "HELPFUL|PLAYER", {
            candidateFilters = { includeSpellIDs = q.ids },
            initializeFrame = FA.Placed(function(button) DH.CueDress(button, sp, q, w, M, lvl + #list - i) end,
                { at.room, (w.tex and w.pic or w.size) + 2 * M.u }, "LEFT", on, at.x, at.y),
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
