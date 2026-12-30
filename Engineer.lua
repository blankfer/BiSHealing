--[[
  BiSHealing :: Engineer.lua - THE ENGINEER'S BOXES ARE HEALTH BARS (12 Nov 2026).

  Arn: "engineer view for friendly boxes can we get rid of the icons inside the box and make them actual health bars class
  coded and figure out a over heal los range indicator?"

  The engineer's console (Radar.lua, RD.Console) places the radar's own secure heal pips on a grid. In the console only,
  each pip shows a HEALTH BAR instead of its role glyph:
    * the bar: a plain StatusBar inside the pip (never the secure pip itself), handed UnitHealthMax / UnitHealth untouched
      - the client scales it, the addon never learns either number (the grid's own bargain) - in the grid's class colour
      (FG.CLASS_COLOR), the grid's dead red when dead; the glyph faces hide (RD.PaintHeal still colours them, unseen);
    * RANGE: the grid's own dimming (FG.PaintRange on the box - a plain answer, else the client's ternary on a secret one),
      every radar tick while the console shows (RD.Look), and when a unit crosses the line (UNIT_IN_RANGE_UPDATE);
    * LOS / RANGE on a failed click: the click word (RD.HeardError) in the MIDDLE of the box, as on the grid;
    * INCOMING (Arn, 12 Nov: "engineer still missing the incoming heal mechanic"): heals on their way, as on the grid -
      UnitGetIncomingHeals handed untouched to a bar that starts where their health ends, in the cockpit's incoming cyan,
      on the health events and UNIT_HEAL_PREDICTION (heard only while the console shows);
    * OVERHEAL: while you hover, your hover heal as a paler GHOST right after the incoming - as long as the heal is,
      cut off at the box's edge (the client draws the heal against their max, a secret) - and OVER/H under the box when
      more than half would be wasted (Overheal.lua). Gone while your own cast is in the air (it is incoming then).
  On the radar nothing changes: the bars hide, the glyphs come back, the click word goes back under the pip.
  Cost: health on its events (one unit), range on the radar's half-second tick while the console shows.
]]
local ADDON, NS = ...
NS = NS or {}

local EN = {}
NS.EN = EN

EN.BG = { 0.04, 0.05, 0.06, 0.92 }       -- the empty part of a box
EN.INCOMING = { 0.22, 0.80, 1.00, 0.60 } -- heals on their way: the cockpit grid's own cyan (FG.COCKPIT.incoming)
EN.GHOST = { 0.22, 0.80, 1.00, 0.28 }    -- your hover heal: the same cyan, fainter - "this is what it would add"
-- THE OVERHEAL IN THE BOX (Arn, 12 Nov, with a screenshot of the grid's magenta: "in this grid this is the overheal can we
-- show that and the overheal word on the engineer?"): the grid's own band (Grid.lua, f.overheal) - a bar as wide as the
-- box filling LEFTWARDS from its right edge by the heals on their way, masked to their filled health, so only the part
-- over their health shows: the heal that lands on nobody. A second, fainter one carries on leftwards from it by your
-- hover heal: what YOUR heal would waste on top. Nothing compared; the client does the geometry. A MASK, not a clip:
-- a clip anchored to a secret-sized fill draws nothing (the grid's 8 Oct lesson).
EN.OVER = { 1.00, 0.12, 0.85, 0.95 }      -- the grid's classic overheal magenta (FG.OVERHEAL), the colour Arn showed
EN.OVER_HOVER = { 1.00, 0.12, 0.85, 0.45 }
EN.FALLBACK = { 0.20, 0.70, 0.30 }       -- a class the client will not say
EN.PET = { 0.55, 0.78, 0.35 }            -- a pet's box (the deck, 15 Nov): moss green, with the paw on its name line
EN.TEX = "Interface\\Buttons\\WHITE8X8"

-- ONE PLACE FOR EVERY ALERT (Arn, 12 Nov: "for the engineering since we are cramped for space, we can move all the alerts
-- for all players to the same space in the header?" - "so all stacked in the header LOS RANGE OVERHEAL"): whoever they are
-- about, they show in the console's top strip (RD.CON.pad + head, where only the class and view buttons sit, at the
-- right), in THREE BOXES (Arn: "oh thats right we can have 3 boxes" - "because a hover can show a los and overheal at
-- the same time"): LOS, RANGE, OVER/H, each its own dim empty box (the console's own look), lit by its word. Only one box
-- is under the mouse at a time, so the box you are on is whose it is.
EN.HEAD = { { key = "los", x = 0, w = 34 }, { key = "range", x = 38, w = 58 }, { key = "over", x = 100, w = 62 } }
EN.HEAD_H = 16

-- THE DECK'S BOXES, BIGGER (Arn, 15 Nov: "the los is a bit big if we have to go a little taller we can do that to
-- accommodate make sure they are centered"): the word keeps its size; its box grows round it, the strip taller.
-- FIVE BOXES AT THE DECK'S OWN WIDTH (16 Nov 2026): loss of control and the Riptide bar joined; the three word boxes a
-- little narrower, so all five fit the deck's own width without shrinking (a narrower window still scales them, EN.Heads)
-- THREE LETTERS EACH (Arn, 16 Nov: "some of those boxes are bigger than the actual things it prints LOS RNG OVH maybe we
-- can save space too"): the word boxes sized to their three letters
EN.HEAD_DECK = { { key = "los", x = 0, w = 34 }, { key = "range", x = 37, w = 34 }, { key = "over", x = 74, w = 36 },
                 { key = "cc", x = 113, w = 82 },    -- the fourth box, loss of control (EN.LossPaint)
                 { key = "rip", x = 198, w = 134 } } -- the Riptide bar: six squares the size of the deck's icons (EN.RipPaint)
-- (party mana lives in the fuel strip since 16 Nov - Arn: "we already have our mana bar up top, maybe we use that instead so
-- the los row is not too busy" - EN.ManaHost)
-- ONE ICON SIZE (Arn, 16 Nov: "whatever size we use on the interrupts and bottom shelf lets use that for the riptide box
-- up top ... make them fit that icon tallness"): the strip is the icons' 22 px tall, and the Riptide bar is six 22 px
-- squares (6 x 22 + its 2 px edge), its Riptide icon as big as the kick and the tools
EN.HEAD_DECK_H = 22
-- THE BAR IS GONE WHERE THE LINE STANDS (27 Dec 2026, Arn: "we can remove the top bar now that there is a line on the
-- frame"): with "Time on the box" on, the fifth box is only the place Revelation's CRIT shows in - no edge, no bar, as wide
-- as the badge. Switched off, the synergy bar is back.
EN.HEAD_LINE = { EN.HEAD_DECK[1], EN.HEAD_DECK[2], EN.HEAD_DECK[3], EN.HEAD_DECK[4], { key = "rip", x = 198, w = 40 } }
--- Does the synergy bar stand on top (nobody sees the time on the boxes then)?
--- On the new deck never (28 Dec 2026, his first look at the set-up: it came back over the question, because "only names and
--- health" has the line switched off): the switch off = no time at all.
function EN.BarUp()
    local RD = NS.RD
    if NS.RU and NS.RU.On() then return false end
    return not (RD and RD.Sw and RD.Sw("timeline"))
end
--- The boxes and their height for the surface showing now: the deck's bigger ones, else the console's / radar's.
function EN.Heads()
    local RD = NS.RD
    if RD and RD.Deck and RD.Deck() then
        -- a narrow window (16 Nov 2026, down to Ellesmere's width): the three boxes shrink to fit beside the switches button
        local room = (tonumber(RD.deckInnerW) or 999) - 18
        local set = EN.BarUp() and EN.HEAD_DECK or EN.HEAD_LINE
        local full = set[#set].x + set[#set].w
        if room >= full then return set, EN.HEAD_DECK_H end
        local k = math.max(0.3, room / full)
        EN.headNarrow = EN.headNarrow or {}
        for i, h in ipairs(set) do
            local n = EN.headNarrow[i] or {}
            n.key, n.x, n.w = h.key, math.floor(h.x * k), math.floor(h.w * k)
            EN.headNarrow[i] = n
        end
        return EN.headNarrow, EN.HEAD_DECK_H
    end
    return EN.HEAD, EN.HEAD_H
end

local function headSlot(kind)
    local list = EN.Heads()
    for _, h in ipairs(list) do if h.key == kind then return h end end
    return list[1]
end

--- Where the alerts live now: the console's top strip, or on the radar the BLACK BOX's bottom row (Arn, 12 Nov: "find a
--- better place for the overheal los and range bars, the black box has a huge chat bot for the code mayeb we can use that
--- space" - the row the code screen sat in; BlackBox.lua puts the screen up over them only while a code is typed).
--- With no black box rail, the radar square's top-left corner. Answers the frame, the boxes' left edge, their middle's y.
function EN.Where()
    local RD = NS.RD
    if not RD then return UIParent, 8, -11 end
    if RD.Console and RD.Console() then
        local C = RD.CON or {}
        local pad = C.pad or 8
        local head = (RD.Deck and RD.Deck() and RD.DeckHead and RD.DeckHead()) or C.head or 14   -- the deck's strip is taller
        return RD.frame or UIParent, pad, -((pad + head) / 2)
    end
    -- the rail itself, shown or not yet: the radar's layout runs just before the view switch shows it
    local bb = RD.bbRail
    local row = bb and bb.row
    if row then
        local h = row.GetHeight and row:GetHeight()
        return row, 0, -((type(h) == "number" and h > 0 and h or 18) / 2)
    end
    return RD.frame or UIParent, 8, -11
end

--- An alert's spot ("los", "range" or "over"): point, relative frame, relative point, x, y. LOS and RANGE are centred in
--- their box; OVER/H's clipping window starts at its box's left edge (the word hangs 4 px in).
function EN.HeadSpot(kind, sp)
    if NS.RU and NS.RU.On() and NS.RU.sizes then return NS.RU.Spot(kind, sp) end
    -- the alert boxes switched off (16 Nov 2026): the word shows on the box it is about
    local RD = NS.RD
    if sp and sp.heal and RD and RD.Deck and RD.Deck() and RD.Sw and not RD.Sw("alerts") then
        if kind == "over" then return "LEFT", sp.heal, "LEFT", 2, 0 end
        return "CENTER", sp.heal, "CENTER", 0, 0
    end
    local f, x0, y = EN.Where()
    local h = headSlot(kind)
    if kind == "over" then return "LEFT", f, "TOPLEFT", x0 + h.x, y end
    return "CENTER", f, "TOPLEFT", x0 + h.x + h.w / 2, y
end

--- The three empty boxes, on the surface showing now: the console's own layer, or the radar's gauge rail (each hides
--- with its surface). Answers that surface's boxes.
function EN.HeadBoxes()
    local RD = NS.RD
    if not RD then return nil end
    local con = RD.Console and RD.Console()
    local bb = RD.bbRail
    local parent = con and RD.conLayer or (not con and (bb or RD.frame)) or nil
    if not parent then return nil end
    local key = con and "heads" or "radarHeads"
    EN[key] = EN[key] or {}
    local set = EN[key]
    local deck = con and RD.Deck and RD.Deck() and RD.Sw
    local function wanted(key)                       -- the switches: LOS / RANGE / OVER together, loss of control its own
        if not deck then return key ~= "cc" and key ~= "rip" end
        if key == "cc" then return RD.Sw("cc") end
        if key == "rip" then return EN.SynergyKnown() end
        return RD.Sw("alerts")
    end
    local f, x0, y = EN.Where()
    local dim = RD.DIM or { 0.22, 1.00, 0.53, 0.4 }
    local list, H = EN.Heads()
    for _, h in ipairs(list) do
        local q = set[h.key]
        if not q then
            q = CreateFrame("Frame", nil, parent)
            q.edges = {}
            for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
                local t = q:CreateTexture(nil, "BORDER")
                t:SetColorTexture(dim[1], dim[2], dim[3], dim[4] or 1)
                if side == "TOP" or side == "BOTTOM" then
                    t:SetPoint(side .. "LEFT", q, side .. "LEFT") t:SetPoint(side .. "RIGHT", q, side .. "RIGHT") t:SetHeight(1)
                else
                    t:SetPoint("TOP" .. side, q, "TOP" .. side) t:SetPoint("BOTTOM" .. side, q, "BOTTOM" .. side) t:SetWidth(1)
                end
                q.edges[#q.edges + 1] = t
            end
            set[h.key] = q
        end
        q:SetSize(h.w, H)
        q:ClearAllPoints()
        q:SetPoint("CENTER", f, "TOPLEFT", x0 + h.x + h.w / 2, y)
        q:SetShown(wanted(h.key))
        if h.key == "rip" then for _, t in ipairs(q.edges) do t:SetShown(EN.BarUp()) end end
        if h.key == "cc" then                         -- a click says it again (EN.LossSay): a plain frame, fine in a fight
            if not q.saysOnClick then
                q:SetScript("OnMouseDown", function() EN.LossSay("click") end)
                q.saysOnClick = true
            end
            q:EnableMouse(deck and RD.Sw("ccsay") and true or false)
        end
    end
    for key, q in pairs(set) do                       -- a box this surface does not list (the cc box off the deck)
        local listed = false
        for _, h in ipairs(list) do if h.key == key then listed = true end end
        if not listed then q:Hide() end
    end
    if con and NS.RU and NS.RU.On() then NS.RU.Heads(set) end
    if set.cc and set.cc:IsShown() then EN.LossPaint() end
    if set.rip and set.rip:IsShown() then EN.RipPaint() end
    if not con then
        EN.TintRadarHeads()
        -- the black box's screen may be up (a code being typed): the boxes wait under it
        local NB = NS.BB
        EN.ShowRadarHeads(not (NB and NB.ScreenUp and NB.ScreenUp()))
    end
    return set
end

--- The radar's boxes shown or put away (the black box's screen takes their row while a code is typed).
function EN.ShowRadarHeads(show)
    for _, q in pairs(EN.radarHeads or {}) do if show then q:Show() else q:Hide() end end
end

-- THE RADAR'S BOXES IN THE SHIP'S COLOURS (Arn, 12 Nov, a screenshot of green boxes on the purple radar: "same color theme
-- please"): edged like the readout box beside the tape - the ship's accent - a little dimmer, as empty boxes are. The
-- console keeps its own green (its squares are green). Repainted when the ship changes (RD.ApplyShip).
EN.RADAR_HEAD_A = 0.55

--- The radar's alert boxes edged in the ship's accent.
function EN.TintRadarHeads()
    local RD = NS.RD
    local A = (RD and RD.ship and RD.ship.accent) or (RD and RD.SHIPS and RD.SHIPS[1] and RD.SHIPS[1].accent)
    if not (A and EN.radarHeads) then return false end
    for _, q in pairs(EN.radarHeads) do
        for _, t in ipairs(q.edges or {}) do t:SetColorTexture(A[1], A[2], A[3], EN.RADAR_HEAD_A) end
    end
    return true
end

--- A click word on a pip (RD.HeardError): into its own box - LOS or RANGE - on whichever surface shows.
function EN.PlaceWord(sp, word)
    local RD = NS.RD
    if not (RD and RD.On and RD.On() and sp and sp.los) then return false end
    sp.los:ClearAllPoints()
    sp.los:SetPoint(EN.HeadSpot(word == "RANGE" and "range" or "los", sp))
    return true
end

local function secret(v) return NS.Secret and NS.Secret(v) or false end
local function plain(v) if v == nil or secret(v) then return nil end return v end
local function console()
    local RD = NS.RD
    return RD and RD.On and RD.On() and RD.Console and RD.Console() or false
end
EN.Console = console

--- A pip's box: a plain frame over the pip (inset a pixel, so the console's square edge shows), clipping its own bars.
function EN.Box(sp)
    if sp.en then return sp.en end
    local b = sp.heal
    if not b then return nil end
    local e = {}
    local box = CreateFrame("Frame", nil, b)
    box:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    box:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    box:SetClipsChildren(true)
    if box.SetFrameLevel and b.GetFrameLevel then
        local lvl = b:GetFrameLevel()
        if type(lvl) == "number" then box:SetFrameLevel(lvl + 1) end   -- under the dispel chips (pip + 3)
    end
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetColorTexture(EN.BG[1], EN.BG[2], EN.BG[3], EN.BG[4])
    e.bg = bg
    local bar = CreateFrame("StatusBar", nil, box)
    bar:SetAllPoints(box)
    bar:SetStatusBarTexture(EN.TEX)
    -- heals on their way: as wide as the box, starting where their health ends; the box clips what runs past its edge
    local inc = CreateFrame("StatusBar", nil, box)
    local fill = bar:GetStatusBarTexture()
    inc:SetPoint("TOPLEFT", fill, "TOPRIGHT", 0, 0)
    inc:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT", 0, 0)
    inc:SetStatusBarTexture(EN.TEX)
    inc:SetStatusBarColor(EN.INCOMING[1], EN.INCOMING[2], EN.INCOMING[3], EN.INCOMING[4])
    inc:SetMinMaxValues(0, 1)
    inc:SetValue(0)
    -- the ghost: the same, starting where the heals on their way end
    local ghost = CreateFrame("StatusBar", nil, box)
    local incFill = inc:GetStatusBarTexture()
    ghost:SetPoint("TOPLEFT", incFill, "TOPRIGHT", 0, 0)
    ghost:SetPoint("BOTTOMLEFT", incFill, "BOTTOMRIGHT", 0, 0)
    ghost:SetStatusBarTexture(EN.TEX)
    ghost:SetStatusBarColor(EN.GHOST[1], EN.GHOST[2], EN.GHOST[3], EN.GHOST[4])
    ghost:Hide()
    box:Hide()
    -- the overheal: the filled health is a mask's shape; the bands fill leftwards from the box's right edge
    local cur = CreateFrame("Frame", nil, box)
    cur:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
    cur:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
    local mask = bar.CreateMaskTexture and bar:CreateMaskTexture() or nil
    if mask then
        mask:SetAllPoints(cur)
        mask:SetTexture(EN.TEX, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "NEAREST")
    end
    local function band(c, anchor, point)
        local o = CreateFrame("StatusBar", nil, bar)
        o:SetPoint("TOPRIGHT", anchor, point, 0, 0)
        o:SetStatusBarTexture(EN.TEX)
        o:SetStatusBarColor(c[1], c[2], c[3], c[4])
        if o.SetReverseFill then o:SetReverseFill(true) end
        o:SetMinMaxValues(0, 1)
        o:SetValue(0)
        if o.SetFrameLevel and bar.GetFrameLevel then
            local lvl = bar:GetFrameLevel()
            if type(lvl) == "number" then o:SetFrameLevel(lvl + 3) end
        end
        local t = o.GetStatusBarTexture and o:GetStatusBarTexture()
        if mask and t and t.AddMaskTexture then t:AddMaskTexture(mask) end
        return o
    end
    -- HEALING THEY CANNOT TAKE and THE SHIELD (EN.Shield): the first is a dark piece at the end of the health, under the
    -- overheal; the second a thin line along the top of the bar
    local habs = band(EN.HABS, fill, "TOPRIGHT")
    local shield = CreateFrame("StatusBar", nil, box)
    shield:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    shield:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    shield:SetHeight(EN.SHIELD_H)
    shield:SetStatusBarTexture(EN.TEX)
    shield:SetStatusBarColor(EN.SHIELD[1], EN.SHIELD[2], EN.SHIELD[3], EN.SHIELD[4])
    shield:SetMinMaxValues(0, 1)
    shield:SetValue(0)
    local bl = bar.GetFrameLevel and bar:GetFrameLevel()
    if type(bl) == "number" then habs:SetFrameLevel(bl + 2) shield:SetFrameLevel(bl + 4) end
    e.habs, e.shield = habs, shield
    local over = band(EN.OVER, box, "TOPRIGHT")
    -- a white tick where the waste begins (the grid's overTick), masked the same way: drawn only when there IS an overheal
    local overFill = over:GetStatusBarTexture()
    local tick = over:CreateTexture(nil, "OVERLAY")
    tick:SetColorTexture(1, 1, 1, 0.95)
    tick:SetWidth(2)
    tick:SetPoint("TOPLEFT", overFill, "TOPLEFT", 0, 0)
    tick:SetPoint("BOTTOMLEFT", overFill, "BOTTOMLEFT", 0, 0)
    if mask and tick.AddMaskTexture then tick:AddMaskTexture(mask) end
    local overHover = band(EN.OVER_HOVER, overFill, "TOPLEFT")
    overHover:Hide()
    -- THE NAME HEADER (24 Nov 2026): a dark strip over the bar's top, EN.Head lays it out
    local head = box:CreateTexture(nil, "ARTWORK", nil, 7)
    head:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
    head:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, 0)
    head:SetHeight(EN.HEAD_H)
    head:SetColorTexture(EN.HEAD_BG[1], EN.HEAD_BG[2], EN.HEAD_BG[3], EN.HEAD_BG[4])
    head:Hide()
    e.head, e.headH = head, 0
    -- THE HEADER AS A MANA BAR (5 Dec 2026, EN.HeadMana): a fill over the dark strip, under the name and the icons
    local hm = CreateFrame("StatusBar", nil, box)
    hm:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
    hm:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
    hm:SetStatusBarTexture(EN.TEX)
    hm:SetMinMaxValues(0, 100)
    hm:SetValue(0)
    if hm.SetFrameLevel and box.GetFrameLevel then
        local lvl = box:GetFrameLevel()
        if type(lvl) == "number" then hm:SetFrameLevel(lvl + 1) end   -- the name and the icons stand at pip + 5
    end
    hm.pct = hm:CreateFontString(nil, "OVERLAY")
    hm.pct:SetFont(EN.HMANA_FONT, EN.HMANA_SIZE, "OUTLINE")
    hm.pct:SetJustifyH("RIGHT")
    hm.pct:SetTextColor(EN.HMANA_TEXT[1], EN.HMANA_TEXT[2], EN.HMANA_TEXT[3], EN.HMANA_TEXT[4])
    hm:Hide()
    e.hm = hm
    e.box, e.bar, e.inc, e.ghost = box, bar, inc, ghost
    e.cur, e.mask, e.over, e.overTick, e.overHover = cur, mask, over, tick, overHover
    sp.en = e
    return e
end

--[[ THE NAME HEADER INSIDE THE BOX (Arn, 24 Nov 2026, his pick of three - sketch A, https://claude.ai/artifact/RffcFzNcMFh7oMe3SxJ7me:
  "putting the name of the person [in] the header so we can show all these buffs in a row ... these icons that dont need
  to crowd the health bar can go in a little header next to the name"). The box's top EN.HEAD_H px are a dark strip that
  holds the name and the debuff cues' icon row (DebuffCues.lua); the health bar, the heals on their way and the overheal
  start under it. Hellfire, Chain Heal's word and CURE / -50% stay on the bar. Only while the box's bar is at least
  EN.HEAD_MIN tall (a short raid box keeps its whole height for the bar) and the switch `head` is on. The whole box still
  takes the heal click - nothing new is clickable. ]]
EN.HEAD_H, EN.HEAD_MIN = 13, 30
EN.HEAD_BG = { 0.02, 0.025, 0.035, 0.94 }
--- The header's height now: EN.HEAD_H, grown with the words at the smallest sizes (RD.TextBoost, 5 Dec 2026).
function EN.HeadH()
    local RD = NS.RD
    local k = (RD and RD.TextBoost and RD.TextBoost()) or 1
    return math.floor(EN.HEAD_H * k + 0.5)
end
function EN.HeadOn(sp)
    if sp and sp.ru then return false end                      -- the ruler's box: the name stands on the health, no band
    local b = sp and sp.heal
    local h = b and b.GetHeight and b:GetHeight()
    local RD = NS.RD
    local need = EN.HeadH() + (EN.HEAD_MIN - EN.HEAD_H)       -- the bar under it keeps the same room
    return type(h) == "number" and h - 2 >= need and not (RD and RD.Sw and not RD.Sw("head")) or false
end
--- Lays the header out on a box (out of a fight or in - the box and its bars are plain frames). Answers its height.
function EN.Head(sp)
    local e = sp and sp.en
    if not (e and e.bar and e.head) then return 0 end
    local want = EN.HeadOn(sp) and EN.HeadH() or 0
    if e.headH == want and e.headLaid then return want end
    e.headH, e.headLaid = want, true
    if want > 0 then
        e.head:SetHeight(want)
        if e.hm then                                      -- the % grows with the header
            e.hm.pct:SetFont(EN.HMANA_FONT, math.floor(EN.HMANA_SIZE * want / EN.HEAD_H + 0.5), "OUTLINE")
        end
    end
    e.bar:ClearAllPoints()
    e.bar:SetPoint("TOPLEFT", e.box, "TOPLEFT", 0, -want)
    e.bar:SetPoint("BOTTOMRIGHT", e.box, "BOTTOMRIGHT", 0, 0)
    e.cur:ClearAllPoints()
    e.cur:SetPoint("TOPLEFT", e.bar, "TOPLEFT", 0, 0)
    local fill = e.bar.GetStatusBarTexture and e.bar:GetStatusBarTexture()
    if fill then e.cur:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0) end
    e.over:ClearAllPoints()
    e.over:SetPoint("TOPRIGHT", e.bar, "TOPRIGHT", 0, 0)
    if want > 0 then e.head:Show() else e.head:Hide() end
    EN.HeadMana(sp)
    return want
end

--[[ THE HEADER AS A MANA BAR (5 Dec 2026, Arn: "why don't we use the header bar for bis healing on the names for the power bar
  too" - "With a %" - "so it does not conflict with the header lets make it a toggle" - "give it a slightly different tint for
  shaman and mages because their class color is similar"). Switch `headmana` (LOOK, off until ticked, out of the presets): the
  name header's dark strip fills left to right with that person's mana, and the % sits at its right end (a box with room for
  tags only). The game's own percent handed over untouched - UnitPowerPercent(unit, 0, true, ScaleTo100) into SetValue and
  into SetFormattedText - never read (EllesmereUI's raid frames and ForeverAuras draw a Forever power bar the same way).
  Mana users (EN.MANA_CLASSES); a shaman's or mage's fill in violet (EN.HMANA_ALT), the others blue, so it never melts
  into their blue health bar. Since the same evening rage (warrior, red) and energy (rogue, yellow), and a druid by form
  (EN.HeadPower). Painted on UNIT_POWER_UPDATE (the box's own power) / UNIT_MAXPOWER / UNIT_DISPLAYPOWER for the boxes' own units only (EN.hmBy, made at layout), heard only while the switch, the header and the
  deck are on (EN.ArmHeadMana). ]]
EN.HMANA_COL = { 0.20, 0.45, 1.00, 0.55 }                -- blue, see-through so the name reads over it -- art
EN.HMANA_ALT = { 0.62, 0.36, 1.00, 0.55 }                -- violet: a shaman's or mage's (their class blue is the bar's) -- art
EN.HMANA_TINT = { SHAMAN = true, MAGE = true }
-- RAGE AND ENERGY TOO (5 Dec 2026, Arn: "can we fill in a warrior and rogue too ? yellow rogue red warrior?" - "druid
-- special because they have all 3"). The power is the class's (EN.HPOWER_CLASS); a druid's is whatever the client says
-- they use now (UnitPowerType, plain only - a secret or no answer reads as mana), so bear = rage, cat = energy, else
-- mana; UNIT_DISPLAYPOWER (a shapeshift) repaints. The colour goes by the power, not the class.
EN.HRAGE_COL = { 0.95, 0.18, 0.15, 0.55 }                -- rage: red -- art
EN.HENERGY_COL = { 1.00, 0.86, 0.10, 0.55 }              -- energy: yellow (a cat druid: their bar is orange) -- art
EN.HENERGY_ALT = { 1.00, 0.50, 0.05, 0.55 }              -- a rogue's energy: orange (Arn: "make rogue orange" - their bar is yellow) -- art
EN.HPOWER = { [0] = "MANA", [1] = "RAGE", [3] = "ENERGY" }   -- the client's power numbers we fill
EN.HPOWER_NUM = { MANA = 0, RAGE = 1, ENERGY = 3 }
EN.HPOWER_CLASS = { WARRIOR = 1, ROGUE = 3 }
--- Which power a box fills with: the client's number (0 / 1 / 3), or nil = none (a class we do not fill).
function EN.HeadPower(unit, cls)
    if EN.HPOWER_CLASS[cls] then return EN.HPOWER_CLASS[cls] end
    if not EN.MANA_CLASSES[cls] then return nil end
    if cls == "DRUID" and UnitPowerType then
        local ok, t = pcall(UnitPowerType, unit)
        t = ok and plain(t) or nil
        if type(t) == "number" and EN.HPOWER[t] then return t end
    end
    return 0
end
EN.FOOT_SIZE = 11
EN.HMANA_FONT, EN.HMANA_SIZE = "Fonts\\ARIALN.TTF", 8
EN.HMANA_TEXT = { 0.80, 0.90, 1.00, 1 }                  -- the % on the fill -- art
function EN.HeadManaOn()
    local RD = NS.RD
    return RD and RD.Sw and RD.Sw("headmana") and RD.Sw("head") or false
end
--[[ THE NAME WINS (9 Dec 2026, Arn's raid shot: "ELDER00%", "BEARS96%" - the % printed through the names; his pick "hide % when
  tight"). The % shows only on a box wide enough for a name of EN.HMANA_NAME_ROOM px beside it (the corner tag and the
  margins taken off first); a narrower box keeps the fill alone. Where it shows, the name stops short of it (RD.DeckTag takes
  EN.PctReserve off its width), so a long name is cut, never printed through. One rule, asked by both. ]]
EN.HMANA_PCT_W = 20                                       -- "100%" at the % font's 8 pt, grown with the header
EN.HMANA_NAME_ROOM = 44                                   -- about eight capitals of the callsign
function EN.PctW()
    return math.floor(EN.HMANA_PCT_W * EN.HeadH() / EN.HEAD_H + 0.5)
end
--- Does the % fit on this box (`w` its width, `corner` the G1 tag's room)? A box the deck never measured: yes.
function EN.PctFits(sp, w, corner)
    if type(w) ~= "number" then return true end
    return w - 6 - (corner or 0) - EN.PctW() - 2 >= EN.HMANA_NAME_ROOM
end
--- The px the name gives up for the % on this box (0 = no % there).
function EN.PctReserve(sp, w, corner)
    if not (sp and EN.HeadManaOn() and EN.HeadOn(sp)) or EN.HasFoot(sp) then return 0 end
    local u = sp.unit
    if type(u) ~= "string" or u:find("pet", 1, true) then return 0 end
    local RD = NS.RD
    if RD and RD.BoxHas and not RD.BoxHas(sp, "tags") then return 0 end
    if not EN.PctFits(sp, w, corner) then return 0 end
    return EN.PctW() + 2
end
--[[ THE RESOURCE BAR UNDER THE HEALTH (27 Dec 2026, Arn: "we're making a resource bar ... the druids with their three ... as
  long as there's like a little gap between the health and the mana, people won't try and heal by clicking their mana bar").
  The row under each box's bar holds the kick and the cures, armed from before the pull and unseen until needed ("40 earth
  shock buttons ... it just looked ugly"). It used to rest black; now it rests as that person's mana, rage or energy,
  drawn dim, and the enemy's cast, your interrupt and the cure light up over it. A bar of its own on the pip: the box
  (e.box) clips whatever leaves it. The power, the colours and the events are the name header's; while this bar stands the
  header carries no fill (one of each). Switch `resbar`, on. ]]
EN.FOOT_GAP = 5                                           -- px of dark between the health and the bar (the time line runs in it)
EN.FOOT_BG = { 0.03, 0.02, 0.05, 0.95 }                   -- art
EN.FOOT_A = { [0] = 0.50, [1] = 0.38, [3] = 0.42 }        -- dimmer than the header's: never a second health bar; rage dimmest (a cast is red)
function EN.HasFoot(sp) return sp and sp.foot and sp.foot.placed and true or false end
--- Lays the bar on the row { left, top, right, bottom } (the window's px from its top-left), nil = none. Out of a fight.
function EN.PlaceFoot(sp, row, gap, M)
    local pip, f = sp and sp.heal, NS.RD and NS.RD.frame
    local b = sp and sp.foot
    if not (row and pip and f) then
        if b then
            if b.placed and NS.SG then NS.SG.Forget(sp) end
            b.placed = nil
            b:Hide()
        end
        return false
    end
    if not b then
        if InCombatLockdown and InCombatLockdown() then return false end      -- a child of the secure pip
        b = CreateFrame("StatusBar", nil, pip)
        b:SetStatusBarTexture(EN.TEX)
        b:SetMinMaxValues(0, 100)
        b:SetValue(0)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints(b)
        b.bg:SetColorTexture(EN.FOOT_BG[1], EN.FOOT_BG[2], EN.FOOT_BG[3], EN.FOOT_BG[4])
        b.pct = b:CreateFontString(nil, "OVERLAY")
        b.pct:SetFont(EN.HMANA_FONT, EN.FOOT_SIZE, "")          -- (no outline: at this size it smears the number; his word, 27 Dec)
        if b.pct.SetShadowOffset then b.pct:SetShadowOffset(1, -1) b.pct:SetShadowColor(0, 0, 0, 0.8) end
        b.pct:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.pct:SetTextColor(EN.HMANA_TEXT[1], EN.HMANA_TEXT[2], EN.HMANA_TEXT[3], EN.HMANA_TEXT[4])
        sp.foot = b
    end
    b:ClearAllPoints()
    gap = gap or EN.FOOT_GAP
    b:SetPoint("TOPLEFT", f, "TOPLEFT", row[1], -(row[2] + gap))
    b:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", row[3], -row[4])
    local lvl = pip.GetFrameLevel and pip:GetFrameLevel()
    if type(lvl) == "number" then b:SetFrameLevel(lvl + 1) end    -- under the signs, the cast, the kick and the cures (RD.ROW_UP)
    local w, h = row[3] - row[1], row[4] - row[2] - gap
    if M then                                                     -- the ruler's: the number at the left end, on solid colours
        NS.RU.Fill(b.bg, NS.RU.FOOT)
        NS.RU.Letters(b.pct, M, math.min(M.name, M.foot - 2))
        b.pct:ClearAllPoints()
        b.pct:SetPoint("LEFT", b, "LEFT", 5 * M.u, 0)
    end
    b.solid = M and true or nil
    if not b.placed or b.rowW ~= w or b.rowH ~= h then
        b.isRow, b.rowW, b.rowH = true, w, h                      -- the notification row (Signs.lua, SG.Row)
        b.placed = true
    end
    b:Show()
    return true
end
--- How full, straight from the client into the bar (never read). The road of every power event: four calls.
function EN.FootFill(sp)
    local b = sp.foot
    local scale = CurveConstants and CurveConstants.ScaleTo100
    local okP, pct = false, nil
    if scale and UnitPowerPercent then okP, pct = pcall(UnitPowerPercent, sp.unit, b.ptype, true, scale) end
    if okP and pct ~= nil then
        pcall(b.SetValue, b, pct)
        if b.words then pcall(b.pct.SetFormattedText, b.pct, "%d%%", pct) end
        return true
    end
    local okM, mx = pcall(UnitPowerMax, sp.unit, b.ptype)
    local okV, v = pcall(UnitPower, sp.unit, b.ptype)
    if okM and okV then pcall(b.SetMinMaxValues, b, 0, mx) pcall(b.SetValue, b, v) end
    b.pct:SetText("")
    return okM and okV
end
--- The colour of a power on a class (the header's and the bar's).
function EN.PowerColor(ptype, cls)
    return (ptype == 1 and EN.HRAGE_COL) or (ptype == 3 and (cls == "ROGUE" and EN.HENERGY_ALT or EN.HENERGY_COL))
        or (EN.HMANA_TINT[cls] and EN.HMANA_ALT) or EN.HMANA_COL
end
--- LIFE TAP (27 Dec 2026, Arn's pick): their mana bar bright for a moment, its word on it (Burn.lua). Answers true on a change.
EN.FOOT_LIT = { 0.35, 0.45, 1.00 }                        -- art
function EN.FootLight(sp, on)
    local b = EN.HasFoot(sp) and sp.foot
    on = on and true or nil
    if not b or b.lit == on then return false end
    b.lit = on
    EN.HeadMana(sp)
    return true
end
--- Dresses the bar for a power (nil = nobody there, or a class without one: the dark track alone).
function EN.FootDress(sp, ptype, cls)
    local b = sp.foot
    b.ptype = ptype
    local RD = NS.RD
    b.words = ptype and not b.lit and not b.crowd and RD and RD.Sw and RD.Sw("headmana") and (not RD.BoxHas or RD.BoxHas(sp, "tags")) or false
    if not b.words then b.pct:SetText("") end
    b:SetMinMaxValues(0, 100)
    if not ptype then b:SetValue(0) return false end
    if b.lit then b:SetStatusBarColor(EN.FOOT_LIT[1], EN.FOOT_LIT[2], EN.FOOT_LIT[3], 1) return true end
    if b.solid then                                                  -- the ruler's: quiet and solid, one colour a power
        local q = NS.RU.POWER[ptype] or NS.RU.POWER[0]
        b:SetStatusBarColor(q[1], q[2], q[3], 1)
        return true
    end
    local c = EN.PowerColor(ptype, cls)
    b:SetStatusBarColor(c[1], c[2], c[3], EN.FOOT_A[ptype] or EN.FOOT_A[0])
    return true
end

--[[ THE TIME ON THE BOX (27 Dec 2026, Arn: "it's crucial for the shaman to know how much longer [their] Riptide has ... if we
  could just present that information somehow on the frame ... now there's enough cooldown where I could Riptide 2 people").
  A thin line in the gap under each person's health: YOUR mark on them (RD.LineFor: Riptide, Light's Vigil, Oath of Light,
  Rejuvenation / Regrowth), running out from right to left on that person's own clock. YELLOW = the last moment to start the
  heal it helps (one global cooldown before too late), RED = started now it would land after the buff is gone (Arn, 27 Dec:
  "itll turn the bar yellow when its at the cast time and red where the buff will be gone if i start cast now"); how long that
  heal takes = your own last cast of it, timed (FM.TimeCast), plus your lag. The heal cue's word carries the seconds under EN.LINE_SECS where the box has room. No row under the
  health: the line lies on the health's foot, its left two thirds (the right side stays clear). Our own clock and plain
  numbers: one GetTime a tick, ten ticks a second, and only while a line is up. Switch `timeline`, on. ]]
EN.LINE_H, EN.LINE_EVERY, EN.LINE_SECS = 3, 0.1, 60
EN.LINE_NOW, EN.LINE_LATE = { 1.00, 0.86, 0.10, 1 }, { 1.00, 0.20, 0.16, 1 }                                     -- art
EN.LINE_COL = { rip = { 0.24, 1.00, 0.75, 1 }, vigil = { 0.62, 0.80, 1.00, 1 }, oath = { 0.90, 0.92, 1.00, 1 },   -- art (none yellow or red)
                swift = { 0.62, 1.00, 0.42, 1 } }                                                                   -- art
EN.lines = {}                                             -- the boxes whose line is up
--- Where a box's line runs: in the gap over `row`, nil = on the health's foot. Out of a fight.
function EN.PlaceLine(sp, row, M, c)
    local pip, f = sp and sp.heal, NS.RD and NS.RD.frame
    if not (pip and f) then return false end
    local t = sp.line
    if not t then
        if InCombatLockdown and InCombatLockdown() then return false end      -- a child of the secure pip
        t = CreateFrame("Frame", nil, pip)
        t.tex = t:CreateTexture(nil, "OVERLAY")
        t.tex:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 0)
        t.tex:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 0, 0)
        t:Hide()
        sp.line = t
    end
    t:ClearAllPoints()
    local w = pip:GetWidth()
    t.high = nil
    if M then                                                  -- the ruler's: in the gap, on its own dark, edge to edge
        if not t.bg then
            t.bg = t:CreateTexture(nil, "BACKGROUND")
            t.bg:SetAllPoints(t)
            NS.RU.Fill(t.bg, NS.RU.GROUND)
        end
        local thick = c.row and M.brk or M.edge + 1
        local top = c.row and c.life or c.life - thick
        NS.RU.Put(t, M, c.l, top, c.r, top + thick)
        t.full, t.high = c.w * M.u, thick * M.u
        local inn = math.floor((thick - M.edge) / 2) * M.u
        t.tex:ClearAllPoints()
        t.tex:SetPoint("TOPLEFT", t, "TOPLEFT", 0, -inn)
        t.tex:SetHeight(M.edge * M.u)
    elseif row then
        t:SetPoint("TOPLEFT", f, "TOPLEFT", row[1], -row[2])
        t.full = row[3] - row[1]
    else
        t:SetPoint("BOTTOMLEFT", pip, "BOTTOMLEFT", 1, 1)
        t.full = math.floor((type(w) == "number" and w or 30) * 2 / 3)
    end
    if not t.high then t:SetSize(t.full, EN.LINE_H) end
    local lvl = pip.GetFrameLevel and pip:GetFrameLevel()
    if type(lvl) == "number" then t:SetFrameLevel(lvl + 7) end
    return true
end
--- One box's line now; answers false when its time is over.
function EN.LinePaint(sp, now)
    local t = sp.line
    local left = t.untilAt - now
    if left <= 0 then return false end
    t.tex:SetWidth(math.max(1, t.full * math.min(1, left / t.len)))
    local late = left <= t.lead
    local step = late and "late" or left <= t.lead + t.warn and "now" or "ok"
    if t.step ~= step then
        t.step, t.late = step, late
        local c = late and EN.LINE_LATE or step == "now" and EN.LINE_NOW or t.col
        t.tex:SetColorTexture(c[1], c[2], c[3], c[4])
    end
    local q = sp.cue
    if t.secs and q and q.text and not q.noSecs and not late and left < EN.LINE_SECS then
        local s = math.ceil(left)
        if t.said ~= s then t.said = s q.word:SetText(q.pic and tostring(s) or (q.base or q.text) .. " " .. s) end
    end
    return true
end
--- A box's line up, moved or (untilAt nil) away: RD.RipMarks says so on every change of a mark.
function EN.LineSet(sp, untilAt, len, lead, kind)
    local t = sp and sp.line
    if not t then return false end
    local now = GetTime()
    if not untilAt or untilAt <= now then
        if EN.lines[sp] then EN.lines[sp] = nil t:Hide() end
        t.untilAt = nil
        return false
    end
    local RD = NS.RD
    t.untilAt, t.len, t.lead, t.col = untilAt, math.max(1, len or 15), lead or 0, EN.LINE_COL[kind] or EN.LINE_COL.rip
    t.warn = NS.FM and NS.FM.SeqGcd and NS.FM.SeqGcd() or 1.5
    t.step, t.late, t.said = nil, nil, nil
    t.secs = not (RD and RD.BoxHas) or RD.BoxHas(sp, "tags")
    EN.lines[sp] = true
    EN.LinePaint(sp, now)
    t:Show()
    local d = EN.lineDrive
    if not d then
        d = CreateFrame("Frame")
        d.acc = 0
        d:SetScript("OnUpdate", function(self, dt)
            self.acc = self.acc + (dt or 0)
            if self.acc < EN.LINE_EVERY then return end
            self.acc = 0
            EN.LineTick()
        end)
        EN.lineDrive = d
    end
    d:Show()
    return true
end
function EN.LineTick()
    local now = GetTime()
    for sp in pairs(EN.lines) do
        if not EN.LinePaint(sp, now) then EN.lines[sp] = nil sp.line.untilAt = nil sp.line:Hide() end
    end
    if not next(EN.lines) and EN.lineDrive then EN.lineDrive:Hide() end     -- nobody marked: nothing runs
end

--- One box's fill and %. Answers true when it shows.
function EN.HeadMana(sp)
    local e = sp and sp.en
    local hm = e and e.hm
    if not hm then return false end
    local unit = sp.unit
    local cls
    if unit and UnitClass then
        local ok, _, token = pcall(UnitClass, unit)
        if ok then cls = plain(token) end
    end
    local pet = type(unit) == "string" and unit:find("pet", 1, true)
    local ptype = (unit and not pet) and EN.HeadPower(unit, cls or "") or nil
    sp.hmPower = ptype and EN.HPOWER[ptype] or nil       -- the event's power word this box listens for
    if EN.HasFoot(sp) then                               -- the resource bar stands under the health: the header stays clear
        hm:Hide()
        return EN.FootDress(sp, ptype, cls) and EN.FootFill(sp) or false
    end
    if not (EN.HeadManaOn() and (e.headH or 0) > 0 and ptype) then
        hm:Hide()
        return false
    end
    local c = EN.PowerColor(ptype, cls)
    hm:SetStatusBarColor(c[1], c[2], c[3], c[4])
    local scale = CurveConstants and CurveConstants.ScaleTo100
    local okP, pct = false, nil
    if scale and UnitPowerPercent then okP, pct = pcall(UnitPowerPercent, unit, ptype, true, scale) end
    if okP and pct ~= nil then
        pcall(hm.SetMinMaxValues, hm, 0, 100)
        pcall(hm.SetValue, hm, pct)
    else                                                  -- no percent call: the plain pair, handed over the same way
        local okM, mx = pcall(UnitPowerMax, unit, ptype)
        local okV, v = pcall(UnitPower, unit, ptype)
        if okM and okV then pcall(hm.SetMinMaxValues, hm, 0, mx) pcall(hm.SetValue, hm, v) end
    end
    local RD = NS.RD
    local room = not (RD and RD.BoxHas) or RD.BoxHas(sp, "tags")
    local t = sp.deckTag
    local corner = (t and t.group and t.group.IsShown and t.group:IsShown() and RD and RD.CornerW(true)) or 0
    if room and not EN.PctFits(sp, sp.deckW, corner) then room = false end   -- tight: the name wins (9 Dec)
    hm.pct:ClearAllPoints()
    hm.pct:SetPoint("RIGHT", hm, "RIGHT", -2, 0)
    if room and okP and pct ~= nil and pcall(hm.pct.SetFormattedText, hm.pct, "%d%%", pct) then
        hm.pct:Show()
    else
        hm.pct:SetText("")
        hm.pct:Hide()
    end
    hm:Show()
    return true
end
--- Out of a fight (the layouts): which box shows whom, and the power events only while a fill can show.
function EN.ArmHeadMana(con)
    local by, n = {}, 0
    local want = con and (EN.HeadManaOn() or (NS.RD and NS.RD.Sw and NS.RD.Sw("resbar")))
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        if sp.en then
            if want and EN.HeadMana(sp) and type(sp.unit) == "string" then
                by[sp.unit] = by[sp.unit] or {}
                table.insert(by[sp.unit], sp)
                n = n + 1
            elseif not want and sp.en.hm then
                sp.en.hm:Hide()
            end
        end
    end
    EN.hmBy = by
    local ev = EN.events
    if ev and ev.UnregisterEvent then
        for _, name in ipairs({ "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
            if n > 0 then pcall(ev.RegisterEvent, ev, name) else ev:UnregisterEvent(name) end
        end
    end
    return n
end

--- A box's width, for the ghost to match (the pip is resized by the console's class).
function EN.Size(sp)
    local e, b = sp.en, sp.heal
    if not (e and b and b.GetWidth) then return end
    local hh = EN.Head(sp)
    local w, two = b:GetWidth(), 2 * (e.inset or 1)            -- (the ruler's box: the bar is the whole health)
    if type(w) == "number" and w > 2 then e.inc:SetWidth(w - two) e.ghost:SetWidth(w - two) end
    local h = b.GetHeight and b:GetHeight()
    if type(w) == "number" and w > 2 and type(h) == "number" and h > 2 then
        e.over:SetSize(w - two, h - two - hh)
        e.habs:SetSize(w - two, h - two - hh)
        e.overHover:SetSize(w - two, h - two - hh)
    end
end

--[[ ITS TARGET'S CLASS (16 Nov 2026, Arn's screenshot: Ztep in the ITS TARGET box drawn green, the colour for "class
  unknown" - in a fight the game hides the class of a unit seen through somebody's target). The group's own classes are
  plain, so ask the game who it is: UnitIsUnit against each member, tanks first, at most EN.FOLD_MAX. A plain yes takes
  that class; a SECRET answer is folded in channel by channel with EvaluateColorValueFromBoolean (the client picks; read
  off EllesmereUI_Colors, learn only - solved.md 14 Oct). Nothing found: the fallback colour as before. ]]
EN.FOLD_MAX = 10
function EN.FoldUnits()
    local RD, out = NS.RD, {}
    for _, i in ipairs((RD and RD.conOrder) or {}) do
        local u = RD.units and RD.units[i]
        if type(u) == "string" then out[#out + 1] = u end
        if #out >= EN.FOLD_MAX then break end
    end
    return out
end
function EN.FoldClass(unit, c)
    local FG = NS.FG
    local r, g, b = c[1], c[2], c[3]
    if not (UnitIsUnit and UnitClass and FG and FG.CLASS_COLOR) then return r, g, b end
    local curve = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean
    -- what the game answered, kept for `/bish alpha radar tot` (one reused table: codes only, words made when asked)
    local seen = EN.foldSeen or {}
    EN.foldSeen = seen
    for k = #seen, 1, -1 do seen[k] = nil end
    for _, u in ipairs(EN.FoldUnits()) do
        local okC, _, tok = pcall(UnitClass, u)
        local cc = okC and FG.CLASS_COLOR[plain(tok) or ""]
        local ok, same
        if cc then ok, same = pcall(UnitIsUnit, unit, u) end
        local code = not cc and "no class" or not ok and "error" or nil
        if ok and secret(same) then
            code = "hidden, curve refused"
            if curve then
                local o1, nr = pcall(curve, same, cc[1], r)
                local o2, ng = pcall(curve, same, cc[2], g)
                local o3, nb = pcall(curve, same, cc[3], b)
                if o1 and o2 and o3 then r, g, b = nr, ng, nb code = "hidden, folded" end
            end
        elseif ok then
            code = (same == true) and "yes" or tostring(same)
        end
        seen[#seen + 1] = u .. "=" .. code
        -- secret first, THEN compare (Arn's BugGrabber, 16 Nov: "attempt to compare local 'same' (a secret boolean")
        if ok and not secret(same) and same == true then return cc[1], cc[2], cc[3] end
    end
    return r, g, b
end

--[[ LOSS OF CONTROL (16 Nov 2026, Arn: "need another los type bar for loss of control either how long im stunned or how long
  im silenced or how long im locked out of magic schools ... im leaning another bar"). The deck's fourth box: while YOU
  are stunned, silenced, feared or locked out of a school, the game's own icon, its own words ("Stunned", "Silenced",
  "Interrupted") and its own countdown - a bar draining across the box and the seconds left - all handed over untouched
  (in a fight they may be secret: nothing is compared or read). A school lockout names the school when the game says it
  plainly. Woken only by LOSS_OF_CONTROL_ADDED / _UPDATE; nothing ticks. ]]
EN.LOSS_COL = { 1.00, 0.45, 0.10, 0.85 }       -- the bar: hot orange, apart from LOS red and the cast bar's red
EN.SCHOOLS = { [1] = "PHYSICAL", [2] = "HOLY", [4] = "FIRE", [8] = "NATURE", [16] = "FROST", [32] = "SHADOW", [64] = "ARCANE" }
function EN.LossBuild(q)
    if q.loss then return q.loss end
    local L = {}
    L.bar = CreateFrame("StatusBar", nil, q)
    L.bar:SetPoint("TOPLEFT", q, "TOPLEFT", 1, -1)
    L.bar:SetPoint("BOTTOMRIGHT", q, "BOTTOMRIGHT", -1, 1)
    L.bar:SetStatusBarTexture(EN.TEX)
    local c = EN.LOSS_COL
    L.bar:SetStatusBarColor(c[1], c[2], c[3], c[4])
    L.bar:SetMinMaxValues(0, 1)
    L.bar:SetValue(0)
    L.icon = L.bar:CreateTexture(nil, "OVERLAY")
    L.icon:SetPoint("LEFT", q, "LEFT", 2, 0)
    L.icon:SetSize(16, 16)
    if L.icon.SetTexCoord then L.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    L.word = L.bar:CreateFontString(nil, "OVERLAY")
    L.word:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 8, "OUTLINE")
    L.word:SetPoint("LEFT", L.icon, "RIGHT", 3, 0)
    L.word:SetPoint("RIGHT", q, "RIGHT", -20, 0)
    L.word:SetJustifyH("LEFT")
    local okCd, cd = pcall(CreateFrame, "Cooldown", nil, L.bar, "CooldownFrameTemplate")
    if okCd and cd then
        cd:ClearAllPoints()                                  -- the template comes anchored to all of its parent
        cd:SetPoint("TOPRIGHT", q, "TOPRIGHT", -1, -1)
        cd:SetPoint("BOTTOMRIGHT", q, "BOTTOMRIGHT", -1, 1)
        cd:SetWidth(20)
        if cd.SetDrawSwipe then cd:SetDrawSwipe(false) end
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetDrawBling then cd:SetDrawBling(false) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
        L.cd = cd
    end
    L.bar:Hide()
    q.loss = L
    return L
end
EN.LOSS_EVERY = 0.1
--- While the box is lit without the game's timer: timeRemaining asked again, handed to the bar untouched.
function EN.LossTick(bar, elapsed)
    EN.lossLast = (EN.lossLast or 0) + (tonumber(elapsed) or 0)
    if EN.lossLast < EN.LOSS_EVERY then return end
    EN.lossLast = 0
    local LC = C_LossOfControl
    local ok, data = false, nil
    if LC and LC.GetActiveLossOfControlData then ok, data = pcall(LC.GetActiveLossOfControlData, 1) end
    if not ok or type(data) ~= "table" then bar:SetScript("OnUpdate", nil) bar:Hide() return end
    if data.timeRemaining ~= nil then pcall(bar.SetValue, bar, data.timeRemaining) end
end
local function lossOff(L)
    L.bar:SetScript("OnUpdate", nil)
    L.bar:Hide()
    if L.cd and L.cd.Clear then pcall(L.cd.Clear, L.cd) end
end
--- Paint the box from the game's first active loss of control (yours). Answers true while one shows.
function EN.LossPaint()
    local q = EN.heads and EN.heads.cc
    if not (q and q:IsShown()) then return false end
    local L = EN.LossBuild(q)
    local LC = C_LossOfControl
    local ok, data = false, nil
    if LC and LC.GetActiveLossOfControlData then ok, data = pcall(LC.GetActiveLossOfControlData, 1) end
    EN.lossSeen = ok and (type(data) == "table" and "data" or "none") or "refused"
    if not ok or type(data) ~= "table" then lossOff(L) return false end
    L.bar:Show()
    pcall(L.icon.SetTexture, L.icon, data.iconTexture)
    local word = data.displayText
    local kind, school = data.locType, data.lockoutSchool
    if not secret(kind) and kind == "SCHOOL_INTERRUPT" and not secret(school) and EN.SCHOOLS[school or 0] then
        word = EN.SCHOOLS[school] .. " LOCKED"
    end
    pcall(L.word.SetText, L.word, word)
    local obj
    if LC.GetActiveLossOfControlDuration then
        local okD, o = pcall(LC.GetActiveLossOfControlDuration, 1)
        if okD then obj = o end
    end
    local timed = false
    if obj ~= nil then
        if L.bar.SetTimerDuration and Enum and Enum.StatusBarTimerDirection then
            local interp = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
            timed = pcall(L.bar.SetTimerDuration, L.bar, obj, interp, Enum.StatusBarTimerDirection.RemainingTime)
        end
        if L.cd and L.cd.SetCooldownFromDurationObject then pcall(L.cd.SetCooldownFromDurationObject, L.cd, obj) end
    end
    EN.lossWay = timed and "timer" or nil
    if not timed then
        -- NO TIMER OBJECT (Arn, 16 Nov: "the interrupted does not have a cast bar or timer on how much is left"): the data's
        -- own numbers, handed over untouched (secret or not) - the cooldown counts the seconds from start + duration, and
        -- the bar is fed timeRemaining of duration, asked again a few times a second while the box is lit (EN.LossTick)
        local st, du, tr = data.startTime, data.duration, data.timeRemaining
        local okC = L.cd and L.cd.SetCooldown and st ~= nil and du ~= nil and pcall(L.cd.SetCooldown, L.cd, st, du)
        local okB = du ~= nil and tr ~= nil and pcall(L.bar.SetMinMaxValues, L.bar, 0, du) and pcall(L.bar.SetValue, L.bar, tr)
        if not okB then L.bar:SetMinMaxValues(0, 1) L.bar:SetValue(1) end   -- nothing to count: lit full, the words say it
        EN.lossWay = (okB and "remaining" or "none") .. (okC and "+seconds" or "")
        EN.lossLast = 0
        L.bar:SetScript("OnUpdate", okB and EN.LossTick or nil)
    else
        L.bar:SetScript("OnUpdate", nil)
    end
    return true
end
--- `/bish alpha radar cc`: what the game handed the last time (a fight shows whether its answers are hidden).
function EN.LossStatus()
    local LC = C_LossOfControl
    local okN, n = false, nil
    if LC and LC.GetActiveLossOfControlDataCount then okN, n = pcall(LC.GetActiveLossOfControlDataCount) end
    local nK = not okN and "refused" or n == nil and "nil" or secret(n) and "hidden" or tostring(n)
    local line = string.format("loss of control: api %s, count %s, last look %s, countdown %s, box %s",
        LC and "yes" or "no", nK, tostring(EN.lossSeen or "never"), tostring(EN.lossWay or "none yet"),
        tostring(EN.heads and EN.heads.cc and EN.heads.cc:IsShown() or false))
    if EN.lastSaid then line = line .. " | last said \"" .. EN.lastSaid .. "\" from " .. tostring(EN.lastLoss) end
    if NS.Print then NS.Print(line) end
    return line
end
--[[ WHAT THE GAME HANDED OVER (6 Dec 2026, Arn's Stratholme shot: the line went out as a bare "Locked out" - no kind, no
  seconds). Each field the line reads, as it came: its plain value, "hidden" (secret) or "-" (none). Kept with the line
  said (EN.lastSaid / EN.lastLoss) and printed by /bish alpha radar cc. Nothing secret is read: only asked IF it is one. ]]
EN.LOSS_FIELDS = { "locType", "displayText", "lockoutSchool", "timeRemaining", "duration", "startTime", "spellID" }
function EN.LossDump(data)
    if type(data) ~= "table" then return type(data) end
    local out = {}
    for _, k in ipairs(EN.LOSS_FIELDS) do
        local v = data[k]
        local s = (v == nil and "-") or (secret(v) and "hidden") or tostring(v)
        out[#out + 1] = k .. "=" .. s
    end
    return table.concat(out, " ")
end

--[[ SAY IT ONCE (5 Dec 2026, Arn: "i saw an addon spam <im stunned 3 seconds> when they got stunned, i want to make a smart
  announcement only says it once per trigger, if i get locked out of a school of magic and i try and cast itll say locked or
  silenced 8 sec" - "or if i click the loss of control box"). Switch `ccsay` (THE FIGHT, off until ticked). Nothing is said
  when the stun lands: the line goes out when you TRY TO CAST while one holds you (the game's red error, UI_ERROR_MESSAGE,
  heard only while a loss of control is up and the switch is on - EN.ArmLossSay), once per loss of control (each
  LOSS_OF_CONTROL_ADDED is a new one, EN.lossGen); a click on the loss of control box says it again (EN.SAY_GAP apart).
  Only what stops a heal (EN.SAY_KINDS: no root, disarm or pacify). Your own loss of control reads plainly on Forever, in a
  fight too (solved.md, 1 Oct: "SILENCE" mid-fight); a hidden piece is left out of the line, never guessed. Party chat, raid
  chat in a raid (an addon's party line works mid-fight - solved.md, the Mana Tide line); alone it is printed to you only. ]]
EN.SAY_KINDS = { STUN = true, STUN_MECHANIC = true, SILENCE = true, PACIFYSILENCE = true, FEAR = true, FEAR_MECHANIC = true,
                 CHARM = true, CONFUSE = true, POSSESS = true, SCHOOL_INTERRUPT = true }
EN.SAY_WORD = { STUN = "Stunned", STUN_MECHANIC = "Stunned", SILENCE = "Silenced", PACIFYSILENCE = "Silenced",
                FEAR = "Feared", FEAR_MECHANIC = "Feared", CHARM = "Charmed", CONFUSE = "Incapacitated", POSSESS = "Possessed" }
EN.SAY_GAP = 2
--[[ THE GAME'S OWN WORDS (6 Dec 2026, Arn's Stratholme log: six bare "Locked out" in 70 s, "/claude make it spam less",
  and /bish alpha radar cc: in a fight EVERY field of your loss of control came hidden - kind, text, school, seconds). So
  the line goes out only on a red error that SAYS you are held ("Can't do that while stunned"...) - plain words; a root,
  an out of range or a no mana never again - and takes its word from it. A school lockout's error is the plain "not
  ready" one, so it counts only when this loss of control came with your own cast cut short (EN.Kicked, within
  EN.KICK_WIN). Never closer than EN.SAY_EVERY. The seconds only where the client shows them. ]]
EN.SAY_EVERY = 10
EN.KICK_WIN = 1.5
EN.LOCKOUT = "Locked out"
local heldWords
function EN.HeldWords()
    if heldWords then return heldWords end
    heldWords = {}
    local function add(s, w) if type(s) == "string" and s ~= "" and not secret(s) then heldWords[s] = w end end
    for g, w in pairs({ SPELL_FAILED_STUNNED = "Stunned", SPELL_FAILED_SILENCED = "Silenced", SPELL_FAILED_FLEEING = "Feared",
                        SPELL_FAILED_CONFUSED = "Incapacitated", SPELL_FAILED_CHARMED = "Charmed",
                        SPELL_FAILED_POSSESSED = "Possessed" }) do add(_G[g], w) end
    for s, w in pairs({ ["Can't do that while stunned"] = "Stunned", ["Can't do that while silenced"] = "Silenced",
                        ["Can't do that while fleeing"] = "Feared", ["Can't do that while confused"] = "Incapacitated",
                        ["Can't do that while charmed"] = "Charmed", ["Can't do that while possessed"] = "Possessed",
                        ["You are stunned"] = "Stunned" }) do add(s, w) end   -- the English, as a net
    local notReady = { _G.SPELL_FAILED_NOT_READY, _G.ERR_SPELL_COOLDOWN, "Spell is not ready yet.", "Spell is not ready yet" }
    for i = 1, 4 do add(notReady[i], EN.LOCKOUT) end      -- (a missing global is a hole: ipairs would stop there)
    return heldWords
end
--- The word a red error means for the line, or nil (an error that is not "you are held").
function EN.HeldWord(msg)
    if type(msg) ~= "string" or secret(msg) then return nil end
    local w = EN.HeldWords()[msg]
    if w == EN.LOCKOUT and EN.kickedGen ~= (EN.lossGen or 0) then return nil end   -- just a cooldown
    return w
end
--[[ COURTESY (6 Dec 2026, Arn installed Safeguard; standing order 26 Oct: "be the first to do courtesy checks"). Safeguard
  posts "[Safeguard] I am stunned." to the party on every loss of control by default. While a neighbour here already says
  it, our line steps aside - said ONCE to you, with where their switch is (untick it there and ours speaks again). ]]
EN.NEIGHBOURS = {
    { folder = "Safeguard", says = function()                   -- seen installed 6 Dec 2026 (Safeguard 1.3.1, Forever toc)
        local s = _G.SAFEGUARD_SETTINGS
        local o = type(s) == "table" and s.Options
        return type(o) == "table" and o.EnableChatMessages ~= false and o.EnableChatMessagesLossOfControl ~= false
      end, where = "Safeguard's options, chat messages: \"You Are Crowd Controlled\"" },
}
--- The neighbour that already tells your party you are held, or nil.
function EN.NeighbourSays()
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if not loaded then return nil end
    for _, nb in ipairs(EN.NEIGHBOURS) do
        local okL, on = pcall(loaded, nb.folder)
        if okL and on and nb.says() then return nb end
    end
    return nil
end
--- Would our line speak now (the switch on, no neighbour saying it)? For BiSHealingAPI.SaysLossOfControl.
function EN.SaysLoss()
    local RD = NS.RD
    return (RD and RD.Sw and RD.Sw("ccsay") and not EN.NeighbourSays()) and true or false
end

--- A loss of control came (LOSS_OF_CONTROL_ADDED): a new one, and a school lockout if your cast was just cut short.
function EN.LossAdded()
    EN.lossGen = (EN.lossGen or 0) + 1
    local now = GetTime()
    EN.lossAt = now
    if EN.kickAt and now - EN.kickAt <= EN.KICK_WIN then EN.kickedGen = EN.lossGen end
end
--- Your own cast cut short (UNIT_SPELLCAST_INTERRUPTED, player): the loss of control around it is a school lockout.
function EN.Kicked()
    local now = GetTime()
    EN.kickAt = now
    if EN.lossAt and now - EN.lossAt <= EN.KICK_WIN then EN.kickedGen = EN.lossGen end
end
local function title(s) return s:sub(1, 1) .. s:sub(2):lower() end
--- The line for the game's first loss of control on you: "Silenced 8 sec", "Locked out of Nature 4 sec". nil = none / not a
--- kind that stops a heal.
function EN.LossLine(data, heard)
    if type(data) ~= "table" then return nil end
    local kind = plain(data.locType)
    if kind ~= nil and not EN.SAY_KINDS[kind] then return nil end
    if kind == nil and heard then                         -- the kind hidden (in a fight on Forever): the error's word
        local left = plain(data.timeRemaining)
        if type(left) == "number" and left > 0 then return heard .. " " .. math.ceil(left) .. " sec" end
        return heard
    end
    local school = plain(data.lockoutSchool)
    local word
    if kind == "SCHOOL_INTERRUPT" then
        word = EN.SCHOOLS[school or 0] and ("Locked out of " .. title(EN.SCHOOLS[school])) or "Locked out"
    else
        local shown = plain(data.displayText)
        word = (type(shown) == "string" and shown ~= "" and shown) or EN.SAY_WORD[kind or ""] or "Locked out"
    end
    local left = plain(data.timeRemaining)
    if type(left) ~= "number" then
        local st, du = plain(data.startTime), plain(data.duration)
        if type(st) == "number" and type(du) == "number" and GetTime then left = du - (GetTime() - st) end
    end
    if type(left) == "number" and left > 0 then return word .. " " .. math.ceil(left) .. " sec" end
    return word
end
--- Say it, if it is due. `why` = "cast" (a press while held: once per loss of control) or "click" (the box: again, EN.SAY_GAP
--- apart). Answers the line said (or printed), else nil.
function EN.LossSay(why, msg)
    local RD = NS.RD
    if not (RD and RD.Sw and RD.Sw("ccsay")) then return nil end
    local nb = EN.NeighbourSays()
    if nb then                                            -- they say it already: step aside, tell you once
        if not EN.toldNeighbour and NS.Print then
            EN.toldNeighbour = true
            NS.Print(nb.folder .. " already tells your party when you are held, so \"Say when I'm locked out\" stays quiet."
                .. " To use ours instead, untick " .. nb.where .. ".")
        end
        return nil
    end
    local LC = C_LossOfControl
    local ok, data = false, nil
    if LC and LC.GetActiveLossOfControlData then ok, data = pcall(LC.GetActiveLossOfControlData, 1) end
    if not ok then return nil end
    local now = GetTime()
    local word
    if why == "cast" then
        word = EN.HeldWord(msg)                           -- only the game's "you are held" words (6 Dec: no more spam)
        if not word then return nil end
        if EN.saidGen == (EN.lossGen or 0) then return nil end          -- said already for this one
        if EN.saidAt and now - EN.saidAt < EN.SAY_EVERY then return nil end   -- and never closer than this
    elseif EN.saidAt and now - EN.saidAt < EN.SAY_GAP then
        return nil
    end
    local line = EN.LossLine(data, word or EN.lastWord)
    if not line then return nil end
    if word then EN.lastWord = word end
    EN.saidGen, EN.saidAt = EN.lossGen or 0, now
    EN.lastSaid, EN.lastLoss = line, EN.LossDump(data)    -- for /bish alpha radar cc
    -- in /say, party or raid alike (9 Dec 2026, Arn: "say it in /say not party or /raid"); alone: printed to you
    local chan = ((IsInRaid and IsInRaid()) or (IsInGroup and IsInGroup())) and "SAY" or nil
    if not chan then
        if NS.Print then NS.Print(line .. "  |cff888888(alone: not sent)|r") end
        return line
    end
    if why ~= "click" and not EN.Indoors() then           -- out in the world only a click may use /say (28 Dec 2026, seen live)
        EN.saidAt = nil                                   -- (a click on the box may say it at once)
        if not EN.toldOut and NS.Print then
            EN.toldOut = true
            NS.Print(line .. "  |cff888888(not sent: outside a dungeon the game lets an addon /say only on a click. Click the loss of control box to say it)|r")
        end
        return nil
    end
    if not EN.ChatOpen() then                             -- the client would refuse it (9 Dec): yours only, told once a fight
        if not EN.toldShut and NS.Print then
            EN.toldShut = true
            NS.Print(line .. "  |cff888888(" .. chan:lower() .. " chat is closed to addons in this fight: not sent)|r")
        end
        return nil
    end
    EN.sentAt = GetTime()
    local sent, err = pcall(SendChatMessage, line, chan)
    EN.sayErr = (not sent) and tostring(err) or nil
    return sent and line or nil
end
--[[ MAY WE POST? (9 Dec 2026, Arn's raid: six ADDON_ACTION_BLOCKED "SendChatMessage" from this line - a pcall does not stop
  that report, the client files it and refuses.) Closed = the chat lockdown or a boss fight (a hidden answer = closed), or the
  client refused us once already this fight (EN.chatShut, set by ADDON_ACTION_BLOCKED naming us within EN.SHUT_WIN of our
  send) - whatever its rule is, it is hit once a fight at most. Out of a fight it opens again. ]]
EN.SHUT_WIN = 1
--- In a dungeon, a raid or a battleground: there /say needs no click of yours. A hidden or missing answer = outside.
function EN.Indoors()
    if not IsInInstance then return false end
    local ok, inside = pcall(IsInInstance)
    return ok and plain(inside) == true
end
function EN.ChatOpen()
    local fight = InCombatLockdown and InCombatLockdown() and true or false
    if not fight then EN.chatShut, EN.toldShut = nil, nil end
    if EN.chatShut then return false end
    local function closed(f)
        if not f then return false end                    -- no such call on this client: not what stops us
        local ok, v = pcall(f)
        if not ok then return true end
        v = plain(v)
        return v == nil or v == true                      -- hidden = closed
    end
    local CI = C_ChatInfo
    if closed(CI and CI.InChatMessagingLockdown) then return false end
    if closed(IsEncounterInProgress) then return false end
    return true
end
--- ADDON_ACTION_BLOCKED (heard while the switch is on): ours, right after our send = the client shut chat for this fight.
function EN.Blocked(who)
    if who ~= "BiSHealing" or not EN.sentAt then return false end
    if GetTime() - EN.sentAt > EN.SHUT_WIN then return false end
    EN.chatShut = true
    return true
end
--- The press listener: only while the switch is on AND a loss of control holds you. Answers whether it listens.
function EN.ArmLossSay()
    local ev = EN.events
    if not (ev and ev.UnregisterEvent) then return false end
    local RD, want = NS.RD, false
    if RD and RD.Sw and RD.Sw("ccsay") then
        local LC = C_LossOfControl
        local okN, n = false, nil
        if LC and LC.GetActiveLossOfControlDataCount then okN, n = pcall(LC.GetActiveLossOfControlDataCount) end
        n = okN and plain(n) or nil
        want = n == nil and okN or (type(n) == "number" and n > 0)   -- hidden count: listen (the line checks again)
    end
    if want then pcall(ev.RegisterEvent, ev, "UI_ERROR_MESSAGE") else ev:UnregisterEvent("UI_ERROR_MESSAGE") end
    local on = RD and RD.Sw and RD.Sw("ccsay")             -- your own cast cut short: heard while the switch is on (rare)
    if on and ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_INTERRUPTED", "player")
    elseif not on then ev:UnregisterEvent("UNIT_SPELLCAST_INTERRUPTED") end
    if on then pcall(ev.RegisterEvent, ev, "ADDON_ACTION_BLOCKED") else ev:UnregisterEvent("ADDON_ACTION_BLOCKED") end   -- EN.Blocked
    return want and true or false
end

-- THE RIPTIDE BAR (16 Nov 2026; Radar.lua RD.RipCast keeps the clock). Six segments, one Chain Heal each; the bar drains
-- from the right; the LAST segment (the left end) holds the Riptide icon - dim while there is time for another Chain Heal,
-- lit with a red edge once there is not. Ticks only while a Riptide of yours stands.
EN.RIP_COL = { 0.30, 0.75, 1.00, 0.90 }
EN.RIP_GREEN = { 0.25, 0.85, 0.35, 0.90 }
EN.RIP_AMBER = { 1.00, 0.70, 0.15, 0.90 }
EN.RIP_RED = { 0.95, 0.20, 0.20, 0.90 }
EN.RIP_EVERY = 0.1
--[[ THE SYNERGY BAR (17 Nov 2026, Arn: "should we call the riptide bar the synergy bar, and have that smart math behind it" -
  "for the other classes"). One spell opens a window, another pays it off inside it: the shaman's Riptide -> Chain Heal,
  the paladin's Light's Vigil -> Holy Shock, the druid's Rejuvenation / Regrowth -> Swiftmend. The look stays (six
  icon-sized wide, the PAYOFF's icon in the first square, green / amber / red); the MATH is now yours:
  one payoff = your cast time off the book over your haste, never under your GCD (Mouse.lua's FM.SeqCastTime / FM.Haste /
  FM.SeqGcd - an instant one is one GCD), plus your lag (GetNetStats, world); the count starts when the cast you are in
  lands (UnitCastingInfo). fit = how many still land before it runs out: under 1 too late (the icon lit, red edged),
  under 2 red, under 3 amber, else green; the number on the bar's right says it. Every answer read plainly or not at all.
  THE SQUARES (Arn: "the numbers of squares depends how many cast they can get off at that time"): each square is ONE
  payoff of yours (cast + lag), as many as fit in the whole window - a 2.5 s Chain Heal in a 15 s Riptide is 5 with lag,
  a hasted 2 s one 7; the bit that does not make a whole cast is the short piece at the right end. More than `maxSquares`
  (a paladin's 30 s Vigil in 1.5 s GCDs) and they are drawn evenly, `maxSquares` of them - the colours still count yours. ]]
EN.SYN = { lagMax = 1.0, maxSquares = 12 }
--- Which synergy this character has, or nil: { kind, opener, payoff, sw }.
function EN.SynergyKind()
    local RD, FM = NS.RD, NS.FM
    if not RD then return nil end
    local function knows(n) return FM and FM.Ranks and #FM.Ranks(n) > 0 end
    if RD.RipKnown and RD.RipKnown() then return { kind = "rip", payoff = "Chain Heal", icon = RD.RIPTIDE or "Riptide", sw = "rip" } end
    if knows("Light's Vigil") then return { kind = "vigil", payoff = "Holy Shock", icon = "Holy Shock", sw = "vigil" } end
    if knows(RD.SWIFTMEND or "Swiftmend") then return { kind = "hot", payoff = "Swiftmend", icon = "Swiftmend", sw = "swift" } end
    return nil
end
--- The bar is wanted: a synergy known and its switch on.
function EN.SynergyKnown()
    local k = EN.SynergyKind()
    return (k and NS.RD.Sw(k.sw)) and true or false
end
local function plainNum(v) if NS.Secret and NS.Secret(v) then return nil end return type(v) == "number" and v == v and v or nil end
--- Your lag in seconds (world), plain, capped; 0 when the client does not say.
function EN.Lag()
    if not GetNetStats then return 0 end
    local ok, _, _, home, world = pcall(GetNetStats)
    local ms = ok and (plainNum(world) or plainNum(home)) or nil
    return ms and math.max(0, math.min(EN.SYN.lagMax, ms / 1000)) or 0
end
--- How long until the cast you are in lands (0 when none, or the client does not say).
function EN.CastLeft(now)
    if not UnitCastingInfo then return 0 end
    local ok, name, _, _, _, endMS = pcall(UnitCastingInfo, "player")
    local e = ok and name and plainNum(endMS) or nil
    if not e then return 0 end
    return math.max(0, e / 1000 - (now or GetTime()))
end
--- One payoff's time: the cast off the book over your haste, never under the GCD (an instant = one GCD).
function EN.PayTime(spell)
    local FM = NS.FM
    local gcd = (FM and FM.SeqGcd and FM.SeqGcd()) or 1.5
    local ct = (FM and FM.SeqCastTime and FM.SeqCastTime(spell)) or 2.5
    if spell ~= "Chain Heal" and FM and FM.CAST_GUESS and ct == FM.CAST_GUESS then ct = 0 end   -- (an instant: the book says 0)
    local haste = (FM and FM.Haste and FM.Haste()) or 0
    return math.max(gcd, ct / (1 + haste / 100))
end
--- The arithmetic, on its own: time left, one payoff, lag, the cast in hand -> fit, late, colour.
function EN.SynergyMath(left, pay, lag, castLeft)
    local step = math.max(0.1, (pay or 2.5) + (lag or 0))
    local room = (left or 0) - (castLeft or 0)
    local fit = room > 0 and math.floor(room / step + 1e-6) or 0
    local col = (fit < 2) and EN.RIP_RED or ((fit < 3) and EN.RIP_AMBER or EN.RIP_GREEN)
    return fit, fit < 1, col
end
--- Where the bar stands now: { len, left, icon, pay, ready } or nil (nothing open).
function EN.SynergyNow(now)
    local RD = NS.RD
    local k = EN.SynergyKind()
    if not (k and RD) then return nil end
    now = now or GetTime()
    local l, len
    if k.kind == "rip" then
        l = RD.ripLast
        len = RD.RipLength and RD.RipLength() or 15
    else
        l = RD.cueLast and RD.cueLast[k.kind]
        len = l and l.len
    end
    local left = l and l.untilAt and (l.untilAt - now) or 0
    local ready = true
    if k.kind == "hot" then ready = RD.SwiftReady and RD.SwiftReady(now) or false end
    return { kind = k.kind, len = len or 15, left = left, icon = k.icon, payoff = k.payoff, ready = ready }
end

function EN.RipBuild(q)
    if q.rip then return q.rip end
    local B = {}
    B.bar = CreateFrame("StatusBar", nil, q)
    B.bar:SetPoint("TOPLEFT", q, "TOPLEFT", 1, -1)
    B.bar:SetPoint("BOTTOMRIGHT", q, "BOTTOMRIGHT", -1, 1)
    B.bar:SetStatusBarTexture(EN.TEX)
    local c = EN.RIP_COL
    B.bar:SetStatusBarColor(c[1], c[2], c[3], c[4])
    B.bar:SetMinMaxValues(0, 1)
    B.bar:SetValue(0)
    -- THE ICON, THE LINES AND THE RED EDGE OVER THE FILL (Arn, 16 Nov: "keep riptide on top of the duration bar"): they
    -- sat on the box itself, and the bar - a child frame - drew its fill over them; now a layer of their own above it
    B.over = CreateFrame("Frame", nil, q)
    B.over:SetAllPoints(q)
    local bl = B.bar.GetFrameLevel and B.bar:GetFrameLevel()
    if type(bl) == "number" and B.over.SetFrameLevel then B.over:SetFrameLevel(bl + 2) end
    local top = B.over
    B.ticks = {}                                               -- made as the squares need them (ripShape)
    local RD = NS.RD
    -- a solid back under the icon (Arn's shot: "looks like it has an overlay on it" - the dim icon was see-through, the
    -- bar's green showed through it): the icon dims by greying, never by fading
    B.iconBack = top:CreateTexture(nil, "OVERLAY", nil, 1)
    B.iconBack:SetColorTexture(0.04, 0.04, 0.06, 1)
    B.icon = top:CreateTexture(nil, "OVERLAY", nil, 2)
    if B.icon.SetTexCoord then B.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, t = pcall(NS.SpellPic, (RD and RD.RIPTIDE) or "Riptide")
        if ok then pcall(B.icon.SetTexture, B.icon, t) end
    end
    B.count = top:CreateFontString(nil, "OVERLAY")              -- how many payoffs still land (the synergy bar)
    B.count:SetFont("Fonts\\ARIALN.TTF", 11, "OUTLINE")
    B.count:SetPoint("RIGHT", q, "RIGHT", -4, 0)
    B.count:SetTextColor(1, 1, 1, 1)
    B.late = {}
    for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = top:CreateTexture(nil, "OVERLAY", nil, 3)
        t:SetColorTexture(1, 0.2, 0.2, 1)
        B.late[side] = t
    end
    q.rip = B
    return B
end
--- The icon's light: 1 = full colour (the last stretch), less = greyed and darker - opaque either way.
function EN.RipIcon(B, k)
    if B.iconK == k then return end
    B.iconK = k
    B.icon:SetAlpha(1)
    if B.icon.SetDesaturated then pcall(B.icon.SetDesaturated, B.icon, k < 1) end
    B.icon:SetVertexColor(k, k, k, 1)
end
--- How many squares and how wide (a share of the bar): one payoff each, as many as fit in the window.
function EN.Squares(len, step)
    len, step = tonumber(len) or 15, math.max(0.1, tonumber(step) or 2.5)
    local n = math.max(1, math.floor(len / step + 1e-6))
    if n > EN.SYN.maxSquares then return EN.SYN.maxSquares, 1 / EN.SYN.maxSquares end
    return n, step / len
end
--- Lay the squares out on the box's size (called with every paint - the box can be narrowed, the cast time changes).
local function ripShape(q, B, n, share)
    local w, h = q:GetWidth(), q:GetHeight()
    if type(w) ~= "number" or type(h) ~= "number" or w <= 0 then return end
    n, share = n or 6, share or (1 / 6)
    local sw = (w - 2) * share
    B.n, B.sw = n, sw
    for k = 1, math.max(#B.ticks, n) do
        local t = B.ticks[k]
        if k <= n and not t then
            t = B.over:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(0, 0, 0, 0.8)
            t:SetWidth(1)
            B.ticks[k] = t
        end
        if t then
            local x = 1 + k * sw
            local show = k <= n and x < w - 2                  -- (the last square's right edge: a tick only inside the bar)
            if show then
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", q, "TOPLEFT", x, -1)
                t:SetPoint("BOTTOMLEFT", q, "BOTTOMLEFT", x, 1)
            end
            t:SetShown(show)
        end
    end
    local is = math.min(sw, h) - 2                         -- as big as the kick and the tools (the strip is their height)
    B.icon:SetSize(is, is)
    B.icon:ClearAllPoints()
    B.icon:SetPoint("CENTER", q, "LEFT", 1 + sw / 2, 0)
    if B.iconBack then                                     -- the WHOLE first square (Arn: "should not see that sliver of green to the
        B.iconBack:ClearAllPoints()                       -- left of riptide" - an icon-sized back left the square's edge showing)
        B.iconBack:SetPoint("TOPLEFT", q, "TOPLEFT", 1, -1)
        B.iconBack:SetPoint("BOTTOMLEFT", q, "BOTTOMLEFT", 1, 1)
        B.iconBack:SetWidth(math.max(1, sw))
    end
    local L = B.late
    local x0, x1 = 1, 1 + sw
    L.TOP:ClearAllPoints() L.TOP:SetPoint("TOPLEFT", q, "TOPLEFT", x0, -1) L.TOP:SetSize(sw, 2)
    L.BOTTOM:ClearAllPoints() L.BOTTOM:SetPoint("BOTTOMLEFT", q, "BOTTOMLEFT", x0, 1) L.BOTTOM:SetSize(sw, 2)
    L.LEFT:ClearAllPoints() L.LEFT:SetPoint("TOPLEFT", q, "TOPLEFT", x0, -1) L.LEFT:SetSize(2, h - 2)
    L.RIGHT:ClearAllPoints() L.RIGHT:SetPoint("TOPLEFT", q, "TOPLEFT", x1 - 2, -1) L.RIGHT:SetSize(2, h - 2)
end
local function ripLate(B, on) for _, t in pairs(B.late) do t:SetShown(on) end end
--- The bar's own parts seen or not (Revelation's CRIT hangs on the same box and stays).
local function ripParts(B, on)
    if B.parts == on then return end
    B.parts = on
    for _, t in ipairs({ B.bar, B.iconBack, B.icon, B.count }) do t:SetShown(on) end
    if not on then
        ripLate(B, false)
        for _, t in ipairs(B.ticks) do t:Hide() end
    end
end
function EN.RipPaint()
    local q = EN.heads and EN.heads.rip
    local RD = NS.RD
    if not (q and q:IsShown() and RD) then return false end
    if not EN.BarUp() then                                     -- (the line on the boxes says it: nothing up here, no ticker)
        if q.rip then ripParts(q.rip, false) end
        q:SetScript("OnUpdate", nil)
        q.ripTicking = nil
        return false
    end
    local B = EN.RipBuild(q)
    ripParts(B, true)
    local now = GetTime()
    local st = EN.SynergyNow(now)
    local step = (st and EN.PayTime(st.payoff) or 2.5) + EN.Lag()
    ripShape(q, B, EN.Squares(st and st.len or 15, step))
    if st and st.icon and B.iconName ~= st.icon and C_Spell and C_Spell.GetSpellTexture then   -- the payoff's own icon
        B.iconName = st.icon
        local ok, t = pcall(NS.SpellPic, st.icon)
        if ok then pcall(B.icon.SetTexture, B.icon, t) end
    end
    local left = st and st.left or 0
    if left <= 0 then
        B.bar:SetValue(0)
        EN.RipIcon(B, 0.3)
        ripLate(B, false)
        if B.count.text ~= "" then B.count.text = "" B.count:SetText("") end
        q:SetScript("OnUpdate", nil)
        q.ripTicking = nil                                 -- (so the next Riptide starts the ticker again, however this ended)
        if RD.RipMarks then RD.RipMarks() end
        return false
    end
    local len = st.len
    B.bar:SetMinMaxValues(0, len)
    B.bar:SetValue(left)
    -- THE COLOUR (Arn, 16 Nov: "green half way amber 2 chain heals left red", then "red on last 2") - counted now in YOUR
    -- payoffs (EN.SynergyMath): the last two red, two to three amber, more green; under one, too late
    local fit, late, col = EN.SynergyMath(left, EN.PayTime(st.payoff), EN.Lag(), EN.CastLeft(now))
    B.fit = fit
    B.bar:SetStatusBarColor(col[1], col[2], col[3], col[4])
    if not st.ready then EN.RipIcon(B, 0.3) late = false   -- (Swiftmend cooling: nothing to pay off with yet)
    else EN.RipIcon(B, late and 1 or 0.55) end
    ripLate(B, late)
    local word = late and "" or tostring(fit)
    if B.count.text ~= word then B.count.text = word B.count:SetText(word) end
    if not q.ripTicking then
        q.ripTicking, q.ripAcc = true, 0
        q:SetScript("OnUpdate", function(self, e)
            self.ripAcc = (self.ripAcc or 0) + (tonumber(e) or 0)
            if self.ripAcc < EN.RIP_EVERY then return end
            self.ripAcc = 0
            local R = NS.RD                                    -- an older Riptide ran out: its mark goes now
            if R and R.ripNext and GetTime() >= R.ripNext and R.RipMarks then R.RipMarks() end
            if not EN.RipPaint() then self.ripTicking = nil end
        end)
    end
    return true
end

--[[ PARTY MANA (16 Nov 2026, Arn: "the mana thing is so i have a better clue of when to drop mana tide since it hits the
  whole party ... show party bars that are only mana and a way to only show once they are all below a certain percentage" -
  "lets make it 50% not too early not too late" - "up top where the riptide duration and los goes"). The top row's last box:
  one thin bar per mana user in YOUR group (Mana Tide's reach: your party, your raid group), the game's own mana handed
  over untouched, each bar's colour from a curve the client evaluates on their mana % - see-through above EN.MANA_LINE,
  blue under it. So a bar shows only once that person is under the line.
  AND EVERYONE: the Mana Tide button gets a glow that sits under a chain of plain frames, one per mana user, each frame's
  alpha that person's curve alpha (1 under the line, 0 over). A child's alpha is its parents' multiplied: the glow shows
  only when EVERY link is 1 - all of them under the line - with nothing compared by us (Forever hides the numbers in a
  fight). Whether SetAlpha takes the hidden alpha is probed (EN.chainSeen, /bish alpha radar mana). Repainted on the
  radar's own tick, every EN.MANA_EVERY s; the members are picked at layout (out of a fight). ]]
EN.MANA_LINE = 0.5
EN.MANA_COL = { 0.30, 0.55, 1.00 }
EN.MANA_EVERY = 0.5
EN.MANA_MAX = 5
EN.MANA_CLASSES = { PRIEST = true, MAGE = true, WARLOCK = true, SHAMAN = true, PALADIN = true, DRUID = true, HUNTER = true }
function EN.ManaCurve()
    if EN.manaCurve then return EN.manaCurve end
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor) then return nil end
    local ok, c = pcall(C_CurveUtil.CreateColorCurve)
    if not ok or not c or not c.AddPoint then return nil end
    if c.SetType and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear then pcall(c.SetType, c, Enum.LuaCurveType.Linear) end
    local C, x = EN.MANA_COL, EN.MANA_LINE
    pcall(c.AddPoint, c, 0.00, CreateColor(C[1], C[2], C[3], 1))
    pcall(c.AddPoint, c, x, CreateColor(C[1], C[2], C[3], 1))
    pcall(c.AddPoint, c, x + 0.0001, CreateColor(C[1], C[2], C[3], 0))
    pcall(c.AddPoint, c, 1.00, CreateColor(C[1], C[2], C[3], 0))
    EN.manaCurve = c
    return c
end
--- Your group's mana users (out of a fight): the party, or your raid group.
function EN.ManaUnits()
    local out, cand = {}, {}
    if IsInRaid and IsInRaid() then
        local own
        for i = 1, 40 do
            if UnitIsUnit and plain(UnitIsUnit("raid" .. i, "player")) == true and GetRaidRosterInfo then
                local ok, _, _, sub = pcall(GetRaidRosterInfo, i)
                if ok then own = plain(sub) end
            end
        end
        for i = 1, 40 do
            local ok, _, _, sub = false, nil, nil, nil
            if GetRaidRosterInfo then ok, _, _, sub = pcall(GetRaidRosterInfo, i) end
            if ok and own and plain(sub) == own then cand[#cand + 1] = "raid" .. i end
        end
    else
        cand = { "player", "party1", "party2", "party3", "party4" }
    end
    for _, u in ipairs(cand) do
        local okE, there = pcall(UnitExists, u)
        local okC, _, tok = pcall(UnitClass, u)
        if okE and plain(there) == true and okC and EN.MANA_CLASSES[plain(tok) or ""] then out[#out + 1] = u end
        if #out >= EN.MANA_MAX then break end
    end
    return out
end
--- PARTY MANA IN THE FUEL STRIP: a block at the strip's right end, before the regen readout, while the deck and its
--- switch say so. Answers the block (shown) or nil (hidden).
function EN.ManaHost(rail)
    local RD = NS.RD
    local want = rail and RD and RD.Deck and RD.Deck() and RD.Sw and RD.Sw("mana")
    local h = EN.manaHost
    if not want then
        if h then h:Hide() end
        return nil
    end
    if not h then
        h = CreateFrame("Frame", nil, rail)
        h.edges = {}
        local dim = RD.DIM or { 0.22, 1.00, 0.53, 0.4 }
        for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
            local t = h:CreateTexture(nil, "BORDER")
            t:SetColorTexture(dim[1], dim[2], dim[3], dim[4] or 1)
            if side == "TOP" or side == "BOTTOM" then
                t:SetPoint(side .. "LEFT", h, side .. "LEFT") t:SetPoint(side .. "RIGHT", h, side .. "RIGHT") t:SetHeight(1)
            else
                t:SetPoint("TOP" .. side, h, "TOP" .. side) t:SetPoint("BOTTOM" .. side, h, "BOTTOM" .. side) t:SetWidth(1)
            end
            h.edges[#h.edges + 1] = t
        end
        EN.manaHost = h
    end
    local E = EN.GAUGE
    h:ClearAllPoints()
    h:SetPoint("RIGHT", rail, "RIGHT", -E.right - (EN.jmpW or 0), 0)
    h:SetSize(E.mana, E.h - 4)
    h:Show()
    return h
end
function EN.ManaBuild(q)
    if q.mana then return q.mana end
    local M = { bars = {} }
    for k = 1, EN.MANA_MAX do
        local b = CreateFrame("StatusBar", nil, q)
        b:SetOrientation("VERTICAL")
        b:SetStatusBarTexture(EN.TEX)
        b:SetMinMaxValues(0, 1)
        b:SetValue(0)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints(b)
        b.bg:SetColorTexture(EN.MANA_COL[1], EN.MANA_COL[2], EN.MANA_COL[3], 0.12)
        b:Hide()
        M.bars[k] = b
    end
    q.mana = M
    return M
end
--- The glow on the Mana Tide button, under its chain of one frame per mana user (built out of a fight).
function EN.TideChain()
    local RD = NS.RD
    local b = RD and RD.tide
    if not b or EN.chain then return EN.chain end
    if InCombatLockdown and InCombatLockdown() then return nil end
    local links, parent = {}, b
    for k = 1, EN.MANA_MAX do
        local f = CreateFrame("Frame", nil, parent)
        f:SetAllPoints(b)
        if f.SetFrameLevel and b.GetFrameLevel then
            local lvl = b:GetFrameLevel()
            if type(lvl) == "number" then f:SetFrameLevel(lvl + 2 + k) end
        end
        links[k] = f
        parent = f
    end
    local top = links[#links]
    local glow = {}
    for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = top:CreateTexture(nil, "OVERLAY", nil, 7)
        t:SetColorTexture(0.35, 0.85, 1.00, 1)
        if side == "TOP" or side == "BOTTOM" then
            t:SetPoint(side .. "LEFT", top, side .. "LEFT", -2, side == "TOP" and 2 or -2)
            t:SetPoint(side .. "RIGHT", top, side .. "RIGHT", 2, side == "TOP" and 2 or -2)
            t:SetHeight(2)
        else
            t:SetPoint("TOP" .. side, top, "TOP" .. side, side == "LEFT" and -2 or 2, 2)
            t:SetPoint("BOTTOM" .. side, top, "BOTTOM" .. side, side == "LEFT" and -2 or 2, -2)
            t:SetWidth(2)
        end
        glow[#glow + 1] = t
    end
    EN.chain = { links = links, glow = glow }
    return EN.chain
end
--- Out of a fight: who the bars are for, and where they stand in the box.
function EN.ManaLayout()
    local q = EN.manaHost
    if not q then return false end
    local M = EN.ManaBuild(q)
    if not (InCombatLockdown and InCombatLockdown()) then EN.manaUnits = EN.ManaUnits() end
    local units = EN.manaUnits or {}
    local w, h = q:GetWidth(), q:GetHeight()
    local n = #units
    if type(w) ~= "number" or type(h) ~= "number" or w <= 0 then return false end
    local bw = n > 0 and math.max(2, math.floor((w - 3 - (n - 1)) / n)) or 0
    for k, b in ipairs(M.bars) do
        if k <= n and q:IsShown() then
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", q, "BOTTOMLEFT", 2 + (k - 1) * (bw + 1), 2)
            b:SetSize(bw, h - 4)
            b.unit = units[k]
            b:Show()
        else
            b.unit = nil
            b:Hide()
        end
    end
    EN.TideChain()
    EN.lastMana = 0
    EN.ManaPaint()
    return true
end
--- Each bar its mana and its curve colour; each chain link its curve alpha. Answers how many bars painted.
function EN.ManaPaint()
    local q = EN.manaHost
    local chain = EN.chain
    local on = q and q:IsShown()
    local curve = EN.ManaCurve()
    local n, refused = 0, false
    local units = EN.manaUnits or {}
    if chain then
        for k, f in ipairs(chain.links) do
            local u = on and units[k]
            if not on or #units == 0 then
                f:SetAlpha(k == 1 and 0 or 1)                -- no box, or nobody: no glow
            elseif not u then
                f:SetAlpha(1)                                -- an unused link lets the rest decide
            else
                local ok, col = false, nil
                if curve and UnitPowerPercent then ok, col = pcall(UnitPowerPercent, u, 0, true, curve) end
                local set = false
                if ok and type(col) == "table" and col.GetRGBA then
                    set = pcall(function() local _, _, _, a = col:GetRGBA() f:SetAlpha(a) end)
                end
                if not set then refused = true f:SetAlpha(0) end
            end
        end
        EN.chainSeen = (not on) and "box off" or (#units == 0 and "nobody") or (refused and "refused") or "chained"
    end
    if not (on and q.mana) then return 0 end
    for _, b in ipairs(q.mana.bars) do
        local u = b.unit
        if u and b:IsShown() then
            local okM, mx = pcall(UnitPowerMax, u, 0)
            local okV, v = pcall(UnitPower, u, 0)
            if okM and okV then pcall(b.SetMinMaxValues, b, 0, mx) pcall(b.SetValue, b, v) end
            local ok, col = false, nil
            if curve and UnitPowerPercent then ok, col = pcall(UnitPowerPercent, u, 0, true, curve) end
            if not (ok and type(col) == "table" and col.GetRGBA and pcall(function() b:SetStatusBarColor(col:GetRGBA()) end)) then
                b:SetStatusBarColor(EN.MANA_COL[1], EN.MANA_COL[2], EN.MANA_COL[3], 1)   -- no curve: always shown
            end
            n = n + 1
        end
    end
    return n
end
function EN.ManaTick()
    local now = GetTime()
    if EN.lastMana and now - EN.lastMana < EN.MANA_EVERY then return end
    EN.lastMana = now
    EN.ManaPaint()
end
--- `/bish alpha radar mana`: who the bars are for, and whether the "everyone low" glow could be chained.
function EN.ManaStatus()
    local names = {}
    for _, u in ipairs(EN.manaUnits or {}) do names[#names + 1] = u end
    local line = string.format("party mana: line %d%%, bars for %s, glow %s, box %s", EN.MANA_LINE * 100,
        #names > 0 and table.concat(names, " ") or "nobody", tostring(EN.chainSeen or "not built"),
        tostring(EN.manaHost and EN.manaHost:IsShown() or false))
    if NS.Print then NS.Print(line) end
    return line
end

--- `/bish alpha radar box`: the target box's own numbers - how bright each layer is, its bar's colour, what the enemy
--- check last said (Arn, 16 Nov: "the target is right next to me and its dim").
function EN.BoxStatus()
    local function num(v) if v == nil then return "nil" end if secret(v) then return "hidden" end
        return type(v) == "number" and string.format("%.2f", v) or tostring(v) end
    local sp
    for _, s in ipairs((NS.RD and NS.RD.spokes) or {}) do if s.unit == "target" then sp = s end end
    if not sp then
        local line = "target box: none placed"
        if NS.Print then NS.Print(line) end
        return line
    end
    local e = sp.en
    local r, g, b, a
    if e and e.bar and e.bar.GetStatusBarColor then r, g, b, a = e.bar:GetStatusBarColor() end
    local tex = e and e.bar and e.bar.GetStatusBarTexture and e.bar:GetStatusBarTexture()
    local ta = tex and tex.GetAlpha and tex:GetAlpha()
    local line = string.format("target box: box %s (shown %s), pip %s, plate %s, bar %s, fill %s, colour %s %s %s %s, enemy check %s, range %s",
        num(e and e.box:GetAlpha()), tostring(e and e.box:IsShown()), num(sp.heal and sp.heal:GetAlpha()),
        num(sp.deckPlate and sp.deckPlate:GetAlpha()), num(e and e.bar:GetAlpha()), num(ta), num(r), num(g), num(b), num(a),
        tostring(NS.FG and NS.FG.hostileSeen), tostring(NS.FG and NS.FG.rangeSeen))
    if NS.Print then NS.Print(line) end
    return line
end

--- `/bish alpha radar tot`: what the game said the last time ITS TARGET's class had to be looked for.
function EN.FoldStatus()
    local okC, _, tok = pcall(UnitClass, "targettarget")
    local cls = not okC and "error" or tok == nil and "none" or secret(tok) and "hidden" or tostring(tok)
    local curve = (C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean) and "yes" or "no"
    local function kind(ok, v) if not ok then return "error" end if v == nil then return "nil" end
        if secret(v) then return "hidden" end return tostring(v) end
    local okX, ex = pcall(UnitExists, "targettarget")
    local okA, foe = pcall(UnitCanAttack, "player", "targettarget")
    local okN, nm = pcall(GetUnitName, "targettarget", false)
    local nmK = not okN and "error" or nm == nil and "nil" or secret(nm) and "hidden" or "plain"
    cls = cls .. ", exists " .. kind(okX, ex) .. ", enemy " .. kind(okA, foe) .. ", name " .. nmK
    local line = string.format("its target: class now %s, curve %s, last look: %s", cls, curve,
        EN.foldSeen and (#EN.foldSeen > 0 and table.concat(EN.foldSeen, ", ") or "nobody to ask") or "not looked yet")
    if NS.Print then NS.Print(line) end
    return line
end

--- Their health into the bar, untouched, in their class colour. Answers true when painted.
function EN.Paint(sp)
    if not console() or not (sp and sp.unit) then
        if sp and sp.en then sp.en.box:Hide() end
        return false
    end
    local e = EN.Box(sp)
    if not e then return false end
    local unit = sp.unit
    local okM, mx = pcall(UnitHealthMax, unit)
    local okV, v = pcall(UnitHealth, unit)
    if okM and okV then
        pcall(e.bar.SetMinMaxValues, e.bar, 0, mx)
        pcall(e.bar.SetValue, e.bar, v)
        if NS.RO then NS.RO.Trail(e, sp, mx, v) end                 -- (what they just lost drains away behind it)
    end
    EN.Incoming(sp, okM and mx or nil)
    local FG = NS.FG
    local cls
    if UnitClass then
        local ok, _, token = pcall(UnitClass, unit)
        if ok then cls = plain(token) end
    end
    local c = (FG and FG.CLASS_COLOR and FG.CLASS_COLOR[cls or ""]) or EN.FALLBACK
    if type(unit) == "string" and unit:find("pet", 1, true) then c = EN.PET end     -- a pet: never its owner's class
    local gone = false
    if UnitIsDeadOrGhost then
        local okD, dead = pcall(UnitIsDeadOrGhost, unit)
        if okD and plain(dead) == true then c = (FG and FG.DEAD_COLOR) or { 0.35, 0.10, 0.10 } gone = true end
    end
    local YO = sp.ru and NS.YO or nil                              -- your own colours and number, the new deck (Yours.lua)
    local mine = YO and not gone and YO.Colour(sp, e, c == EN.PET)
    if YO then YO.Num(sp, gone) end
    if type(mine) == "table" then c = mine end
    local pair = sp.pair
    if pair == nil then pair = NS.FA and NS.FA.PairOf(sp) end      -- a target box: "target" / "tot", yours or the main tank's
    if mine == true then                                            -- (the client painted it by their health)
    elseif not cls and pair == "tot" then
        local r, g, b = EN.FoldClass(unit, c)              -- the game hid its class: find it among the group
        pcall(e.bar.SetStatusBarColor, e.bar, r, g, b, 1)
        c = { r, g, b }                                    -- and the enemy check's "friendly" colour is that one
    else
        e.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
    end
    -- AN ENEMY IS RED (Arn: "enemies in target and target of target showing up with green health bars"): only the
    -- target box's two units can be a foe; the grid's own road, a secret answer goes through the client's curve
    if pair and FG and FG.PaintHostile then FG.PaintHostile(e, unit, c) end
    e.box:Show()
    EN.PaintStatus(sp)
    return not (pair and NS.FA.Nobody(unit))               -- a target box with nobody in it: no signs, no icons (Auras.lua, FA.Again)
end

--[[ DEAD / OFFLINE / AFK ACROSS THE BAR (17 Nov 2026, Arn: "do our frames show as dead afk and offline?" - the grid did, the
  deck only darkened a dead bar - "yes add it to the deck big letter across the health bar dead dark red offline grey
  afk white"). The grid's own answer (FG.StatusWord: OFFLINE wins over DEAD, AFK last - the one that can go secret
  mid-fight, then it simply is not shown), one word big across the box's health bar, under the heal cue's layer.
  Repainted with the box (EN.Paint) and when someone logs out or in (UNIT_CONNECTION) or goes AFK (PLAYER_FLAGS_CHANGED). ]]
EN.STATUS = {
    DEAD = { 0.78, 0.10, 0.10 },
    OFFLINE = { 0.62, 0.62, 0.66 },
    AFK = { 1, 1, 1 },
    size = 0.72, min = 9, max = 22, floor = 6, pad = 4,
}
--- The word for a box: DEAD, OFFLINE, AFK or nil; and whether a res is on its way (it still reads DEAD, with the res beside it).
function EN.StatusOf(unit)
    -- NOBODY THERE IS NOT "OFFLINE" (17 Nov, Arn's shot: the empty TARGET / ITS TARGET boxes read OFFLINE - the game
    -- answers "not connected" for a unit that does not exist): a word only for someone who plainly IS there
    if not (unit and UnitExists) then return nil end
    local okE, there = pcall(UnitExists, unit)
    if not (okE and NS.Plain(there) == true) then return nil end
    local FG = NS.FG
    local w = FG and FG.StatusWord and FG.StatusWord(unit)
    if type(w) ~= "string" then return nil end
    if w:find("^rez") then return "DEAD", true end
    return EN.STATUS[w] and w or nil
end
--- A RES IS ON ITS WAY (27 Dec 2026, Arn's pick): the res picture left of the word DEAD, so nobody else starts one. No room
--- for both: the picture alone. Out of the middle of the health only as far as the word needs.
EN.RES_ATLAS, EN.RES_TEX = "RaidFrame-Icon-Rez", "Interface\\RaidFrame\\Raid-Icon-Rez"     -- (Blizzard's own raid frames, this client's; an older one's)
function EN.PaintRes(sp, on, bw, bh)
    local e = sp.en
    local r, fs = e.res, e.status
    local at = sp.ru and NS.RU.At(sp, on or (fs and fs.word == "DEAD")) or nil
    if not on then
        if r and r:IsShown() then
            r:Hide()
            if at then fs:ClearAllPoints() fs:SetPoint("LEFT", e.bar, "LEFT", at.x, at.y) fs:Show() return false end
            fs:ClearAllPoints()
            fs:SetPoint("CENTER", e.bar, "CENTER", 0, 0)
            fs:Show()
        end
        return false
    end
    if not r then
        r = e.statusTop:CreateTexture(nil, "OVERLAY", nil, 7)
        local has = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(EN.RES_ATLAS)
        if has and r.SetAtlas then r:SetAtlas(EN.RES_ATLAS, false) else r:SetTexture(EN.RES_TEX) end
        e.res = r
    end
    if r:IsShown() and r.forW == bw and r.forH == bh then return true end
    r.forW, r.forH = bw, bh
    if at then                                             -- the ruler's: the picture, then the word, both at the left
        r:SetSize(at.pic, at.pic)
        r:ClearAllPoints()
        r:SetPoint("LEFT", e.bar, "LEFT", at.x, at.y)
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", r, "RIGHT", 4 * at.m.u, 0)
        fs:SetShown(at.pic + 4 * at.m.u + fs:GetStringWidth() <= at.room + 4 * at.m.u)
        r:Show()
        return true
    end
    local h = type(bh) == "number" and bh > 0 and bh or 20
    local px = math.floor(math.max(10, math.min(24, h - 2)))
    r:SetSize(px, px)
    r:ClearAllPoints()
    fs:ClearAllPoints()
    local okW, tw = pcall(fs.GetStringWidth, fs)
    local both = okW and type(tw) == "number" and type(bw) == "number" and tw + px + 3 <= bw - EN.STATUS.pad
    if both then
        fs:SetPoint("CENTER", e.bar, "CENTER", (px + 3) / 2, 0)
        r:SetPoint("RIGHT", fs, "LEFT", -3, 0)
    else
        fs:SetPoint("CENTER", e.bar, "CENTER", 0, 0)
        r:SetPoint("CENTER", e.bar, "CENTER", 0, 0)
    end
    fs:SetShown(both)
    r:Show()
    return true
end
function EN.PaintStatus(sp)
    local e = sp and sp.en
    if not e then return nil end
    local word, res
    if sp.pretend then word, res = sp.pretend[1], sp.pretend[2]           -- (`/bish signs`: a made-up one for a moment)
    elseif sp.unit then word, res = EN.StatusOf(sp.unit) end
    if not e.status and not word then return nil end
    if not e.status then
        local S = EN.STATUS
        -- ITS OWN LAYER OVER THE BAR (6 Dec 2026, Arn's shot: "whats hiding between the mana bar and the health bar" -
        -- an AFK written on the box itself sat UNDER the health bar, a child frame, and only its top showed through
        -- the see-through mana header). Above the overheal bands (bar + 3), so a full bar cannot cover it.
        local top = CreateFrame("Frame", nil, e.box)
        top:SetAllPoints(e.box)
        local lvl = e.bar.GetFrameLevel and e.bar:GetFrameLevel()
        if type(lvl) == "number" and top.SetFrameLevel then top:SetFrameLevel(lvl + 4) end
        e.statusTop = top
        local fs = top:CreateFontString(nil, "OVERLAY", nil, 7)
        fs:SetFont("Fonts\\ARIALN.TTF", S.min, "THICKOUTLINE")
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        -- in the middle of the HEALTH BAR, not of the whole box (6 Dec 2026, Arn: "lower it so it can be right in the middle
        -- of the health bar" - centred on the box it sat half on the name header); the bar moves with the header, so it follows
        fs:SetPoint("CENTER", e.bar, "CENTER", 0, 0)
        e.status = fs
    end
    local fs = e.status
    -- THE WORD FITS ITS BAR (27 Dec 2026, the first raid picture: "FFLIN", cut at both ends): as tall as the health bar
    -- allows, then as wide as the box, measured again when either changes
    local bw, bh = sp.deckW or e.box:GetWidth(), e.bar:GetHeight()
    if sp.ru then
        if fs.word ~= word or fs.ruSet ~= sp.ru then
            local RU = NS.RU
            local at = RU.At(sp, word == "DEAD")
            fs.word, fs.ruSet, fs.forW = word, sp.ru, nil
            -- the health of the dead is grey all over: seen from the corner of an eye
            local gone = word == "DEAD" or word == "OFFLINE"
            RU.Fill(e.bg, gone and RU.DEAD or RU.LOST)
            fs:SetText(word or "")
            if word then
                local _, fits = RU.FitWord(fs, at)
                if not fits and word == "OFFLINE" then fs:SetText("OFF") RU.FitWord(fs, at) end
                local c = gone and RU.GONE or RU.INK
                fs:SetTextColor(c[1], c[2], c[3], 1)
            end
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", e.bar, "LEFT", at.x, at.y)
            RU.Ground(e.statusTop, fs, at.m):SetShown(word ~= nil)
            fs:SetShown(word ~= nil)
            if e.res then e.res:Hide() end
        end
        if res or e.res then EN.PaintRes(sp, res and word == "DEAD", bw, bh) end
        return word
    end
    if fs.ruBack then fs.ruBack:Hide() end
    if fs.word ~= word or (word and (fs.forW ~= bw or fs.forH ~= bh)) then
        fs.word, fs.forW, fs.forH = word, bw, bh
        fs:SetText(word or "")
        if word then
            local S, RD = EN.STATUS, NS.RD
            local px = math.floor(math.max(S.min, math.min(S.max, (type(bh) == "number" and bh > 0 and bh or 20) * S.size)))
            local room = type(bw) == "number" and bw > 0 and bw - S.pad or nil
            local _, fits = RD.FitLetters(fs, "Fonts\\ARIALN.TTF", px, S.floor, room)
            if not fits and word == "OFFLINE" then          -- the smallest raid box: the short word
                fs:SetText("OFF")
                RD.FitLetters(fs, "Fonts\\ARIALN.TTF", px, S.floor, room)
            end
        end
        local c = word and EN.STATUS[word]
        if c then fs:SetTextColor(c[1], c[2], c[3], 1) end
        if word then fs:Show() else fs:Hide() end
        if e.res then e.res:Hide() end                                    -- (placed again beside the new word)
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", e.bar, "CENTER", 0, 0)
    end
    if res or e.res then EN.PaintRes(sp, res and word == "DEAD", bw, bh) end
    return word
end
--- Everyone's word again (someone logged out or in, went AFK or came back).
function EN.PaintStatusAll()
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        if sp.en and sp.en.box:IsShown() then EN.PaintStatus(sp) end
    end
end

--[[ THE SHIELD ON THE DECK (27 Dec 2026, Arn: "we can see shields, but I haven't put the shields on there ... Blizzard is
  basically giving us a secret hose. We just need to tell it where to point it"). Classic has drawn both since October; the
  deck never did. How much a shield still takes (UnitGetTotalAbsorbs) is a thin pale line along the top of the health, from
  the left, as long as the shield is against their full health - a line, so the missing health on the right stays in sight.
  Healing a debuff will swallow (UnitGetTotalHealAbsorbs) is the end of the health gone dark, as in classic. Both handed
  over untouched, on the game's own events only; nothing ticks. Switch `shield`, on. ]]
EN.SHIELD_H = 4
EN.SHIELD = { 1.00, 0.97, 0.80, 0.95 }                    -- art
EN.HABS = { 0.28, 0.02, 0.07, 0.92 }                      -- art (FG.HEAL_ABSORB)
EN.HEAL_EVENTS = { "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" }
function EN.Shield(sp)
    local e = sp and sp.en
    if not (e and e.shield and sp.unit) then return false end
    local RD = NS.RD
    local on = not (RD and RD.Sw) or RD.Sw("shield")
    e.shield:SetShown(on)
    e.habs:SetShown(on)
    if not on then return false end
    local okM, mx = pcall(UnitHealthMax, sp.unit)
    if not okM then return false end
    EN.Pour(UnitGetTotalAbsorbs, e.shield, sp.unit, mx)
    EN.Pour(UnitGetTotalHealAbsorbs, e.habs, sp.unit, mx)
    return true
end
--- One amount of the game's straight into a bar, never looked at.
function EN.Pour(ask, bar, unit, mx)
    if type(ask) ~= "function" then return false end
    local ok, v = pcall(ask, unit)
    if not ok then return false end
    if v == nil then v = 0 end
    pcall(bar.SetMinMaxValues, bar, 0, mx)
    pcall(bar.SetValue, bar, v)
    return true
end

--- Heals on their way into the box's incoming bar, untouched, on their max (asked here when not handed). True = drawn.
function EN.Incoming(sp, mx)
    local e = sp and sp.en
    if not (e and sp.unit and UnitGetIncomingHeals) then return false end
    if mx == nil then
        local okM, m = pcall(UnitHealthMax, sp.unit)
        if not okM then return false end
        mx = m
    end
    local ok, v = pcall(UnitGetIncomingHeals, sp.unit)
    if not ok then return false end
    if v == nil then v = 0 end
    pcall(e.inc.SetMinMaxValues, e.inc, 0, mx)
    pcall(e.inc.SetValue, e.inc, v)
    -- the overheal is the SAME value on the same scale, filling from the other end (the grid's bargain)
    pcall(e.over.SetMinMaxValues, e.over, 0, mx)
    pcall(e.over.SetValue, e.over, v)
    return true
end

--[[ THE TARGET BOX IS NEVER DIMMED (16 Nov 2026, Arn: "the target enemy health is too dim"). The range asked is your
  HEAL's, and a heal never reaches an enemy - so your target, a mob most of the time, was greyed out as "out of range".
  ITS TARGET (a friend, mostly - the one you heal) keeps the dimming, with the grid's own hostile check (mayBeHostile:
  a plain enemy stays bright). ]]
function EN.PaintRange(sp, unit)
    local FG = NS.FG
    local box = sp and sp.en and sp.en.box
    if not (box and FG and FG.PaintRange) then return nil end
    unit = unit or sp.unit
    -- THE RESOURCE BAR DIMS WITH THE HEALTH (27 Dec 2026, the first raid picture: out of range the health went dark and a
    -- bright blue bar was left - it read as their health)
    local foot = EN.HasFoot(sp) and sp.foot or nil
    box.dimToo = foot
    local pair = sp.pair
    if pair == nil then pair = NS.FA and NS.FA.PairKind(unit) end
    if pair == "target" then
        box:SetAlpha(1)
        if foot then foot:SetAlpha(1) end
        return 1
    end
    box.mayBeHostile = (pair == "tot") or nil
    local ok, a = pcall(FG.PaintRange, box, unit)
    return ok and a or nil
end

--- Range: the grid's own dimming on each box (the box, never the secure pip). While the console shows.
function EN.Range()
    if not console() then return 0 end
    local FG, n = NS.FG, 0
    if not (FG and FG.PaintRange) then return 0 end
    -- which spell measures range is the same for every box: asked ONCE a tick, the grid's own way (FG.tickRange)
    local mine = FG.tickRange == nil and NS.FM and NS.FM.RangeSpell
    if mine then
        local ok, spell, id = pcall(NS.FM.RangeSpell)
        FG.tickRange = ok and { spell, id } or nil
    end
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        if sp.en and sp.unit and sp.en.box:IsShown() then
            EN.PaintRange(sp)
            n = n + 1
        end
    end
    if mine then FG.tickRange = nil end
    return n
end

--- The ghost: your heal after the heals on their way, as long as the heal is against their max (a secret, the client's sum).
--- nil heal = gone.
function EN.Ghost(sp, heal)
    -- the radar's mini bars take the same heal (MiniBars.lua): one road from Overheal.lua for both views
    if NS.MB and NS.MB.Ghost then NS.MB.Ghost(sp, heal) end
    local e = sp and sp.en
    if not e then return false end
    if not (heal and console() and sp.unit and e.box:IsShown()) then e.ghost:Hide() e.overHover:Hide() return false end
    local okM, mx = pcall(UnitHealthMax, sp.unit)
    if not okM or not pcall(e.ghost.SetMinMaxValues, e.ghost, 0, mx) then e.ghost:Hide() e.overHover:Hide() return false end
    pcall(e.ghost.SetValue, e.ghost, heal)
    e.ghost:Show()
    -- what your heal would waste on top of the heals already coming: the fainter band, on from the first one's end
    pcall(e.overHover.SetMinMaxValues, e.overHover, 0, mx)
    pcall(e.overHover.SetValue, e.overHover, heal)
    e.overHover:Show()
    return true
end

--- Into the console or back to the radar: bars or glyphs, and where the click word sits. Out of a fight (the layouts).
function EN.Layout(con)
    local RD = NS.RD
    for _, sp in ipairs((RD and RD.spokes) or {}) do
        local b = sp.heal
        if b then
            for _, face in ipairs({ b.beat, b.redFace, b.amberFace }) do
                if face then if con then face:Hide() else face:Show() end end
            end
            if sp.los then
                sp.los:ClearAllPoints()
                sp.los:SetPoint(EN.HeadSpot("los", sp))    -- the header's LOS box, the console's or the radar's alert row
            end
            if NS.OV and NS.OV.Anchor and sp.over then NS.OV.Anchor(sp) end
            if con then
                EN.Box(sp)
                EN.Size(sp)
                EN.Paint(sp)
                EN.Shield(sp)
            elseif sp.en then
                sp.en.box:Hide()
                sp.en.ghost:Hide()
                sp.en.overHover:Hide()
            end
        end
    end
    if con then EN.Range() end
    EN.HeadBoxes()                                                      -- the three boxes on the surface showing now
    -- heals on their way: heard only while the console shows (a raid's predictions cost nothing on the radar)
    if EN.events and EN.events.UnregisterEvent then
        for _, ev in ipairs(EN.HEAL_EVENTS) do
            if con then pcall(EN.events.RegisterEvent, EN.events, ev) else EN.events:UnregisterEvent(ev) end
        end
    end
    EN.ArmHeadMana(con)                                                 -- the header's mana fill: who, and its events
    EN.ArmLossSay()                                                     -- the switch may have changed
end

--[[ THE FUEL STRIP ON TOP (Arn, 12 Nov: "all engineering can get a barebones mana guage on top from the rader its own
  version" - "with the bingo and mana regen 5 second rule but much smaller"). Not a second gauge: the radar's own tape
  (RD.gauge - your mana, the boss's red past it, BINGO's hot band, the magenta caret, the quarter ticks), moved onto a
  thin plate over the console and shaped to its width (RD.ShapeTape). Barebones: no placard, no scale numbers, no
  readout box riding the fill, no chevron - the regen % small at the right end with the five second rule's dashes under
  it. Every number is still painted by the radar's own functions (RD.PaintFuel); this only moves pieces, out of a fight
  (the view switch). Back on the radar everything goes home (RD.SizeGauge). ]]
EN.GAUGE = { h = 20, pad = 6, right = 44, font = 8, mana = 30, jmp = 46 }   -- mana: the party mana block's width (EN.ManaHost); jmp: JMP's
EN.jmpW = 0                                                        -- the room JMP takes at the strip's right end now

--- How far the strip reaches over the console's top (the clamp keeps it on the screen); 0 when it is not there.
function EN.GaugeTop()
    local RD = NS.RD
    if NS.RU and NS.RU.On() then return NS.RU.Over() end
    if not (EN.rail and EN.rail:IsShown()) then return 0 end
    return EN.GAUGE.h + ((RD and RD.RAIL_GAP) or 2)
end

--[[ JMP (24 Nov 2026, Arn picked B off https://claude.ai/artifact/JF6RHHUBM5YTDrTRvWSz8o): a number box at the strip's very
  end, after the regen % - the caps word JMP, then this fight's average Chain Heal jumps (Radar.lua RD.JmpAvg), gold at
  2.5 and up, amber from 1.5, red under. A dash until the first Chain Heal of the fight. Shamans only, its own switch
  (off until switched on), and only while the strip itself is on. Word and number side by side: the strip is 20 px tall,
  too short for a word over a number. The hover tells the split. ]]
EN.JMP_GOLD, EN.JMP_AMBER = 2.5, 1.5
function EN.JmpOn()
    local RD, CU = NS.RD, NS.CU
    if not (RD and RD.Deck and RD.Deck() and RD.Sw and RD.Sw("jmp") and RD.Sw("fuel")) then return false end
    local cls = CU and CU.MyClass and CU.MyClass()
    return cls == "SHAMAN" or (CU and CU.showAll) or false
end
function EN.JmpHost(rail)
    local h = EN.jmpHost
    if not (rail and EN.JmpOn()) then
        if h then h:Hide() end
        return nil
    end
    local RD = NS.RD
    if not h then
        h = CreateFrame("Frame", nil, rail)
        h.edges = {}
        local dim = RD.DIM or { 0.22, 1.00, 0.53, 0.4 }
        for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
            local t = h:CreateTexture(nil, "BORDER")
            t:SetColorTexture(dim[1], dim[2], dim[3], dim[4] or 1)
            if side == "TOP" or side == "BOTTOM" then
                t:SetPoint(side .. "LEFT", h, side .. "LEFT") t:SetPoint(side .. "RIGHT", h, side .. "RIGHT") t:SetHeight(1)
            else
                t:SetPoint("TOP" .. side, h, "TOP" .. side) t:SetPoint("BOTTOM" .. side, h, "BOTTOM" .. side) t:SetWidth(1)
            end
            h.edges[#h.edges + 1] = t
        end
        local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        h.word = h:CreateFontString(nil, "OVERLAY")
        h.word:SetFont(font, 7, "")
        h.word:SetTextColor(0.62, 0.58, 0.72, 1)
        h.word:SetPoint("LEFT", h, "LEFT", 3, 0)
        h.word:SetText("JMP")
        h.num = h:CreateFontString(nil, "OVERLAY")
        h.num:SetFont(font, 10, "OUTLINE")
        h.num:SetPoint("RIGHT", h, "RIGHT", -3, 0)
        h:EnableMouse(true)
        h:SetScript("OnEnter", function(self) EN.JmpTip(self) end)
        h:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        EN.jmpHost = h
    end
    local E = EN.GAUGE
    h:ClearAllPoints()
    h:SetPoint("RIGHT", rail, "RIGHT", -2, 0)
    h:SetSize(E.jmp, E.h - 4)
    h:Show()
    EN.JmpPaint()
    return h
end
--- The number and its colour: called at each Chain Heal and at the pull (RD.JmpAdd / RD.JmpReset). Words only on change.
function EN.JmpPaint()
    local h = EN.jmpHost
    local RD = NS.RD
    if not (h and RD and RD.JmpAvg) then return nil end
    local avg = RD.JmpAvg()
    local text, col = "-", { 0.62, 0.58, 0.72 }
    if avg then
        text = ("%.1f"):format(avg)
        local C = RD.BOUNCE_COL or {}
        col = (avg >= EN.JMP_GOLD and C[3]) or (avg >= EN.JMP_AMBER and C[2]) or C[1] or col
    end
    if h.shown ~= text then
        h.shown = text
        h.num:SetText(text)
        h.num:SetTextColor(col[1], col[2], col[3], 1)
    end
    return text
end
function EN.JmpTip(owner)
    local RD = NS.RD
    if not (GameTooltip and RD and RD.jmp) then return end
    local j = RD.jmp
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine("Chain Heal jumps, this fight")
    if j.casts < 1 then
        GameTooltip:AddLine("No Chain Heal yet. It starts again at each pull.", 0.8, 0.8, 0.8, true)
    else
        GameTooltip:AddLine(("%d Chain Heals: %d hit 3, %d hit 2, %d hit 1. %d crits."):format(
            j.casts, j.by[3], j.by[2], j.by[1], j.crits), 1, 1, 1, true)
        GameTooltip:AddLine("Gold at 2.5 and up, amber from 1.5. Under that, one target: a Healing Wave costs less.", 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
end

--- Into the console (true) or back to the radar: the tape moves, its extras hide or come back. Out of a fight.
function EN.Gauge(con)
    local RD = NS.RD
    local g, f = RD and RD.gauge, RD and RD.frame
    if not (g and f) then return false end
    if NS.RU and NS.RU.Strip then
        if con and NS.RU.On() then
            local r = NS.RU.Strip()
            NS.RU.Notices()
            NS.RU.Handles()
            return r
        end
        NS.RU.StripOff()
    end
    local E, gap = EN.GAUGE, RD.RAIL_GAP or 2
    local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    if con and RD.Deck and RD.Deck() and RD.Sw and not RD.Sw("fuel") then   -- the fuel strip switched off
        if EN.rail then EN.rail:Hide() end
        if EN.manaHost then EN.manaHost:Hide() end
        if EN.jmpHost then EN.jmpHost:Hide() end
        EN.ManaPaint()                                       -- no block: the Mana Tide glow off too
        g:Hide()
        for _, x in ipairs({ g.regen, g.fsr, g.chev, g.hud, g.readout }) do if x then x:Hide() end end
        return false
    end
    if con then
        if not EN.rail then
            local r = CreateFrame("Frame", nil, f)
            r:SetFrameLevel(math.max(0, f:GetFrameLevel()))
            r.bg = r:CreateTexture(nil, "BACKGROUND")
            r.bg:SetAllPoints(r)
            local P = RD.PLATE or { 0.05, 0.04, 0.09 }
            r.bg:SetColorTexture(P[1], P[2], P[3], 1)
            EN.rail = r
        end
        local r = EN.rail
        r:ClearAllPoints()
        r:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, gap)
        r:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, gap)
        r:SetHeight(E.h)
        r:Show()
        local fw = f:GetWidth()
        EN.jmpW = EN.JmpHost(r) and (E.jmp + 4) or 0                -- JMP at the very end, after the regen readout
        local manaW = EN.ManaHost(r) and (E.mana + 4) or 0          -- party mana's block before the regen readout
        local w = (type(fw) == "number" and fw or 200) - E.pad - E.right - manaW - EN.jmpW
        g:ClearAllPoints()
        g:SetPoint("LEFT", r, "LEFT", E.pad, 0)
        RD.ShapeTape(w)
        g:Show()
        EN.ManaLayout()
        if g.hud then g.hud:Hide() end
        if g.readout then g.readout:Hide() end
        if g.chev then g.chev:Hide() end
        if g.regen then
            if g.regen.SetFont then g.regen:SetFont(font, E.font, "") end
            g.regen:ClearAllPoints()
            g.regen:SetPoint("CENTER", r, "RIGHT", -E.right / 2 - EN.jmpW, 3)
            g.regen:Show()
        end
        if g.fsr then g.fsr:Show() end                       -- it hangs under the regen %, wherever that goes
    else
        -- only when coming back from the console: the radar's own sizing is left alone otherwise
        if not (EN.rail and EN.rail:IsShown()) then return false end
        EN.rail:Hide()
        if g.hud then g.hud:Show() end
        if g.readout then g.readout:Show() end
        if g.regen then
            if g.regen.SetFont then g.regen:SetFont(font, 10, "") end
            g.regen:ClearAllPoints()
            g.regen:SetPoint("CENTER", RD.gaugeRail or f, "RIGHT", -math.floor(RD.GAUGE.right / 2) - 4, 4)
        end
        -- the tape home, on the radar's rail, as wide as the radar is now (a raid's square is bigger)
        if RD.FitWide then RD.FitWide() elseif RD.SizeGauge then RD.SizeGauge(RD.SIZE) end
    end
    return true
end

-- the radar's own functions, wrapped (they are called through RD, so the wrap is what runs)
local function wrap()
    local RD = NS.RD
    if not RD or RD.__enWrapped then return end
    RD.__enWrapped = true
    local paint, conLayout, radarLayout, look = RD.PaintHeal, RD.ConsoleLayout, RD.RadarLayout, RD.Look
    if paint then RD.PaintHeal = function(sp, ...) local r = paint(sp, ...) EN.Paint(sp) return r end end
    if conLayout then
        RD.ConsoleLayout = function(...)
            local r = conLayout(...)
            if r then EN.Layout(true) end
            return r
        end
    end
    if radarLayout then
        RD.RadarLayout = function(...)
            local r = radarLayout(...)
            if r then EN.Layout(false) end
            return r
        end
    end
    if look then RD.Look = function(...) local r = look(...) EN.Range() EN.ManaTick() return r end end
    -- a new ship (the group grew or shrank): the radar's alert boxes take its colours
    local ship = RD.ApplyShip
    if ship then RD.ApplyShip = function(...) local r = ship(...) EN.TintRadarHeads() return r end end
    -- the view switch: after it has hidden or shown the radar's pieces, the fuel strip moves (and the clamp follows)
    local apply = RD.ApplyView
    if apply then
        RD.ApplyView = function(...)
            local r = apply(...)
            local con = console()
            EN.Gauge(con)
            if con and RD.ClampRails then RD.ClampRails() end
            return r
        end
    end
end
wrap()

local ev = CreateFrame("Frame")
EN.events = ev
pcall(ev.RegisterEvent, ev, "UNIT_IN_RANGE_UPDATE")
pcall(ev.RegisterEvent, ev, "LOSS_OF_CONTROL_ADDED")      -- yours: the loss of control box (EN.LossPaint)
pcall(ev.RegisterEvent, ev, "LOSS_OF_CONTROL_UPDATE")
pcall(ev.RegisterEvent, ev, "UNIT_CONNECTION")            -- logged out / back: OFFLINE across their bar (EN.PaintStatus)
pcall(ev.RegisterEvent, ev, "PLAYER_FLAGS_CHANGED")       -- AFK on / off
ev:SetScript("OnEvent", function(_, event, unit, ptype)
    if event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then  -- the header's fill
        if secret(unit) or secret(ptype) then return end
        if ptype ~= nil and not EN.HPOWER_NUM[ptype] then return end      -- a power no header fills with
        local list = EN.hmBy and EN.hmBy[unit]
        if list then
            for _, sp in ipairs(list) do                  -- a shapeshift repaints; a power change only the box's own power
                if event == "UNIT_DISPLAYPOWER" or ptype == nil then EN.HeadMana(sp)
                elseif ptype == sp.hmPower then
                    if EN.HasFoot(sp) and sp.foot.ptype then EN.FootFill(sp) else EN.HeadMana(sp) end
                end
            end
        end
        return
    end
    if event == "LOSS_OF_CONTROL_ADDED" or event == "LOSS_OF_CONTROL_UPDATE" then
        if event == "LOSS_OF_CONTROL_ADDED" then EN.LossAdded() end   -- a new one: may be said once
        EN.ArmLossSay()
        if console() then EN.LossPaint() end
        return
    end
    if event == "UI_ERROR_MESSAGE" then EN.LossSay("cast", ptype) return end   -- a press while held (EN.ArmLossSay); the 2nd arg = its words
    if event == "UNIT_SPELLCAST_INTERRUPTED" then EN.Kicked() return end      -- yours (a school lockout comes with one)
    if event == "ADDON_ACTION_BLOCKED" then EN.Blocked(unit) return end      -- 1st arg = the addon's name
    if event == "UNIT_CONNECTION" or event == "PLAYER_FLAGS_CHANGED" then
        if console() then EN.PaintStatusAll() end
        if NS.RD and NS.RD.RipMarks then NS.RD.RipMarks() end   -- (offline: no heal cue on them)
        return
    end
    if not console() or secret(unit) then return end
    if event == "UNIT_HEAL_PREDICTION" then
        for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
            if sp.unit == unit and sp.en and sp.en.box:IsShown() then EN.Incoming(sp) end
        end
        return
    end
    if event == "UNIT_ABSORB_AMOUNT_CHANGED" or event == "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" then
        for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
            if sp.unit == unit and sp.en and sp.en.box:IsShown() then EN.Shield(sp) end
        end
        return
    end
    if event ~= "UNIT_IN_RANGE_UPDATE" then return end
    local FG = NS.FG
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        if sp.unit == unit and sp.en and FG and FG.PaintRange then EN.PaintRange(sp, unit) end
    end
end)
