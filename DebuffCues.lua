--[[
  BiSHealing / Forever :: DebuffCues.lua - WHAT TO DO ABOUT A DEBUFF, ON THE DECK BOX (24 Nov 2026).

  Arn, 24 Nov: "our cues are gonna tell you heal past this, don't heal this target right now, dispel this poison, do not
  dispel this poison". Placement (his pick of three, https://claude.ai/artifact/VokdMsi1w5ohZ3ooB8PFAE): "C across the
  bar, but put the icons next to the name ... I see the tanks name and I can see the armor buff icon and if they have
  mortal strike" - and the bar never says two words: "will it say [Chain Heal] and [Cure]" - no, ONE, the most urgent.

  27 Dec 2026, his pick "picture first": the debuffs themselves are ONE BIG PICTURE on the health's left with its word
  beside it, in Signs.lua (NS.SG). Here stay: which ids belong to which kind (DC.Ids), how a slot is made (DC.MakeSlot),
  and the small BUFF icons after the name.

  THE ICON ROW, right after the name (DC.PlaceRow: the name's width measured out of a fight, on the box's own frame - never
  anchored to the name, which made the row secret), drawn by the client only while the aura is on them. The flow row
  (AddAuraGroup with `layout`) is gone (24 Nov): on Forever it answered nil yet was made, and a second slot went on top.

  WHO SEES WHAT (Arn: "all stuff that our class can do"): CURE and NO CURE only for debuffs of a type YOUR cures remove
  (FA.Cures); the rest for every healer. TANK ARMOR (Ancestral Fortitude / Inspiration from anyone, Arn: "big in raid to
  track that the tanks have that buff even if it's not ours") on EVERY box ("we can display those buffs on everyone i just
  said tanks because that's who i really care about").

  Every kind is its own BiS Cues row (all on to start since 27 Dec). The data: Debuffs.lua (known) + DebuffBook.lua (learned lines).
  UNVERIFIED LIVE: the spell-id filter on a FRIENDLY debuff in a fight (only NeverSecret ids, solved.md 15 Oct); the flow
  row.
]]
local ADDON, NS = ...
NS = NS or {}

local DC = {}
NS.DC = DC

-- the icons after the name: buffs only (the debuffs are the big picture on the health: Signs.lua)
DC.ROW = { "armor" }
DC.FONT, DC.SIZE = "Fonts\\ARIALN.TTF", 11
DC.GAP = 2

local function secret(v) return NS.Secret and NS.Secret(v) end
local function on(key) local CU = NS.CU return CU and CU.On and CU.On(key) or false end

--- The types this character's cures remove: { Poison = true, ... }.
function DC.MyTypes()
    local out = {}
    local FA = NS.FA
    for _, c in ipairs((FA and FA.Cures and FA.Cures()) or {}) do
        for t in pairs(c.types or {}) do out[t] = true end
    end
    return out
end

--- May a box pick this debuff by its spell on a friend? Blizzard says no for all but a few "never secret" ones (386 debuffs
--- met by 27 Dec 2026: not one open), so a locked id is not even asked for. nil from the client = ask for it, as before.
DC.open = {}
function DC.Open(id)
    local v = DC.open[id]
    if v == nil and NS.DK and NS.DK.Shown then v = NS.DK.Shown(id) DC.open[id] = v end
    return v ~= false
end
--- This cue can never show here: it goes by spells, and the game locks every one of them (BossTimes.lua says it in words).
function DC.Shut(key)
    if not (key == "nocure" or key == "reduce" or key == "noheal" or key == "past") then return false end
    local any = false
    for id in pairs(DC.Ids(key, nil, true)) do
        if DC.Open(id) then return false end
        any = true
    end
    return any
end

--- The spell ids for one kind: { [id] = true } (empty = nothing to watch). `cut` picks one reduce group; `all` = the locked too.
function DC.Ids(kind, cut, all)
    local out, DD = {}, NS.DD
    local list = DD and DD.LIST or {}
    if kind == "armor" then
        for id in pairs((DD and DD.TANK_BUFFS) or {}) do out[id] = true end
    elseif kind == "past" then
        for id in pairs((NS.HP and NS.HP.All and NS.HP.All(all)) or {}) do out[id] = true end
    elseif kind == "cure" or kind == "nocure" then
        local mine = DC.MyTypes()
        for id, r in pairs(list) do
            local want
            if kind == "nocure" then want = r.act == "nodispel" else want = r.act ~= "nodispel" end
            if want and r.dtype and mine[r.dtype] then out[id] = true end
        end
    elseif kind == "reduce" then
        for id, r in pairs(list) do if r.act == "reduce" and (cut == nil or r.cut == cut) then out[id] = true end end
    elseif kind == "noheal" then
        for id, r in pairs(list) do if r.act == "noheal" then out[id] = true end end
    end
    if kind ~= "armor" and not all then for id in pairs(out) do if not DC.Open(id) then out[id] = nil end end end
    return out
end

--- The reduce groups, biggest cut first: { 0.75, 0.5, ... }.
function DC.Cuts()
    local seen, out = {}, {}
    for _, r in pairs((NS.DD and NS.DD.LIST) or {}) do
        if r.act == "reduce" and r.cut and not seen[r.cut] then seen[r.cut] = true out[#out + 1] = r.cut end
    end
    table.sort(out, function(a, b) return a > b end)
    return out
end

--- The kinds switched on (the same on every box - tank armor too, Arn 24 Nov: "we can display those buffs on everyone").
function DC.Kinds()
    local k = {}
    for _, key in ipairs(DC.ROW) do
        if on(key) and next(DC.Ids(key)) then k[#k + 1] = key end
    end
    return k
end

-- ----------------------------------------------------------------- the name's end (anchor for the row)

--- An invisible copy of the name with no width: its right edge is where the name ends (a secret name too).
function DC.Ghost(sp)
    local t = sp.deckTag
    if not (t and t.text) then return nil end
    local g = t.dcGhost
    if not g then
        g = t:CreateFontString(nil, "OVERLAY")
        local okF, font, size, flags = pcall(t.text.GetFont, t.text)
        g:SetFont(okF and font or DC.FONT, okF and size or 10, okF and flags or "OUTLINE")
        local okP, p, rel, rp, x, y = pcall(t.text.GetPoint, t.text, 1)
        -- a name the game hides (made in a fight) hides its own place too, and a hidden place cannot be set again (28 Dec, a
        -- raid: six errors at 17:23, no picture on that box): then it hangs on the name itself
        local hid = NS.Secret and (NS.Secret(p) or NS.Secret(rp) or NS.Secret(x) or NS.Secret(y))
        if okP and hid then g:SetPoint("LEFT", t.text, "LEFT", 0, 0)
        elseif okP and p then g:SetPoint(p, rel, rp, x, y)
        else g:SetPoint("TOPLEFT", t, "TOPLEFT", 4, -3) end
        g:SetAlpha(0)
        t.dcGhost = g
    end
    local RD = NS.RD
    g:SetText((RD and RD.DeckName and RD.DeckName(sp)) or "")
    return g
end

--- Does this box keep a place for a buff's picture? Never the box of a tank's target: that is an enemy, its name keeps the room.
function DC.Keeps(sp)
    local unit = tostring(sp.unit)
    return #DC.Kinds() > 0 and (not unit:find("target$") or unit == "target" or unit:find("targettarget$") ~= nil)
end

--- WHERE THE ICON ROW SITS, by numbers we may read (Arn, 24 Nov, `/bish dc`: the row anchored to the name's invisible copy
--- had a SECRET width - a name is secret, so everything hung off it is too - and the client handed it 55 buttons and drew
--- none). Now never anchored to the name: the name's width MEASURED (out of a fight it is plain) and the row put that far
--- along the box's own frame, just after the name; a name we may not measure = the line under it, at the left (never the
--- right end: the missing health shows there). Returns "name" / "corner".
function DC.PlaceRow(sp, row)
    if not (row and row.ClearAllPoints) then return nil end
    row:ClearAllPoints()
    local RD, t = NS.RD, sp.deckTag
    if sp.ru and t and t.hold then                       -- the ruler's: right after the name's tag, never past the clear part
        local M = NS.RU.sizes
        local wide = 0
        if t.text:IsShown() then
            local okS, sw = pcall(t.text.GetStringWidth, t.text)
            wide = math.min(okS and type(sw) == "number" and not secret(sw) and sw or t.ru.room, t.ru.room) + 4 * M.u       -- (a hidden name: as long as it may be)
        end
        -- (the missing health's number stands there first: 29 Dec, a raid picture, "1.4K" under the picture)
        if t.numOn and NS.YO then wide = wide + NS.YO.Room(M) * M.u end
        local most = math.floor(sp.ru.w * NS.RU.CLEAR) * M.u - (M.tag - 2) * M.u
        -- a long name keeps its letters (28 Dec, a raid: "Longna(icon)me"): the picture stands on the group's number then, for as
        -- long as the buff lasts; no number there = the place kept for it at the tag's end (RU.Tag). A target's and a pet's box
        -- always there: who it is changes in a fight, and its name with it
        local x, y = (t.nameX or 0) + wide + 2 * M.u, -M.u
        if t.ru.pic and (x > most or tostring(sp.unit):find("target$") or tostring(sp.unit):find("pet")) then x = t.ru.pic * M.u
        elseif x > most then x = M.u end
        row:SetPoint("TOPLEFT", sp.en and sp.en.bar or sp.heal, "TOPLEFT", x, y)
        return "name"
    end
    local tag = (RD and RD.DECK_TAG) or { x = 4, y = -3 }
    if t and t.text and (not t.text.IsShown or t.text:IsShown()) then
        local okS, sw = pcall(t.text.GetStringWidth, t.text)
        local okB, bw = pcall(t.text.GetWidth, t.text)
        if okS and type(sw) == "number" and not secret(sw) then
            if okB and type(bw) == "number" and not secret(bw) and bw > 0 then sw = math.min(sw, bw) end
            local y = (sp.dc and sp.dc.inHead) and -2 or ((tag.y or -3) + 1)
            row:SetPoint("TOPLEFT", t, "TOPLEFT", (t.nameX or tag.x or 4) + sw + 3, y)
            return "name"
        end
    end
    row:SetPoint("TOPLEFT", sp.heal, "TOPLEFT", tag.x or 4, (tag.y or -3) - (tag.size or 9) - 3)
    return "under"
end

-- ----------------------------------------------------------------- building

local function quiet(button)
    if button.SetMouseClickEnabled then pcall(button.SetMouseClickEnabled, button, false) end
    if button.SetMouseMotionEnabled then pcall(button.SetMouseMotionEnabled, button, false) end
    if button.EnableMouse then pcall(button.EnableMouse, button, false) end
end

--- THE AURA'S OWN ICON (24 Nov 2026, Arn's shot: one slot per kind, a button handed over each, and nothing on the box - not
--- even the probe's any-buff slot). The client's button comes BARE: it draws the aura's art only into a texture the addon
--- made and registered with button:SetIcon inside initializeFrame (EllesmereUI's AuraKit notes, learn only: "the engine
--- only ever sets its texture"). So each icon slot gets a dark edge and a texture handed to SetIcon; after the creation
--- window the button is the client's again. Returns true when the client took the texture.
function DC.Dress(button)
    quiet(button)
    local ok = pcall(function()
        local edge = button:CreateTexture(nil, "BACKGROUND")
        edge:SetAllPoints(button)
        edge:SetColorTexture(0, 0, 0, 0.85)
        local tex = button:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button:SetIcon(tex)
        button.dcIcon = tex
    end)
    if not ok then DC.iconRefused = true end
    return ok
end

--- One box's containers, for its unit and the kinds on now (made again when the kinds change, out of a fight).
--- One aura slot, made once (Reveal.lua's road, 22 Nov 2026): a FRESH key every time (a key the client already knows may be
--- the refusal), AddAuraSlot first; no answer but a button handed over = made; only a slot that handed nothing over tries
--- AddAuraGroup. Never a second slot on top of one the client took. Counts the buttons per kind in `d.handedBy`.
--- Returns the slot (or true) and the road taken: "slot" / "slot, no answer" / "group" / "refused: ...".
function DC.MakeSlot(c, key, filter, opts, d, kind)
    DC.made = (DC.made or 0) + 1
    local count, init = 0, opts.initializeFrame
    opts.initializeFrame = function(b, ...)
        count = count + 1
        if d then
            d.handed = (d.handed or 0) + 1
            d.handedBy = d.handedBy or {}
            d.handedBy[kind or key] = (d.handedBy[kind or key] or 0) + 1
        end
        if init then return init(b, ...) end
    end
    if c.AddAuraSlot then
        local fine, got = pcall(c.AddAuraSlot, c, key .. DC.made, filter, opts)
        if fine and got then return got, "slot" end
        if fine and count > 0 then return true, "slot, no answer" end
        if count > 0 then return nil, "refused: " .. tostring(got) end      -- it handed buttons over and then said no
    end
    if c.AddAuraGroup then
        opts.maxFrameCount = opts.maxFrameCount or 1
        local fine, got = pcall(c.AddAuraGroup, c, key .. "G" .. DC.made, filter, opts)
        if fine and (got or count > 0) then return got or true, "group" end
        return nil, "refused: " .. tostring(got)
    end
    return nil, "no method"
end

--- THE ICONS' SIZE: in the name header (Arn's pick, 24 Nov - sketch A) they fit the strip; without it the deck's own size.
function DC.Px(sp)
    if sp.ru then return (NS.RU.sizes.tag - 2) * NS.RU.sizes.u, false end
    local EN = NS.EN
    if EN and EN.HeadOn and EN.HeadOn(sp) then return (EN.HeadH and EN.HeadH() or EN.HEAD_H) - 2, true end
    local px, RD = 14, NS.RD
    if RD and RD.IconPx then
        local okP, v = pcall(RD.IconPx, sp.heal.GetWidth and sp.heal:GetWidth() or 60)
        if okP and type(v) == "number" then px = math.max(10, math.min(18, v - 4)) end
    end
    return px, false
end

--- PACKED, NOT SPACED (24 Nov 2026): the client's flow row puts only the icons that are up side by side from the left
--- (EllesmereUI's road: one AddAuraGroup per kind, `layout.layoutIndex` = its order; AddAuraGroup answers nothing). The
--- buttons come bare, so DC.Dress hands each its texture. `/bish dc fixed` goes back to one fixed spot per kind.
DC.FLOW = true
function DC.Flow() return DC.FLOW and not (NS.DB and NS.DB().dcFixed) end

function DC.Arm(sp)
    local FA = NS.FA
    if not (FA and FA.Available and FA.Available() and FA.AddSlot and sp.heal and sp.unit) then return false end
    local d = sp.dc
    -- LEAN: nothing switched on = nothing asked (every box repaint passes here)
    local any = false
    for _, key in ipairs(DC.ROW) do if on(key) then any = true break end end
    if not any then
        if d and d.sig ~= "" then
            for _, c in ipairs({ d.row }) do if c and c.SetEnabled then pcall(c.SetEnabled, c, false) end end
            d.sig = "off"
        end
        return false
    end
    local inFight = InCombatLockdown and InCombatLockdown()
    local kinds = DC.Kinds()
    local px, inHead = DC.Px(sp)
    local sig = table.concat(kinds, ",") .. "|" .. px .. (DC.Flow() and "f" or "x")
    if d and d.sig == sig then
        if d.unit ~= sp.unit then
            for _, c in ipairs({ d.row }) do if c then pcall(c.SetUnit, c, sp.unit) end end
            d.unit = sp.unit
            d.ru = nil
        end
        local cut = sp.ru and sp.deckTag and sp.deckTag.ru or false          -- (new at every layout: another width, another place)
        if d.row and d.ru ~= cut and not inFight then d.ru, d.where = cut, DC.PlaceRow(sp, d.row) end
        for _, c in ipairs({ d.row }) do if c and c.SetEnabled then pcall(c.SetEnabled, c, true) end end
        return true
    end
    if inFight and d then return true end                -- a fight keeps what it has
    if d then for _, c in ipairs({ d.row }) do if c and c.SetEnabled then pcall(c.SetEnabled, c, false) end end end
    d = { sig = sig, unit = sp.unit, kinds = kinds }
    sp.dc = d
    if #kinds == 0 then return true end
    local ghost = DC.Ghost(sp)
    local RD = NS.RD
    d.px, d.inHead = px, inHead
    -- a row longer than the box is cut at the box's edge, never drawn over the next box
    if sp.deckTag and sp.deckTag.SetClipsChildren then pcall(sp.deckTag.SetClipsChildren, sp.deckTag, true) end
    -- THE ICON ROW
    local okR, row = pcall(CreateFrame, "AuraContainer", nil, sp.deckTag or sp.heal, "CustomAuraContainerTemplate")
    if okR and row then
        -- A ROW WIDE ENOUGH TO HOLD ITS ICONS (Arn, 24 Nov: Ancestral Fortitude up on him, no icon after his name): it was
        -- 1 x 1, and the client lays a flow row out INSIDE the container - an icon wider than the row may get no place at
        -- all. Now as wide as every icon it can hold, an icon tall, and over the box's own layers (Burn.lua's proven road).
        row:SetSize(#kinds * (px + DC.GAP), px)
        local lvl = (sp.deckTag or sp.heal).GetFrameLevel and (sp.deckTag or sp.heal):GetFrameLevel()
        if type(lvl) == "number" and row.SetFrameLevel then row:SetFrameLevel(lvl + 5) end
        d.row = row
        d.where = DC.PlaceRow(sp, row)
        row:SetUnit(sp.unit)
        -- PACKED BY THE CLIENT'S FLOW since 24 Nov evening (DC.Flow - its first try failed only because the buttons were
        -- bare); the fixed road below stays as `/bish dc fixed` and as the fallback for a kind the flow refused.
        -- ONE SLOT PER KIND, NEVER TWO ON TOP (24 Nov 2026, Arn's /bish dc after a cast: "flow refused: nil ... buttons handed
        -- 55" and still no Ancestral Fortitude): the flow group answered nothing but WAS made (it handed its buttons over), and
        -- a fixed slot went on top of it under the same key - Revelation's lesson of 22 Nov (Reveal.lua). Now the fixed road
        -- only (DC.MakeSlot: a fresh key, a slot that handed a button over counts as made, no second one on top).
        d.rowSlots, d.roads = {}, {}
        local flow = DC.Flow() and row.AddAuraGroup and row.SetFlowLayoutAxis and AnchorUtil and AnchorUtil.FlowLayoutAxis
        if flow then
            pcall(row.SetFlowLayoutAxis, row, AnchorUtil.FlowLayoutAxis.Horizontal)
            if row.SetFlowLayoutAnchorPoint then pcall(row.SetFlowLayoutAnchorPoint, row, "TOPLEFT") end
            if row.SetFlowLayoutGrowthDirection and AnchorUtil.FlowDirection then
                pcall(row.SetFlowLayoutGrowthDirection, row, AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
            end
        end
        for i, key in ipairs(kinds) do
            local filter = (key == "armor") and "HELPFUL" or "HARMFUL"
            local slot, road
            if flow then
                DC.made = (DC.made or 0) + 1
                local k = key
                local okG, err = pcall(row.AddAuraGroup, row, "BiSDCf" .. key .. DC.made, filter, {
                    maxFrameCount = 2, candidateFilters = { includeSpellIDs = DC.Ids(key) },
                    layout = { elementWidth = px, elementHeight = px, elementSpacing = DC.GAP, lineSpacing = DC.GAP, layoutIndex = i },
                    initializeFrame = function(b)
                        d.handed = (d.handed or 0) + 1
                        d.handedBy = d.handedBy or {}
                        d.handedBy[k] = (d.handedBy[k] or 0) + 1
                        pcall(b.SetSize, b, px, px)
                        DC.Dress(b)
                    end,
                })
                if okG then slot, road = true, "flow" else road = "flow refused: " .. tostring(err) end
            end
            if not slot then slot, road = DC.MakeSlot(row, "BiSDC" .. key, filter, {
                candidateFilters = { includeSpellIDs = DC.Ids(key) },
                initializeFrame = FA.Placed(DC.Dress, px, "TOPLEFT", row, (i - 1) * (px + DC.GAP), 0),      -- (the corner PlaceRow stands it on)
            }, d, key) end
            d.roads[#d.roads + 1] = key .. " " .. tostring(road)
            d.rowSlots[key] = slot
            if not slot then DC.refused = true end
        end
        d.how = flow and "flow" or "fixed"
        if row.SetEnabled then pcall(row.SetEnabled, row, true) end
        if row.UpdateAllAuras then pcall(row.UpdateAllAuras, row) end
        d.row = row
    end
    return true
end

--- `/bish dc`: what each box built for the cues - for a screenshot when an icon does not show.
function DC.Status()
    local lines = { ("debuff cues: on = %s; refused = %s; icon %s"):format(table.concat(DC.Kinds(), ","), tostring(DC.refused or false),
        DC.iconRefused and "REFUSED" or "taken") }
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        local d = sp.dc
        if sp.unit and d then
            local r = d.row
            local okS, shown = pcall(function() return r and r:IsShown() end)
            local okV, vis = pcall(function() return r and r:IsVisible() end)
            local okW, w = pcall(function() return r and r:GetWidth() end)
            if okW and secret(w) then w = "secret" end
            local okL, lv = pcall(function() return r and r:GetFrameLevel() end)
            local n = 0
            for _ in pairs(d.rowSlots or {}) do n = n + 1 end
            local by = {}
            for _, k in ipairs(d.kinds or {}) do by[#by + 1] = k .. " " .. ((d.handedBy or {})[k] or 0) end
            lines[#lines + 1] = ("  %s: %d slot(s) (%s), row shown %s seen %s w %s lvl %s, handed %s, at %s"):format(
                tostring(sp.unit), n, table.concat(d.roads or {}, "; "), tostring(okS and shown), tostring(okV and vis),
                tostring(okW and (type(w) == "number" and math.floor(w) or w)), tostring(okL and lv), table.concat(by, " "),
                tostring(d.where))
        end
    end
    for i, l in ipairs((NS.SG and NS.SG.Status()) or {}) do table.insert(lines, 1 + i, l) end
    if #lines == 1 then lines[2] = "  no box has built any yet (tick a cue, then let the deck repaint)" end
    return lines
end

--- `/bish dc any`: THE PROBE (24 Nov 2026) - on your own box, two big buttons the client draws: LEFT = any buff on you (no
--- filter at all), RIGHT = Ancestral Fortitude by its id. Left shows, right does not = the id filter is the trouble; neither
--- shows = a container on the box does not draw. Again = off. Out of a fight only.
function DC.AnyProbe()
    local FA = NS.FA
    if InCombatLockdown and InCombatLockdown() then return { "dc probe: out of a fight only" } end
    if DC.probe then
        if DC.probe.SetEnabled then pcall(DC.probe.SetEnabled, DC.probe, false) end
        pcall(DC.probe.Hide, DC.probe)
        DC.probe = nil
        return { "dc probe: off" }
    end
    local sp
    for _, s in ipairs((NS.RD and NS.RD.spokes) or {}) do if s.unit == "player" and s.heal then sp = s break end end
    if not sp then return { "dc probe: your own box is not on the deck" } end
    if not (FA and FA.Available and FA.Available()) then return { "dc probe: no aura containers on this client" } end
    local okC, c = pcall(CreateFrame, "AuraContainer", nil, sp.deckTag or sp.heal, "CustomAuraContainerTemplate")
    if not (okC and c) then return { "dc probe: container refused: " .. tostring(c) } end
    c:SetSize(52, 24)
    c:SetPoint("LEFT", sp.heal, "LEFT", 2, 0)
    local lvl = (sp.deckTag or sp.heal):GetFrameLevel()
    if type(lvl) == "number" and c.SetFrameLevel then c:SetFrameLevel(lvl + 8) end
    c:SetUnit("player")
    local d = {}
    local _, any = DC.MakeSlot(c, "BiSDCprobeAny", "HELPFUL", {
        initializeFrame = FA.Placed(DC.Dress, 24, "LEFT", c, 0, 0) }, d, "any buff")
    local _, af = DC.MakeSlot(c, "BiSDCprobeAF", "HELPFUL", {
        candidateFilters = { includeSpellIDs = { [16177] = true } },
        initializeFrame = FA.Placed(DC.Dress, 24, "LEFT", c, 28, 0) }, d, "fortitude")
    if c.SetEnabled then pcall(c.SetEnabled, c, true) end
    if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
    DC.probe = c
    local h = d.handedBy or {}
    return { ("dc probe: on your box's left - left = any buff (%s, %d handed), right = Fortitude by id (%s, %d handed)")
        :format(tostring(any), h["any buff"] or 0, tostring(af), h["fortitude"] or 0) }
end

--- With every repaint of a deck box.
function DC.Paint(sp, shown)
    if not sp then return end
    if not (shown and sp.unit) then
        local d = sp.dc
        if d then for _, c in ipairs({ d.row }) do if c and c.SetEnabled then pcall(c.SetEnabled, c, false) end end end
        return
    end
    DC.Arm(sp)
end

--- The boxes build again at their next repaint (a cue switched, a line learned) - out of a fight.
function DC.Reset()
    if InCombatLockdown and InCombatLockdown() then return false end
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        local d = sp.dc
        if d then
            for _, c in ipairs({ d.row }) do if c and c.SetEnabled then pcall(c.SetEnabled, c, false) end end
            sp.dc = nil
        end
    end
    if NS.SG then NS.SG.Reset() end
    return true
end

-- ride on the deck's repaints, and keep the name's copy in step with the name
do
    local EN = NS.EN
    if EN and not EN.__dcWrapped then
        EN.__dcWrapped = true
        local paint = EN.Paint
        if paint then EN.Paint = function(sp, ...) local r = paint(sp, ...) DC.Paint(sp, r) return r end end
    end
    local RD = NS.RD
    if RD and RD.DeckTag and not RD.__dcTag then
        RD.__dcTag = true
        local tag = RD.DeckTag
        RD.DeckTag = function(sp, ...)
            local t = tag(sp, ...)
            if sp and sp.deckTag and sp.deckTag.dcGhost then DC.Ghost(sp) end
            if sp and sp.dc and sp.dc.row then sp.dc.where = DC.PlaceRow(sp, sp.dc.row) end   -- the name changed: re-measure
            return t
        end
    end
end
