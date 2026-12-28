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
        -- the first family the rightmost: slot i sits (i - 1) icons in from the row's right end
        h.slots[f.key] = FA.AddSlot(row, "BiSDH" .. f.key .. DH.made, "HELPFUL|PLAYER", {
            candidateFilters = { includeSpellIDs = f.ids },
            initializeFrame = sp.ru and FA.Placed(dress, px, "TOPLEFT", row, (i - 1) * (px + NS.RU.sizes.u), 0)
                or FA.Placed(dress, px, "TOPRIGHT", row, -(i - 1) * (px + DH.GAP), 0),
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
