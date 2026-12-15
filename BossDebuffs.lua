--[[ BiSHealing / BossDebuffs.lua (NS.BD) - A BOSS'S DEBUFF ON THE DECK BOX (13 Dec 2026).

  Arn, 13 Dec, after the first raids: "there were a lot of boss debuffs that did not show up in the frames". They could
  not: the deck showed a debuff only when YOUR cure removes it (Auras.lua) or when its id is on our own list
  (DebuffCues.lua) - 10 of the 85 boss debuffs the Fojji raid packs name for Onyxia, Barrow Deeps and Hyjal. His pick of
  three (https://claude.ai/artifact/1ahNT5ErxJLH3eh5kNDWEw): C, "one big icon on the bar" - under the bar is where the
  click things live.

  NO LIST. The Fojji packs' own debuff icons (studied learn only, his ForeverAuras save) ask the game for every HARMFUL
  aura that a player did NOT cast (`isFromPlayerOrPlayerPet = false`) - whatever a boss or a mob put on someone. We ask
  the same: one AuraContainer per box, one slot, the client picks the aura and draws its icon, its countdown sweep and its
  stacks; nothing here reads an aura, in a fight or out. The newest one shows (sorted by the order applied, reversed).
  ForeverAuras says the game's "important" classification is empty on Forever, so the other two roads (`boss` =
  isBossAura, `prio` = isPriorityAura) are only there to try live: `/bish bossdebuff boss|prio|npc`.

  WHERE: centred on the health bar, the bar's height less 4 (BD.PX_MIN..BD.PX_MAX), a thin red edge. Under the cue words
  (CURE, HEAL PAST ... sit over it - an instruction wins), over the dead mark. Nothing on it takes a click: a click on
  the box still heals. Only inside a dungeon or a raid (BD.WHERE) - the open world's Dazed and Sunder Armor stay off.

  SWITCH: "Boss debuffs" (bossdebuff, group BOSS), off until ticked. Off = no container is even built.
  COST: one container per box, built once (and again only when the bar's size or the road changes, out of a fight); a
  repaint of a built box = a handful of calls. Two zone events, always on (they only set BD.inside).
  UNTESTED LIVE: that `false` in a candidate filter means "not from a player" (ForeverAuras passes it that way), that the
  reversed order shows the newest, and how an icon reads on a 10/20/40 raid box. ]]
local _, NS = ...
local RD, EN = NS.RD, NS.EN
if not (RD and EN) then return end
local BD = {}
NS.BD = BD

BD.PX_MIN, BD.PX_MAX = 12, 24       -- the icon's size: the bar's height less 4, kept inside these
BD.EDGE = RD.ATTN_RED or { 1.00, 0.15, 0.15, 1 }     -- the deck's red -- art
BD.WHERE = { party = true, raid = true }             -- IsInInstance's kinds it draws in
BD.ROADS = {                                         -- the candidate filter each road hands the client
    npc  = { isFromPlayerOrPlayerPet = false },      -- not cast by a player: a boss's, a mob's (the Fojji packs' road)
    boss = { isBossAura = true },                    -- the game's boss mark
    prio = { isPriorityAura = true },                -- the game's "important debuff" mark
}
BD.ROAD_ORDER = { "npc", "boss", "prio" }

table.insert(RD.SW, (function()
    local at
    for i, s in ipairs(RD.SW) do if s.key == "bosswarn" or s.group == "DEAD" or s.group == "CLASS ROW" then at = i end end
    return (at or #RD.SW) + 1
end)(), { key = "bossdebuff", group = "BOSS", name = "Boss debuffs", off = true,
    tip = "In a dungeon or a raid, a debuff a boss or a mob put on someone shows as one big icon in the middle of their bar (the newest one), with the game's own countdown. No list to keep up: the game picks it." })
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.bossdebuff = true

local function db()
    local d = NS.DB and NS.DB()
    if not d then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    return d.radar
end
local function fight() return InCombatLockdown and InCombatLockdown() and true or false end

function BD.On() return (RD.Sw and RD.Sw("bossdebuff")) and true or false end

--- The road: "npc" unless another was chosen.
function BD.Road()
    local r = db().bdRoad
    return BD.ROADS[r] and r or "npc"
end
function BD.SetRoad(r)
    if not BD.ROADS[r] then return false end
    db().bdRoad = (r ~= "npc") and r or nil
    BD.Reset()
    return true
end

--- A copy of the road's filter (the client may keep what it is handed).
function BD.Filters(road)
    local out = {}
    for k, v in pairs(BD.ROADS[road] or BD.ROADS.npc) do out[k] = v end
    return out
end

--- Inside a dungeon or a raid? IsInInstance is plain; kept in BD.inside by the zone events below.
function BD.Inside()
    if not IsInInstance then return false end
    local ok, inside, kind = pcall(IsInInstance)
    return (ok and inside and BD.WHERE[kind]) and true or false
end
BD.inside = false

--- The icon's size for a box: its bar's height less 4.
function BD.Px(sp)
    local bar = (sp.en and sp.en.bar) or sp.heal
    local h = bar and bar.GetHeight and bar:GetHeight()
    if type(h) ~= "number" or h <= 0 then h = BD.PX_MAX + 4 end
    return math.max(BD.PX_MIN, math.min(BD.PX_MAX, math.floor(h - 4)))
end

local function off(b)
    if b and b.row and b.row.SetEnabled then pcall(b.row.SetEnabled, b.row, false) end
end

--- The icon: the aura's own art (DebuffCues' dress: a texture handed to the client), a red edge round it, the client's
--- countdown sweep (FA.HotIcon) and the stack count the client writes.
local function dress(button)
    local DC, FA = NS.DC, NS.FA
    if DC and DC.Dress then DC.Dress(button) end
    pcall(function()
        local edge = button:CreateTexture(nil, "BORDER")            -- over the dark ground, under the icon (inset 1)
        edge:SetAllPoints(button)
        edge:SetColorTexture(BD.EDGE[1], BD.EDGE[2], BD.EDGE[3], BD.EDGE[4] or 1)
        button.bdEdge = edge
    end)
    if FA and FA.HotIcon then FA.HotIcon(button) end
    if type(button.SetApplicationCount) == "function" then
        pcall(function()
            local fs = button:CreateFontString(nil, "OVERLAY")
            if fs.SetFont then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE") end
            fs:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
            if button.SetApplicationCount(button, fs) ~= false then button.bdCount = fs end
        end)
    end
end

--- One box's icon: built for its unit, size and road; kept while they hold (a fight keeps what it has).
function BD.Arm(sp)
    local FA = NS.FA
    local b = sp and sp.bd
    if not (sp and sp.heal and sp.unit and sp.en and sp.en.bar and BD.On() and BD.inside
            and FA and FA.Available and FA.Available() and FA.AddSlot) then
        off(b)
        return false
    end
    local road, px = BD.Road(), BD.Px(sp)
    local sig = road .. "|" .. px
    if b and b.row and (b.sig == sig or fight()) then
        if b.unit ~= sp.unit then pcall(b.row.SetUnit, b.row, sp.unit) b.unit = sp.unit end
        if b.row.SetEnabled then pcall(b.row.SetEnabled, b.row, true) end
        return true
    end
    off(b)
    local bar, host = sp.en.bar, sp.en.box or sp.heal
    local okR, row = pcall(CreateFrame, "AuraContainer", nil, host, "CustomAuraContainerTemplate")
    if not (okR and row) then sp.bd = nil return false end
    row:SetSize(px, px)
    row:SetPoint("CENTER", bar, "CENTER", 0, 0)
    local lvl = bar.GetFrameLevel and bar:GetFrameLevel()
    if type(lvl) == "number" and row.SetFrameLevel then row:SetFrameLevel(lvl + 6) end   -- over the dead mark, under the words
    row:SetUnit(sp.unit)
    BD.made = (BD.made or 0) + 1
    local key = "BiSBD" .. BD.made
    local sortM = AuraContainerSortMethod and AuraContainerSortMethod.AuraInstanceIDOnly
    local slot = FA.AddSlot(row, key, "HARMFUL", {
        candidateFilters = BD.Filters(road),
        sortMethod = sortM,
        initializeFrame = FA.Placed(dress, px, "CENTER", row, 0, 0),
    })
    -- the newest first: the order applied, reversed (UNTESTED LIVE which way round the client counts)
    if sortM and row.SetAuraSlotSortMethod and AuraContainerSortDirection then
        pcall(row.SetAuraSlotSortMethod, row, key, sortM, AuraContainerSortDirection.Reverse)
    end
    b = { sig = sig, unit = sp.unit, row = row, slot = slot, key = key, px = px, road = road }
    sp.bd = b
    if not slot then BD.refused = true end
    if row.SetEnabled then pcall(row.SetEnabled, row, true) end
    if row.UpdateAllAuras then pcall(row.UpdateAllAuras, row) end
    return true
end

function BD.Paint(sp, shown)
    if not sp then return end
    if not (shown and sp.unit) then off(sp.bd) return end
    if not sp.bd and not (BD.inside and BD.On()) then return end         -- lean: nothing built, nothing to say
    BD.Arm(sp)
end

--- Every box builds its icon again at its next repaint (a new road) - out of a fight.
function BD.Reset()
    if fight() then return false end
    for _, sp in ipairs(RD.spokes or {}) do
        off(sp.bd)
        sp.bd = nil
    end
    return true
end

--- /bish bossdebuff: what it is doing, in one line.
function BD.Status()
    local n = 0
    for _, sp in ipairs(RD.spokes or {}) do if sp.bd then n = n + 1 end end
    return ("boss debuffs %s, road %s, %s, %d box(es) built%s"):format(BD.On() and "on" or "off", BD.Road(),
        BD.inside and "in a dungeon/raid" or "outside (draws only in a dungeon or a raid)", n,
        BD.refused and ", the client refused a slot" or "")
end

-- the zone: in or out of a dungeon / raid (the next repaint builds or stops the icons)
BD.ev = CreateFrame("Frame")
BD.ev:SetScript("OnEvent", function()
    BD.inside = BD.Inside()
    for _, sp in ipairs(RD.spokes or {}) do if sp.bd and not BD.inside then off(sp.bd) end end
end)
pcall(BD.ev.RegisterEvent, BD.ev, "PLAYER_ENTERING_WORLD")
pcall(BD.ev.RegisterEvent, BD.ev, "ZONE_CHANGED_NEW_AREA")

-- ride on the deck's repaints (DeckHots' road); a switch flipped stops the icons at once
do
    if not EN.__bdWrapped then
        EN.__bdWrapped = true
        local paint = EN.Paint
        if paint then EN.Paint = function(sp, ...) local r = paint(sp, ...) BD.Paint(sp, r) return r end end
    end
    if RD.SwApply and not RD.__bdWrapped then
        RD.__bdWrapped = true
        local swApply = RD.SwApply
        function RD.SwApply(...)
            local r = swApply(...)
            if not BD.On() then for _, sp in ipairs(RD.spokes or {}) do off(sp.bd) end end
            return r
        end
    end
end
