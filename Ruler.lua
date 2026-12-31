--[[
  BiSHealing / Forever :: Ruler.lua - ONE RULER FOR THE DECK (27 Dec 2026).

  Arn, 27 Dec: "i want you to rebuild everything so there are no little things like that" - a mana bar a pixel longer than
  the health over it, a picture taller than its row, smudged letters - "you can lose the black background and start fresh".
  Their pick of three sketches: B, "Name on the health".

  A BOX, top to bottom, every part from the same left edge to the same right edge:
      the health       the whole of it heals; its right third stays empty (that is where the missing health shows)
        the name       on a dark tag in its top left corner, the raid group's number before it
        under it       the heal cue, DEAD, or your heals over time - each on its own solid dark ground
      the gap          their time line runs in it (dark only while one does); a click there still heals
      the bar          their mana, rage or energy; it says the news, takes the kick and the cures
  No window behind it, no frame round anything: an edge means "look here" and stands OUTSIDE the box.

  THE RULE: this file works in whole SCREEN PIXELS and hands every part numbers from the same list, so two parts that
  should line up have the same number, at every size. Letters are never under RU.LEAST screen pixels; what does not fit is
  left out, never drawn over something else. The old ways (the engineer's view, the radar) do not come through here.
]]
local ADDON, NS = ...
NS = NS or {}

local RU = {}
NS.RU = RU

RU.GROUND = { 0.071, 0.094, 0.106 }                -- art (the dark under every word)
RU.LOST = { 0.165, 0.082, 0.090 }                  -- art (health that is gone)
RU.DEAD = { 0.137, 0.157, 0.169 }                  -- art
RU.FOOT = { 0.086, 0.106, 0.169 }                  -- art (the bar where the power is gone)
RU.POWER = { [0] = { 0.200, 0.271, 0.604 }, [1] = { 0.490, 0.133, 0.133 }, [3] = { 0.478, 0.416, 0.110 } }   -- art (mana, rage, energy at rest)
RU.TIDE = { 0.055, 0.365, 0.420 }                                                                                  -- art (Mana Tide's row)
RU.INK, RU.SOFT, RU.GONE = { 1, 1, 1 }, { 0.66, 0.71, 0.73 }, { 0.84, 0.87, 0.88 }    -- art
RU.FONT = "Fonts\\ARIALN.TTF"
RU.LEAST = 11                                      -- screen pixels: letters under this cannot be read
RU.PAD = 8                                         -- the window's margin round the boxes (RD.CON.pad): takes no click
RU.TOP = 6                                         -- between your own strip and the boxes
RU.UNDER = 8                                       -- between the boxes and the buttons
RU.NAME_SHARE = 0.86                               -- a name's tag, at most this much of the box
RU.CLEAR = 0.70                                    -- words and pictures stay left of this
--- A box at 100%, for people up to 5 and for a raid: `w` the narrowest, `dw` the whole deck's width when nobody dragged it.
RU.NOM = {
    party = { w = 100, dw = 418, h = 62, tank = 70, row = 16, name = 13 },
    raid = { w = 72, dw = 440, h = 47, tank = 56, row = 13, name = 11 },
}
RU.GAP, RU.BREAK, RU.EDGE = 5, 4, 2                -- between boxes / between a health and its bar / an edge's thickness

local function plain(v) if v == nil or (NS.Secret and NS.Secret(v)) then return nil end return v end
local function num(v) v = plain(v) return type(v) == "number" and v or nil end

--- The switches whose words told of the old box: the same switches, the new box's words.
function RU.Rename()
    for _, s in ipairs(NS.RD and NS.RD.SW or {}) do
        if s.key == "headmana" then
            s.name, s.tip = "Mana %", "That person's mana in numbers, at the left of their resource bar. Boxes too narrow for it show the bar alone."
        elseif s.key == "smartlit" then
            s.name, s.tip = "Dark until useful", "A button stays dark while a press would do nothing: a potion at full mana, a shield that is still on you, a totem that still stands. Off: always bright. The red edge still says press now."
        end
    end
end

--- Does this ruler lay the deck? (The engineer's short boxes and the old radar keep their own ways.)
--- `/bish deck old` = the deck as it was before 27 Dec 2026, until the new one has been through raids (RU.old; saved).
function RU.On()
    local RD = NS.RD
    if RU.old == nil and NS.DB then
        local d = NS.DB()
        RU.old = type(d) == "table" and type(d.radar) == "table" and d.radar.oldDeck == true
        if not RU.old then RU.Rename() end
    end
    if RU.old then return false end
    return RD and RD.Deck and RD.Deck() and not RD.Compact() or false
end

--- How many screen pixels one of the window's units is.
function RU.Per()
    local f = NS.RD and NS.RD.frame
    local k = f and f.GetEffectiveScale and num(f:GetEffectiveScale()) or 1
    local tall
    if GetPhysicalScreenSize then
        local ok, _, h = pcall(GetPhysicalScreenSize)
        tall = ok and num(h)
    end
    return math.max(0.05, k * ((tall and tall > 0) and tall or 768) / 768)
end

--- The sizes now, in screen pixels: the same table until the window's size, the group or a switch changes.
function RU.Sizes(raid)
    local RD, k = NS.RD, RU.Per()
    local row, tall = RD.SwIcons(), RD.BoxHeight()
    local words = NS.YO and NS.YO.Letters() or 100                       -- (your letters, Yours.lua)
    local lanes = NS.DH and NS.DH.Lanes and NS.DH.Lanes() or 1                -- (a line for each of your spells: a higher gap)
    local key = ("%s %.4f %s %d %d %d"):format(raid and "raid" or "party", k, row and "row" or "bare", tall, words, lanes)
    if RU.key == key then return RU.sizes end
    if NS.YO then NS.YO.Dye() end
    local N = raid and RU.NOM.raid or RU.NOM.party
    local function px(v, least) return math.max(least or 1, math.floor(v * k + 0.5)) end
    local M = { k = k, u = 1 / k, raid = raid and true or false, cell = px(N.w), dw = px(N.dw), gap = px(RU.GAP, 5),
                edge = px(RU.EDGE, 2), lanes = lanes, brk = row and px(RU.BREAK, 4) + (lanes - 1) * (px(RU.EDGE, 2) + 1) or 0, foot = row and px(N.row, 13) or 0,
                name = px(N.name * words / 100, RU.LEAST), pad = px(RU.PAD), icon = px(16) }
    M.tag = M.name + 3
    local function high(h)
        return math.max(M.tag, math.floor((h - N.row - RU.BREAK) * k * tall / 100 + 0.5)) + M.brk + M.foot
    end
    M.row, M.tank = high(N.h), high(N.tank)
    M.icons, M.kick, M.chip = M.brk + M.foot, M.foot, M.foot
    RU.key, RU.sizes = key, M
    return M
end

--- One box's cuts, in screen pixels from the window's top left: `w` x `h` at `l`, `t`.
--- { l, t, r, b,  life = the health's foot,  row = { l, t, r, b } or nil }
function RU.Cuts(M, l, t, w, h)
    local c = { l = l, t = t, r = l + w, b = t + h, w = w }
    c.life = c.b - M.brk - M.foot
    if M.foot == 0 or c.life - t < M.tag + 8 then      -- too low for both: the health takes it all
        c.life = c.b
    else
        c.row = { c.l, c.b - M.foot, c.r, c.b }
    end
    c.high = c.life - t
    c.under = c.high - M.tag                            -- the room under the name
    c.tight = c.under < M.name + 3                      -- a word stands over the name there
    return c
end

--- What a box this wide has room for (the old tiers' shape: RD.BoxRoom).
function RU.Room(M, c)
    local w = c.w
    local cures = (not c.row and 0) or (w >= 5 * M.foot and 2) or (w >= 3 * M.foot and 1) or 0
    local name = w >= 3 * M.name and "full" or false
    local wide = w >= 5 * M.name
    return { tier = wide and "full" or name and "one" or "floor", cures = cures, name = name, tags = wide, extras = wide }
end

--- Lays `fr` on whole pixels of the window. Out of a fight for secure ones.
function RU.Put(fr, M, l, t, r, b)
    fr:ClearAllPoints()
    fr:SetPoint("TOPLEFT", NS.RD.frame, "TOPLEFT", l * M.u, -t * M.u)
    fr:SetSize((r - l) * M.u, (b - t) * M.u)
end

--- One line's letters: no black round them, they stand on solid ground. `px` = screen pixels.
function RU.Letters(fs, M, px)
    fs:SetFont(RU.FONT, px * M.u, "")
    fs.ruPx = px * M.u
    if fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end
end
function RU.Fill(t, c, a) t:SetColorTexture(c[1], c[2], c[3], a or 1) end

-- ------------------------------------------------------------------ the parts of a box

--- The edge that says "look here": round the whole box, outside it, seen only while it has something to say.
function RU.Edge(sp, M)
    local p, e = sp.deckPlate, M.edge * M.u
    p.bg:Hide()
    p.edgeHold:ClearAllPoints()
    p.edgeHold:SetPoint("TOPLEFT", p, "TOPLEFT", -e, e)
    p.edgeHold:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", e, -e)
    for i, t in ipairs(p.edges) do if i <= 2 then t:SetHeight(e) else t:SetWidth(e) end end
end

--- A name cut to whole letters that fit `room` (units); a hidden one is handed over whole, the tag cuts it. Answers what stands
--- there now, nil = hidden. ONCE HIDDEN, ALWAYS HIDDEN (live 29 Dec 2026, Alterac Valley): a label that has held a hidden name goes
--- on answering "hidden" for its text and its width, with a plain word on it long after. The box of your target's target had held
--- one, RU.Name asked it what it says, and the whole layout stopped there: half a deck, no totems, no ground under the last row.
--- So: never ask a label. What we wrote we remember, and we measure on one that never sees a hidden name.
function RU.Cut(fs, name, room)
    if type(name) ~= "string" or (NS.Secret and NS.Secret(name)) then fs:SetText(name) return nil end
    local r = RU.cutRuler
    if not r then r = CreateFrame("Frame"):CreateFontString(nil, "OVERLAY") RU.cutRuler = r end
    if fs.ruPx and r.ruPx ~= fs.ruPx then r:SetFont(RU.FONT, fs.ruPx, "") r.ruPx = fs.ruPx end
    for _ = 1, 24 do
        if not r.ruPx then break end
        r:SetText(name)
        local ok, w = pcall(r.GetStringWidth, r)
        w = ok and num(w)
        if not w or w <= room or #name <= 2 then break end
        name = name:gsub("[%z\1-\127\194-\244][\128-\191]*$", "")
    end
    fs:SetText(name)
    return name
end

--- The name again on its tag (somebody left mid-fight: another person holds the box now).
function RU.Name(sp)
    local RD, t = NS.RD, sp.deckTag
    local g = t and t.ru
    if not g then return false end
    local room = sp.room
    local name = (room and room.name == false) and "" or RD.BoxName(sp.unit, true)
    local YO = NS.YO
    local ours = not (NS.Secret and NS.Secret(name)) and (name == RD.TANK_WORD or name == RD.BOX_WORD.target or name == RD.BOX_WORD.targettarget)
    if ours then                                           -- (nobody there: no buff's picture and no number to keep a place for, and never "ITS TARGE", seen live 28 Dec)
        g.shown = RU.Cut(t.text, name, g.full)
        if g.shown ~= name then g.shown = RU.Cut(t.text, name:match("^%S+"), g.full) end
    else
        g.shown = RU.Cut(t.text, name, YO and g.room - YO.Room(g.m) * g.m.u or g.room)
    end
    local none = not (NS.Secret and NS.Secret(name)) and (name == nil or name == "")
    t.back:SetShown((not none and t.text:IsShown()) or g.lead > 0)
    if YO then YO.Tag(sp, t, g.m) end                      -- (your own number and colours)
    -- another name = another width: the buff's picture after it moves along (28 Dec, a raid: it stood on a pet's last letter).
    -- Never in a fight; then it waits for the first repaint after it (DC.Arm)
    local said = (type(name) == "string" and not (NS.Secret and NS.Secret(name)) and name or "") .. (t.numOn and "#" or "")
    if g.said ~= said then
        g.said = said
        if sp.dc and sp.dc.row then
            sp.dc.ru = nil
            if not (InCombatLockdown and InCombatLockdown()) and #NS.DC.Kinds() > 0 then sp.dc.ru, sp.dc.where = g, NS.DC.PlaceRow(sp, sp.dc.row) end
        end
    end
    return true
end

--- The tag in the health's corner: the raid group's number or a pet's paw, then the name.
function RU.Tag(sp, M, c, group, paw)
    local RD, t = NS.RD, sp.deckTag
    if t and not t.hold then t:Hide() t = nil end          -- (the old deck's: another shape)
    if not t then
        t = CreateFrame("Frame", nil, sp.deckPlate)        -- the whole box; the small icons hang on it too. Takes no click.
        t:SetAllPoints(sp.deckPlate)
        t.hold = CreateFrame("Frame", nil, t)               -- the tag cuts what is longer than it
        t.hold:SetClipsChildren(true)
        t.text = t.hold:CreateFontString(nil, "OVERLAY")
        t.text:SetJustifyH("LEFT")
        if t.text.SetWordWrap then t.text:SetWordWrap(false) end
        t.text:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
        t.back = t.hold:CreateTexture(nil, "BACKGROUND")
        RU.Fill(t.back, RU.GROUND)
        t.group = t.hold:CreateFontString(nil, "OVERLAY")
        t.group:SetJustifyH("LEFT")
        local g = RD.GTAG.col
        t.group:SetTextColor(g[1], g[2], g[3], 1)
        sp.deckTag = t
    end
    local u, lvl = M.u, sp.heal:GetFrameLevel()
    t:SetFrameLevel(lvl + 5)
    t.hold:SetFrameLevel(lvl + 5)
    local wide = math.floor(c.w * RU.NAME_SHARE)
    RU.Put(t.hold, M, c.l, c.t, c.l + wide, c.t + M.tag)
    RU.Letters(t.text, M, M.name)
    RU.Letters(t.group, M, M.name)
    local names = RD.Sw("names")
    local lead = 0
    if paw then lead = M.tag - 1 elseif group then lead = math.ceil(M.name * 0.62) + 2 end
    -- a box without a group's number (a target's, a pet's) keeps a place for one buff's picture at the tag's end (DC.PlaceRow): the name stops before it
    local pic = (lead == 0 or paw) and NS.DC and NS.DC.Keeps(sp) and wide - M.tag + 1 or nil
    t.ru = { lead = lead, room = ((pic and pic - 1 or wide) - 8 - lead) * u, full = (wide - 8 - lead) * u, m = M, high = c.high, under = c.under, pic = pic }
    t.group:SetText(group and tostring(group) or "")
    t.group:SetShown(group ~= nil and not paw)
    t.group:ClearAllPoints()
    t.group:SetPoint("LEFT", t.hold, "LEFT", 4 * u, 0)
    t.nameX = (4 + lead) * u
    t.text:ClearAllPoints()
    t.text:SetPoint("LEFT", t.hold, "LEFT", t.nameX, 0)
    t.text:SetShown(names)
    t.back:ClearAllPoints()
    t.back:SetPoint("TOPLEFT", t.hold, "TOPLEFT", 0, 0)
    if names then t.back:SetPoint("BOTTOMRIGHT", t.text, "BOTTOMRIGHT", 4 * u, -M.tag * u)
    else t.back:SetPoint("BOTTOMRIGHT", t.hold, "BOTTOMLEFT", (lead + 6) * u, 0) end
    t.numOn = nil
    t:SetShown(names or lead > 0)
    RU.Name(sp)
    return t
end

--- A pet's paw, in the tag before its name.
function RU.Paw(sp, on)
    local p, t = sp.deckPaw, sp.deckTag
    if not (on and t and t.ru and t.ru.lead > 0) then if p then p:Hide() end return false end
    local M = t.ru.m
    p:ClearAllPoints()
    p:SetPoint("LEFT", t.hold, "LEFT", 2 * M.u, 0)
    p:SetSize((M.tag - 2) * M.u, (M.tag - 2) * M.u)
    p:Show()
    return true
end

--- The kick, the cures and a druid's Rebirth on the bar: together the whole of it, no gap to hunt for.
function RU.Row(sp, M, c, kick, lvl)
    local RD, row = NS.RD, c.row
    local shown = {}
    for n, q in ipairs(sp.cures or {}) do
        q.placed = row and not q.unused and RD.Sw("cures") and n <= sp.room.cures or false
        if not q.placed then
            if q.box:IsShown() then q.swHidden = true q.box:Hide() end
            if q.container and q.container.Hide then q.container:Hide() end
        else
            if q.swHidden then
                q.swHidden = nil
                q.box:Show()
                if q.container and q.container.Show then q.container:Show() end
            end
            shown[#shown + 1] = q
        end
    end
    -- (no interrupt in the book: its button leaves the row to the cures; alone it stays, for the right-click on their target)
    kick = kick and row and RD.Sw("kicks") and (#shown == 0 or NS.FG.KickSpell()) and sp.bogey or nil
    sp.rowCut = nil
    if sp.bogey and not kick then sp.bogey:Hide() end
    local rb = NS.DM and NS.DM.RowButton(sp, row and M.foot * M.u or nil, lvl) or nil
    if not row then return end
    local s, L, R = M.foot, row[1], row[3]
    -- who has the row: an interrupt alone or cures alone all of it, both = half each, the same in every box (one without a kick
    -- too: a boss's debuff and the mana keep the left half)
    local knows = kick or RD.Sw("kicks") and NS.FG.KickSpell()
    local cut = #shown == 0 and R or knows and math.floor((L + R) / 2 + 0.5) or L
    -- two cures side by side: each gets the room its three letters need (29 Dec, live: poison said "P"), so their half may grow
    -- a little to the left, never over the mana's number or the kick's word
    local need, all = RU.CureNeeds(M, shown)
    if #shown > 1 and cut > L then cut = math.min(cut, math.max(R - all, L + math.max(RU.PctEnds(M), RU.WordNeeds(M, RU.KICK_WORD)))) end
    if sp.foot then
        sp.foot.pct:ClearAllPoints()
        sp.foot.pct:SetPoint("LEFT", sp.foot, "LEFT", 5 * M.u, 0)
        local ends = L + RU.PctEnds(M)
        sp.foot.crowd = cut > L and cut < ends or nil
    end
    if cut > L and cut < R then sp.rowCut = (cut - L) * M.u end           -- (the signs end there: Signs.lua)
    local kr, cl = cut, kick and cut or L                                  -- the clicks: no kick here = the cures take the click to the row's left end
    if rb then
        local mid = math.max(L + (kick and s or 0), math.min(R - math.max(#shown * s, #shown > 1 and all or 0) - s, (kick or #shown == 0) and cut - math.floor(s / 2) or L))
        RU.Put(rb, M, mid, row[2], mid + s, row[4])
        rb.icon:ClearAllPoints()
        rb.icon:SetPoint("CENTER", rb, "CENTER", 0, 0)
        rb.icon:SetSize(s * M.u, s * M.u)
        NS.DM.Quiet(rb, sp.foot and sp.foot.placed and sp.foot)
        kr, cl = mid, mid + s
    end
    if kick then
        RU.Put(kick, M, L, row[2], kr, row[4])
        kick:SetFrameLevel(lvl + RD.ROW_UP + 1)
        RD.DeckKick(sp)
        RU.KickDress(kick, M, kr - L)
        sp.kickPx = s * M.u
        if kick.SetClipsChildren then kick:SetClipsChildren(true) end
        -- the enemy's cast runs inside the interrupt's piece: what is red is what you click
        sp.rowAt = { L * M.u, row[2] * M.u, kr * M.u, row[4] * M.u }
        RD.PlaceCastStrip(sp, sp.rowAt)
    end
    local edge, from = R, math.max(cut, cl)
    local rest = all <= R - from and all or 0                              -- (no room for every word: even shares)
    for n, q in ipairs(shown) do
        local mine = rest > 0 and need[n] or 0
        rest = rest - mine
        local fl = edge - math.max(mine, math.min(math.floor((edge - from) / (#shown - n + 1) + 0.5), edge - from - rest))
        local l = n == #shown and cl or fl
        RU.Put(q.box, M, l, row[2], edge, row[4])
        q.box:SetFrameLevel(lvl + RD.ROW_UP + 1)
        if q.holder then q.holder:SetFrameLevel(lvl + RD.ROW_UP + 2) end
        q.want = { w = edge - fl, off = (fl - l) / 2 * M.u, m = M }
        RU.CureMark(sp, n, q)
        edge = fl
    end
end

--[[ LIT = THE WHOLE PIECE (28 Dec 2026, Arn: "if you only have interrupt the whole bar before combat is the interrupt button roll
  it in, if have a clense and a interupt , we split the bar in half before combat no more little icons" ... "nothing to clenser
  and interupt back to a resource bar"). The clicks stand there from before the pull; lit, a piece is filled from end to end: the
  spell's name on the cure's colour, on the interrupt the enemy's cast running under it. Two cures side by side: what each takes
  off in three letters, on its colour. No pictures on it. ]]
local RD = NS.RD
RU.FACE = 0.50                                          -- how dark the cure's colour is under white letters
RU.KICK_WORD = "Kick"
RU.FACE_SHORT = { Poison = "PSN", Disease = "DIS", Magic = "MAG", Curse = "CUR" }
function RU.FaceSize(M) return math.min(M.name, M.foot - 2) end
--- What a cure takes off: the kind its colour and its letters come from.
function RU.CureKind(name)
    local kind = nil
    for _, d in ipairs(NS.FA.Cures()) do if d.name == name then for t in pairs(d.types) do kind = kind or t end end end
    return kind
end
--- The screen pixels `word` needs on a piece at the smallest size, its room at both ends in it; 0 = the font is not there yet.
function RU.WordNeeds(M, word)
    local fs = RU.faceRuler
    if not fs then fs = CreateFrame("Frame"):CreateFontString(nil, "OVERLAY") RU.faceRuler = fs end
    RU.Letters(fs, M, math.min(RU.FaceSize(M), RU.LEAST))
    fs:SetText(word)
    local ok, sw = pcall(fs.GetStringWidth, fs)
    sw = ok and num(sw)
    return sw and sw > 0 and math.ceil(sw / M.u) + 3 or 0
end
--- The same for each of these cures' three letters, and all of them together.
function RU.CureNeeds(M, cures)
    local out, all = {}, 0
    for n, q in ipairs(cures) do
        out[n] = RU.WordNeeds(M, RU.FACE_SHORT[RU.CureKind(q.cure) or ""] or "MAG")
        all = all + out[n]
    end
    return out, all
end
--- The spell's name, its last word ("Shock") or `short`, whichever fits `w` screen pixels, and its size; nil = none. `short` gets
--- smaller first, then its first letter alone: a lit cure always says what it takes off (28 Dec, live: an empty green box).
function RU.FaceWord(M, w, name, short)
    if type(name) ~= "string" then return nil end
    name = name:gsub("%s*%b()$", "")                       -- (Forever's "Feral Charge (Bear)": the button says Charge, not (Bear))
    local fs = RU.faceRuler
    if not fs then fs = CreateFrame("Frame"):CreateFontString(nil, "OVERLAY") RU.faceRuler = fs end
    local size = RU.FaceSize(M)
    local function fits(word, px, pad)
        RU.Letters(fs, M, px)
        fs:SetText(word)
        local ok, sw = pcall(fs.GetStringWidth, fs)
        sw = ok and num(sw)
        return sw and sw > 0 and sw <= (w - pad) * M.u
    end
    for _, word in ipairs({ name, name:match("(%S+)$") or name }) do
        if fits(word, size, 8) then return word, size end
    end
    if not short then return nil end
    for px = size, math.min(size, RU.LEAST), -1 do
        if fits(short, px, 3) then return short, px end
    end
    return short:sub(1, 1), size
end
--- A square picture over a wide piece: its middle band, never squeezed.
function RU.FacePic(tex, w, h)
    if not tex.SetTexCoord then return end
    local x, y = 0.42, 0.42
    if w >= h then y = x * h / w else x = y * w / h end
    tex:SetTexCoord(0.5 - x, 0.5 + x, 0.5 - y, 0.5 + y)
end
--- `host` filled as a lit piece: { edge, ground, text }. The host is as big as the piece.
function RU.FaceDress(host, M, w, name, kind)
    local out, col = host.ruFace, RD.CURE_COL[kind or ""] or RD.COL.green
    if not out then
        out = { edge = host:CreateTexture(nil, "BACKGROUND", nil, 1), ground = host:CreateTexture(nil, "BACKGROUND", nil, 2), text = host:CreateFontString(nil, "OVERLAY") }
        out.edge:SetAllPoints(host)
        out.text:SetTextColor(1, 1, 1, 1)
        out.text:SetPoint("CENTER", host, "CENTER", 0, 0)
        host.ruFace = out
    end
    RU.Fill(out.edge, col)
    out.ground:ClearAllPoints()
    out.ground:SetPoint("TOPLEFT", host, "TOPLEFT", M.u, -M.u)
    out.ground:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -M.u, M.u)
    RU.Fill(out.ground, { col[1] * RU.FACE, col[2] * RU.FACE, col[3] * RU.FACE })
    local size
    out.word, size = RU.FaceWord(M, w, name, RU.FACE_SHORT[kind or ""])
    RU.Letters(out.text, M, size or RU.FaceSize(M))
    out.text:SetText(out.word or "")
    if NS.PS then NS.PS.Rim(host, M, true) end              -- (it stands out of the row: press it. The game's own button: never touched again)
    return out
end

--[[ NOT READY YET, ON A WIDE PIECE (29 Dec 2026, Arn: "the interrupt sweep is like a clockwise thing but becaues tis a bar its distorted can
  we use another type of animation", then "the sweep is the gcd not the cast bar the cast of the enemy is there"). The enemy's cast runs
  sideways through this very row, so nothing else may cover it sideways:
    - "line": the global cooldown, a thin line along the bottom edge that runs out
    - "blind": your interrupt's OWN cooldown, a dark blind over the whole piece that rolls up as it comes back
  The game moves both from its own timer objects, a fight too; we read nothing. They take the same call as a round sweep, so whoever fed
  that feeds these. An object with no time left in it hides them (an empty timer may stand as a full bar). ]]
RU.COVER = 0.72
local function left()                                       -- 0 with nothing left, else 1: the game's own curve
    if RU.leftCurve == nil then
        RU.leftCurve = false
        local make = C_CurveUtil and C_CurveUtil.CreateCurve
        local ok, c = false, nil
        if make then ok, c = pcall(make) end
        if ok and c and c.AddPoint and pcall(function() c:AddPoint(0, 0) c:AddPoint(0.03, 1) c:AddPoint(3600, 1) end) then RU.leftCurve = c end
    end
    return RU.leftCurve or nil
end
local function feed(s, dur)
    local bar = s.bar
    local D = Enum and Enum.StatusBarTimerDirection
    if dur == nil or not (bar.SetTimerDuration and D) then bar:SetAlpha(0) return false end
    local I = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
    if not pcall(bar.SetTimerDuration, bar, dur, I, D.RemainingTime) then bar:SetAlpha(0) return false end
    local c, shown = left(), false
    if c and dur.EvaluateRemainingDuration then
        shown = pcall(function() bar:SetAlpha(dur:EvaluateRemainingDuration(c)) end)      -- (handed on, never read)
    end
    if not shown then bar:SetAlpha(1) end
    return true
end
function RU.Slide(host, kind, M)
    local s, line = CreateFrame("Frame", nil, host), kind == "line"
    if line then
        s:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
        s:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
        s:SetHeight(2 * M.u)
    else s:SetAllPoints(host) end
    if s.EnableMouse then s:EnableMouse(false) end
    local bar = CreateFrame("StatusBar", nil, s)
    bar:SetAllPoints(s)
    bar:SetStatusBarTexture(RD.WHITE)
    if line then bar:SetStatusBarColor(RU.INK[1], RU.INK[2], RU.INK[3], 0.9)
    else
        bar:SetStatusBarColor(RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], RU.COVER)
        if bar.SetOrientation then bar:SetOrientation("VERTICAL") end
        if bar.SetReverseFill then bar:SetReverseFill(true) end      -- (it hangs from the top)
    end
    if bar.EnableMouse then bar:EnableMouse(false) end
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:SetAlpha(0)
    s.bar = bar
    s.SetCooldownFromDurationObject = feed
    return s
end

--- The interrupt's face over its whole piece: its name on the cast that runs there, else its picture. Out of a fight.
function RU.KickDress(k, M, w)
    RD.KickFace(k, M.foot * M.u, 0, w * M.u)
    if not k.deckWord then
        local lit = CreateFrame("Frame", nil, k.face)          -- all of it that a cast nobody can stop takes away again (Guard.lua)
        lit:SetAllPoints(k.face)
        lit:EnableMouse(false)
        k.face.lit = lit
        if k.deckIcon then k.deckIcon:SetParent(lit) end
        for _, t in ipairs(k.deckRim or {}) do t:SetParent(lit) end
        k.deckWord = lit:CreateFontString(nil, "OVERLAY", nil, 6)
        k.deckWord:SetPoint("CENTER", lit, "CENTER", 0, 0)
        k.deckWord:SetTextColor(1, 1, 1, 1)
        k.blind, k.wait = RU.Slide(lit, "blind", M), RU.Slide(lit, "line", M)      -- (RD.KickCooldown; the round one is for square faces)
    end
    k.wait:SetHeight(2 * M.u)
    RU.Letters(k.deckWord, M, RU.FaceSize(M))
    -- (a mage's "Counterspell" is too long for half a row: it said nothing and showed a strip of its picture, live 29 Dec 2026)
    local word, size = RU.FaceWord(M, w, NS.FG and NS.FG.KickSpell and NS.FG.KickSpell() or nil, RU.KICK_WORD)
    if size then RU.Letters(k.deckWord, M, size) end
    k.deckWord:SetText(word or "")
    k.deckWord:Show()
    if k.deckIcon then
        k.deckIcon:SetShown(word == nil)
        RU.FacePic(k.deckIcon, w, M.foot)
    end
end

--- The cure's marker, as big as its piece: the game shows it while there is something to cure and nothing else of it is ours. Its
--- size is fixed when it is made, so every size has its own (kept for when that size comes back). Out of a fight, never in a drag.
function RU.CureMark(sp, n, q)
    local FA, want = NS.FA, q.want
    if not (want and FA and FA.AddSlot) then return false end
    local M = want.m
    local key = ("%s:%d:%d:%.3f:%s"):format(tostring(q.cure), want.w, M.foot, M.u, NS.PS and NS.PS.Sig() or "")
    if q.fillKey ~= key then
        if (InCombatLockdown and InCombatLockdown()) or (NS.SG and NS.SG.Dragging and NS.SG.Dragging()) then return false end
        RU.CureDrop(q)
        q.fills = q.fills or {}
        local rec = q.fills[key]
        if not rec then
            local ok, c = pcall(CreateFrame, "AuraContainer", nil, q.holder or RD.frame, "CustomAuraContainerTemplate")
            if not (ok and c) then return false end
            rec = { container = c }
            q.fills[key] = rec
            c:SetSize(1, 1)
            c:SetUnit(sp.unit)
            local types, name, first = nil, q.cure, RU.CureKind(q.cure)
            for _, d in ipairs(FA.Cures()) do if d.name == name then types = d.types end end
            RU.marks = (RU.marks or 0) + 1
            rec.slot = FA.AddSlot(c, "BiSCureFill" .. RU.marks, "HARMFUL|RAID_PLAYER_DISPELLABLE", {
                candidateFilters = { includeDispelTypes = types },
                initializeFrame = FA.Placed(function(b)
                    if b.GetRegions then for _, r in ipairs({ b:GetRegions() }) do if r.Hide then pcall(r.Hide, r) end end end
                    for _, k in ipairs({ "Icon", "icon", "Border", "border", "Count", "count", "Cooldown" }) do
                        local part = b[k]
                        if type(part) == "table" and part.Hide then pcall(part.Hide, part) end
                    end
                    RU.FaceDress(b, M, want.w, name, first)
                    if b.EnableMouse then pcall(b.EnableMouse, b, false) end
                    if b.SetMouseClickEnabled then pcall(b.SetMouseClickEnabled, b, false) end
                    if not rec.sweep then rec.sweep = RU.Slide(b, "line", M) end
                    if q.container == c then q.sweep = rec.sweep end
                end, { want.w * M.u, M.foot * M.u }, "CENTER", c, 0, 0),
            })
        end
        q.container, q.fillKey, q.sweep, q.slot = rec.container, key, rec.sweep, rec.slot
        RD.Resweep(q.sweep)
        pcall(q.container.SetUnit, q.container, sp.unit)
        if q.container.SetEnabled then pcall(q.container.SetEnabled, q.container, true) end
        q.container:Show()
    end
    q.container:ClearAllPoints()
    q.container:SetPoint("CENTER", q.box, "CENTER", want.off, 0)
    return true
end
--- How far "100%" reaches from the row's left end, in screen pixels.
function RU.PctEnds(M) return 5 + math.ceil(M.name * 1.9) end
--- A pretend one on a frame of ours (the setup, the signs' samples): where and how the real one stands.
function RU.CureLike(fr, q)
    local want, first = q.want, RU.CureKind(q.cure)
    local M = want.m
    fr:ClearAllPoints()
    fr:SetPoint("CENTER", q.box, "CENTER", want.off, 0)
    fr:SetSize(want.w * M.u, M.foot * M.u)
    return RU.FaceDress(fr, M, want.w, q.cure, first)
end
--- The marker of now put away.
function RU.CureDrop(q)
    local c = q.container
    if c then
        if c.SetEnabled then pcall(c.SetEnabled, c, false) end
        c:Hide()
    end
    RD.Unsweep(q.sweep)
    q.container, q.key, q.fillKey, q.sweep = nil, nil, nil, nil
end
do      -- the drag is over: the markers in their new size (dragging the width lays nothing again by itself)
    local let = RD.EndGrip
    function RD.EndGrip(...)
        local r = let(...)
        if r and RU.On() then
            for _, sp in ipairs(RD.spokes or {}) do
                if sp.ru then for n, q in ipairs(sp.cures or {}) do if q.placed then RU.CureMark(sp, n, q) end end end
            end
        end
        return r
    end
end

--- ONE BOX: `r` its place among the boxes and `ox`, `oy` the boxes' corner, all in screen pixels. Out of a fight.
function RU.Lay(sp, M, r, ox, oy, kick, group, pet)
    local RD, EN = NS.RD, NS.EN
    local c = RU.Cuts(M, ox + r.x, oy + r.y, r.w, r.h)
    local plate = RD.DeckPlate(sp)
    RU.Put(plate, M, c.l, c.t, c.r, c.b)
    RU.Edge(sp, M)
    plate:Show()
    sp.ru, sp.room = c, RU.Room(M, c)
    if plate.mate then plate.mate:Hide() end
    RU.Put(sp.heal, M, c.l, c.t, c.r, c.life)
    -- the gap under the health heals too: no dead strip between the two
    if sp.heal.SetHitRectInsets then sp.heal:SetHitRectInsets(0, 0, 0, c.row and -M.brk * M.u or 0) end
    sp.heal:Show()
    local lvl = sp.heal:GetFrameLevel()
    if plate.mateHold then plate.mateHold:SetFrameLevel(lvl + 6) end
    if EN and EN.Box and EN.Box(sp) then
        sp.en.box:ClearAllPoints()
        sp.en.box:SetAllPoints(sp.heal)
        sp.en.inset = 0
        if sp.en.bg then RU.Fill(sp.en.bg, RU.LOST) end
    end
    RD.MakeCastStrip(sp)
    local u = M.u
    local row = c.row and { c.row[1] * u, c.row[2] * u, c.row[3] * u, c.row[4] * u } or nil
    if EN and EN.PlaceFoot then EN.PlaceFoot(sp, RD.Sw("resbar") and row or nil, 0, M) end
    RD.PlaceCastStrip(sp, row)
    sp.rowAt, sp.kickPx = row, nil
    if EN and EN.PlaceLine then EN.PlaceLine(sp, nil, M, c) end
    RU.Row(sp, M, c, kick, lvl)
    sp.deckW = c.w * u
    RU.Tag(sp, M, c, (group and RD.Sw("gtag") and not pet and sp.room.name) and group or nil, pet and sp.room.tags)
    if not sp.room.extras and sp.tideTag then sp.tideTag:Hide() end
    if NS.SG then NS.SG.Forget(sp) end
    RD.CueSpot(sp)
    if EN and EN.HeadMana and sp.en then EN.HeadMana(sp) end
    return c
end

--- Back to the old ways (the radar, the engineer's view): what only the ruler sets, put back.
function RU.Drop(sp)
    if not sp.ru then return false end
    sp.ru = nil
    if sp.bogey and sp.bogey.SetClipsChildren then sp.bogey:SetClipsChildren(false) end
    sp.rowAt = nil
    if sp.heal.SetHitRectInsets then sp.heal:SetHitRectInsets(0, 0, 0, 0) end
    if sp.en then
        local b = sp.en.box
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", sp.heal, "TOPLEFT", 1, -1)
        b:SetPoint("BOTTOMRIGHT", sp.heal, "BOTTOMRIGHT", -1, 1)
        sp.en.inset = nil
        if sp.en.bg then sp.en.bg:SetColorTexture(NS.EN.BG[1], NS.EN.BG[2], NS.EN.BG[3], NS.EN.BG[4]) end
    end
    return true
end

-- ------------------------------------------------------------------ what stands on a health

--- The room under the name, or the whole health where there is none: its middle, from the health's middle, in units.
function RU.Mid(sp)
    local c, M = sp.ru, RU.sizes
    if not (c and M) then return 0 end
    return c.tight and 0 or -(M.tag / 2) * M.u
end
--- Letters for a word there: the biggest first, in units, and the smallest that may be.
function RU.Word(sp)
    local c, M = sp.ru, RU.sizes
    local room = (c.tight and c.high or c.under) - 3
    local top = c.w >= 7 * M.name and M.name or RU.LEAST
    return math.max(RU.LEAST, math.min(top, room)) * M.u, RU.LEAST * M.u
end
--- WHERE A WORD STANDS on a health (the cue, DEAD, OFFLINE, the res picture): at its left, under the name, after the small
--- icons' places. In units: x from the health's left, y from its middle, how wide it may be, the letters' size and least.
function RU.At(sp, dead)
    local c, M = sp.ru, RU.sizes
    if not (c and M) then return nil end
    local wide = not dead and not c.tight and NS.DH and NS.DH.Wide and NS.DH.Wide(sp) or 0         -- your heals over time stand before it (the dead have none)
    local x = 4 + wide + (wide > 0 and 2 or 0)
    local size, least = RU.Word(sp)
    local clear = math.floor(c.w * RU.CLEAR)
    return { x = x * M.u, y = RU.Mid(sp), room = math.max(0, clear - x - 4) * M.u, size = size, least = least, m = M,
             pic = math.min(M.icon, math.max(10, (c.tight and c.high or c.under) - 4)) * M.u }
end
--- The word in the biggest letters that fit there. Size, does it fit.
function RU.FitWord(fs, at)
    local u = at.m.u
    for s = at.size, at.least - 0.001, -u do
        fs:SetFont(RU.FONT, s, "")
        local ok, w = pcall(fs.GetStringWidth, fs)
        if not (ok and type(w) == "number") or (NS.Secret and NS.Secret(w)) or w <= at.room then return s, true end
    end
    return at.least, false
end
--- Its solid dark ground, made once a word: never letters on a colour, never an outline.
function RU.Ground(host, fs, M)
    if not fs.ruBack then
        fs.ruBack = host:CreateTexture(nil, "BACKGROUND")
        RU.Fill(fs.ruBack, RU.GROUND)
    end
    fs.ruBack:ClearAllPoints()
    fs.ruBack:SetPoint("TOPLEFT", fs, "TOPLEFT", -4 * M.u, M.u)
    fs.ruBack:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 4 * M.u, -M.u)
    return fs.ruBack
end
--- The small icons bottom left: how big (screen pixels, their dark square included), 0 = no room.
function RU.Small(sp)
    local c, M = sp.ru, RU.sizes
    if not (c and M) then return 0 end
    local s = math.min(M.icon, c.under - 2)
    return s >= 12 and s or 0
end

--- MANA TIDE / GROUNDING and its seconds: a note, so it says it on the notification row (its own solid colour), under a
--- cast, the kick and the cures. No row (the old views, a folded box): its old line under the name.
function RU.TideOn(sp, t)
    local RD, M = NS.RD, RU.sizes
    local row = sp.ru and sp.ru.row and sp.foot
    if t.ruRow == (row and sp.ru or nil) then return row ~= nil end
    t.ruRow = row and sp.ru or nil
    t:ClearAllPoints()
    t.text:ClearAllPoints()
    if not t.back then
        t.back = t:CreateTexture(nil, "BACKGROUND")
        t.back:SetAllPoints(t)
        RU.Fill(t.back, RU.TIDE)
    end
    t.back:SetShown(row and true or false)
    if row then
        t:SetAllPoints(row)
        if t.SetFrameLevel and row.GetFrameLevel then t:SetFrameLevel(row:GetFrameLevel() + 2) end
        RU.Letters(t.text, M, math.min(M.name, M.foot - 2))
        t.text:SetPoint("LEFT", t, "LEFT", RU.PAD / 2 * M.u, 0)
        t.text:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
        return true
    end
    local c = RD.TIDE_COL
    t:SetPoint("TOPLEFT", sp.deckPlate, "TOPLEFT", RD.DECK_TAG.x, RD.DECK_TAG.y - RD.DECK_TAG.size - 3)
    t:SetSize(80, 11)
    t.text:SetFont(RD.DECK_TAG.font, 8, "OUTLINE")
    t.text:SetPoint("LEFT", t, "LEFT", 0, 0)
    t.text:SetTextColor(c[1], c[2], c[3], c[4])
    return false
end

-- ------------------------------------------------------------------ the window

--- The window's own corner on a whole pixel, so nothing in it can fall between two. Out of a fight.
function RU.Snap()
    local f = NS.RD.frame
    if not (f and f.GetLeft) or (InCombatLockdown and InCombatLockdown()) then return false end
    local k = RU.Per()
    local l, t = num(f:GetLeft()), num(f:GetTop())
    local ok, p, rel, rp, x, y = pcall(f.GetPoint, f)
    x, y = num(x), num(y)
    if not (l and t and ok and type(p) == "string" and x and y) then return false end
    local dx, dy = math.floor(l * k + 0.5) - l * k, math.floor(t * k + 0.5) - t * k
    if math.abs(dx) < 0.01 and math.abs(dy) < 0.01 then return false end
    f:ClearAllPoints()
    f:SetPoint(p, rel, rp, x + dx / k, y + dy / k)
    return true
end

--- Nothing behind the boxes, and nothing unseen that takes a click: the window's mouse is only where the boxes are (a gap
--- between two of them is nobody, so a wheel or a click there heals no one and picks nobody up). `y0`, `h`, `H` in units.
function RU.Window(on, W, y0, h, H)
    local RD = NS.RD
    local f = RD.frame
    if not f then return end
    RU.boxes = on and { y0, h } or nil                       -- (where the boxes stand, for the ground behind them: TopRow.lua)
    if f.SetHitRectInsets then
        if on then f:SetHitRectInsets(RU.PAD, RU.PAD, y0, math.max(0, H - y0 - h)) else f:SetHitRectInsets(0, 0, 0, 0) end
    end
    if RD.hull then RD.hull:SetShown(not on) end
    for _, ring in ipairs(RD.edges or {}) do
        for _, side in ipairs({ "top", "bottom", "left", "right" }) do ring[side]:SetShown(not on) end
    end
end
