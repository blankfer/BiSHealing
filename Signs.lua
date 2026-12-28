--[[
  BiSHealing / Forever :: Signs.lua (NS.SG) - THE DEBUFF ON THE BOX: PICTURE FIRST (27 Dec 2026).

  Arn's pick, B of https://claude.ai/artifact/UFvjMGfMFKuXd7RW7LS8VM: "the debuff is a big picture on the left, with its
  stacks and its time running out. A word comes only when it changes what you do." It takes the place of the words across
  the bar's middle and the small icons after the name (DebuffCues.lua, 24 Nov) and of the boss icon in the middle
  (BossDebuffs.lua stands on the same spot now, under every sign here).

  WHAT EACH ONE SAYS, most urgent first (one shows: each covers the ones under it, picture and word):
    MIND CONTROL   no debuff to draw: the word alone
    NO HEAL        red      direct heals do nothing
    DON'T CURE     amber    of a type your cures remove, and removing it hurts the raid
    PAST 90%       amber    heal them over the line (HealPast.lua draws the line itself)
    -50%           amber    your heals land weaker
  THE GAME LOCKS THE SPELLS (27 Dec): no box may pick a friend's debuff by its spell, so NO HEAL, DON'T CURE, PAST and -50%
  are only built for a spell the game leaves open (DC.Open; none met yet) - BossTimes.lua says them in words instead.
    (no word)      blue     cure it (any debuff of a type you cure): the picture says what, the button under the health lights up
    (no word)      grey     a boss's debuff nobody can remove (BossDebuffs.lua)
  A BLUE EDGE ALWAYS MEANS "YOUR CURE TAKES IT OFF", whatever the word says (a curable -75%: amber word, blue edge).

  THE HOSE: the client shows a sign only while such an aura is on them, and draws its icon, its sweep, its seconds and its
  stacks. Nothing here reads an aura. Everything is made inside the client's own button (initializeFrame), on a frame of
  ours in it, at a level by urgency.

  THE ROOM (SG.Geo): the left 70% of the health at most, never the right side (the missing health shows there). A narrow
  box takes the shorter word, then none: the picture alone. Nothing takes a click: the box heals.

  UNTESTED LIVE: the seconds written by the client (SetDurationText), the id filters in a raid fight, the stacking.
]]
local _, NS = ...
NS = NS or {}
local SG = {}
NS.SG = SG

SG.FONT = "Fonts\\ARIALN.TTF"
SG.PX_MIN, SG.PX_MAX, SG.PX_SHARE = 8, 26, 0.36      -- the picture: never wider than this share of the box
SG.CLEAR = 0.70                                      -- signs end here; the rest of the health stays empty
SG.X, SG.GAP, SG.WORD_MAX, SG.WORD_MIN = 2, 3, 13, 8
SG.SECS_MIN = 15                                     -- a picture smaller than this has no room for its seconds
SG.STEP = 3                                          -- frame levels a sign takes: the picture and the word, the sweep, the letters
SG.COL = {
    bad  = { 1.00, 0.35, 0.31, 1 },
    care = { 1.00, 0.76, 0.30, 1 },
    cure = { 0.37, 0.69, 1.00, 1 },                  -- art
    boss = { 0.62, 0.62, 0.66, 1 },
}
SG.PLATE = { 0.05, 0.06, 0.07, 0.92 }
SG.MC = { "MIND CONTROL", "MC" }
SG.KEYS = { "cure", "reduce", "past", "nocure", "noheal" }      -- least urgent first

local function secret(v) return NS.Secret and NS.Secret(v) end
local function fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function on(key) local CU = NS.CU return CU and CU.On and CU.On(key) or false end
local function num(v) return type(v) == "number" and not secret(v) and v or nil end

-- ----------------------------------------------------------------- which signs

--- The signs this character can get now, least urgent first: { key, ids, col, edge, words }. Read at most once a second
--- and kept through a fight (forty boxes ask in one repaint). Answers the list and its fingerprint.
function SG.List()
    local flags = ""
    for _, k in ipairs(SG.KEYS) do flags = flags .. (on(k) and "1" or "0") end
    local now = GetTime and GetTime() or 0
    if SG.list and SG.flags == flags and (SG.listAt == now or now - SG.listAt < 1 or fight()) then return SG.list, SG.sig end
    local DC, out, parts = NS.DC, {}, {}
    local mine = on("cure") and DC.Ids("cure") or {}
    local function add(key, col, words, ids)
        local yours, rest = {}, {}
        for id in pairs(ids) do
            if key ~= "nocure" and key ~= "cure" and mine[id] then yours[id] = true else rest[id] = true end
        end
        for _, set in ipairs({ { rest, SG.COL[col], "" }, { yours, SG.COL.cure, "+" } }) do
            if next(set[1]) then
                out[#out + 1] = { key = key .. set[3], ids = set[1], col = SG.COL[col], edge = set[2], words = words }
                local n = 0
                for _ in pairs(set[1]) do n = n + 1 end
                parts[#parts + 1] = key .. set[3] .. n
            end
        end
    end
    if on("cure") then                                            -- by its TYPE: the game allows that, a list of spells it does not
        local types, names = DC.MyTypes(), {}
        for t in pairs(types) do names[#names + 1] = t end
        table.sort(names)
        if #names > 0 then
            out[#out + 1] = { key = "cure", types = types, col = SG.COL.cure, edge = SG.COL.cure, words = {} }
            parts[#parts + 1] = "cure " .. table.concat(names, "+")
        end
    end
    if on("reduce") then
        local cuts = DC.Cuts()                                   -- (the biggest cut first: made last, on top)
        for i = #cuts, 1, -1 do
            local p = math.floor(cuts[i] * 100 + 0.5)
            add("reduce" .. p, "care", { "-" .. p .. "%" }, DC.Ids("reduce", cuts[i]))
        end
    end
    if on("past") and NS.HP and NS.HP.Groups then
        local groups, ps = NS.HP.Groups(), {}
        for p in pairs(groups) do ps[#ps + 1] = p end
        table.sort(ps)
        for _, p in ipairs(ps) do
            local n = math.floor(p * 100 + 0.5) .. "%"
            add("past" .. n, "care", { "PAST " .. n, n }, groups[p])
        end
    end
    if on("nocure") then add("nocure", "care", { "DON'T CURE", "NO CURE", "NO" }, DC.Ids("nocure")) end
    if on("noheal") then add("noheal", "bad", { "NO HEAL", "0%" }, DC.Ids("noheal")) end
    local sig = flags .. table.concat(parts, ",")
    SG.flags, SG.listAt = flags, now
    if not (SG.list and SG.sig == sig) then SG.list, SG.sig = out, sig end      -- (the same signs: the same table, no box asks again)
    return SG.list, SG.sig
end

--- Does any sign stand on the left of the health? (the heal cue's word makes room for it: RD.CueSpot)
function SG.On()
    for _, k in ipairs(SG.KEYS) do if on(k) then return true end end
    return NS.BD and NS.BD.On and NS.BD.On() or false
end

-- ----------------------------------------------------------------- where

function SG.Bar(sp) return (sp.en and sp.en.bar) or sp.heal or sp.deckPlate end

--- The picture and the word on this box: { px, x, y, tx, room, h }. Asked once per size of the box (EN.Size forgets it).
function SG.Geo(sp)
    if sp.sgGeo and sp.sgGeo.w == sp.deckW then return sp.sgGeo end
    local bar, EN = SG.Bar(sp), NS.EN
    local w = num(sp.deckW) or (bar.GetWidth and num(bar:GetWidth())) or 0
    local h = (bar.GetHeight and num(bar:GetHeight())) or 0
    if w <= 0 then w = 74 end
    if h <= 0 then h = 24 end
    -- no name strip: the name stands on the health's top left, so the signs go under it, or past it on a thin bar
    local tag = sp.deckTag
    local name = tag and tag.text and (not tag.text.IsShown or tag.text:IsShown()) and num(sp.deckW) and sp.room and sp.room.name
    local named = name and not (EN and EN.HeadOn and EN.HeadOn(sp)) or false
    local low = named and h >= 26
    local tall = low and h - 12 or h
    local px = math.floor(math.max(SG.PX_MIN, math.min(SG.PX_MAX, tall - 2, w * SG.PX_SHARE)))
    local g = { w = sp.deckW, h = h, px = px, x = SG.X, y = low and -6 or 0, tall = tall }
    if named and not low then g.x = math.max(SG.X, math.floor(w * SG.CLEAR) - px) end
    g.tx = g.x + px + SG.GAP
    g.room = math.floor(w * SG.CLEAR) - g.tx
    if g.room < 10 then g.room = 0 end
    sp.sgGeo = g
    return g
end

--- The frame level of sign `i` (0 = the boss's): over the dead mark and the heal cue's word, the most urgent on top.
function SG.Level(bar, i)
    local l = bar.GetFrameLevel and num(bar:GetFrameLevel())
    return l and l + 8 + i * SG.STEP or nil
end

--- The longest of `words` that fits `room` px in letters worth reading: word, size, width (nil: none fits).
function SG.Fit(words, room, tall)
    local RD = NS.RD
    if not (words and words[1] and room > 0 and RD and RD.FitLetters) then return nil end
    local fs = SG.ruler
    if not fs then
        fs = CreateFrame("Frame"):CreateFontString(nil, "OVERLAY")
        SG.ruler = fs
    end
    local top = math.max(6, math.min(SG.WORD_MAX, math.floor(tall * 0.7)))
    fs:SetFont(SG.FONT, top, "OUTLINE")
    for i, word in ipairs(words) do
        fs:SetText(word)
        local size, fits = RD.FitLetters(fs, SG.FONT, top, i == #words and 6 or math.min(top, SG.WORD_MIN), room - 4)
        if fits then
            local ok, tw = pcall(fs.GetStringWidth, fs)
            return word, size, ok and num(tw) or room - 4
        end
    end
    return nil
end

-- ----------------------------------------------------------------- one sign

local function quiet(b)
    for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do
        if b[m] then pcall(b[m], b, false) end
    end
end

--- The word on its plate, right of the picture (or from the left edge: `x`), drawn on `host`. One plate width for every
--- sign of a box, so the one on top covers the words under it. Two regions, no frame of its own (forty boxes, ten signs).
function SG.Word(host, sp, x, y, word, size, pw, col)
    local w = { host = host, plate = host:CreateTexture(nil, "BACKGROUND"), text = host:CreateFontString(nil, "OVERLAY") }
    w.plate:SetColorTexture(SG.PLATE[1], SG.PLATE[2], SG.PLATE[3], SG.PLATE[4])
    w.text:SetPoint("LEFT", w.plate, "LEFT", 2, 0)
    w.text:SetTextColor(col[1], col[2], col[3], 1)
    SG.SetWord(w, sp, x, y, word, size, pw)
    return w
end
function SG.SetWord(w, sp, x, y, word, size, pw)
    w.x, w.w, w.h = x, pw, size + 4
    w.plate:ClearAllPoints()
    w.plate:SetPoint("LEFT", SG.Bar(sp), "LEFT", x, y)
    w.plate:SetSize(pw, size + 4)
    w.text:SetFont(SG.FONT, size, "OUTLINE")
    w.text:SetText(word)
end

--- Dress a button (the client's, inside its creation; or a pretend one of ours): the picture with its edge, the sweep, the
--- seconds, the stacks, the word. Each hand-over on its own: what a client refuses is the one thing missing (SG.refused).
function SG.Dress(button, sp, g, sign, lvl)
    quiet(button)
    if button.GetRegions then for _, r in ipairs({ button:GetRegions() }) do if r.Hide then pcall(r.Hide, r) end end end
    local out = {}
    local function hand(method, part, ...)
        if type(button[method]) ~= "function" then return false end
        local ok, why = pcall(button[method], button, part, ...)
        if not ok then SG.refused = method .. ": " .. tostring(why):sub(1, 90) end
        return ok
    end
    local hold = CreateFrame("Frame", nil, button)
    hold:SetAllPoints(button)
    if lvl then hold:SetFrameLevel(lvl) end
    out.edge = hold:CreateTexture(nil, "BACKGROUND")
    out.edge:SetAllPoints(hold)
    out.edge:SetColorTexture(sign.edge[1], sign.edge[2], sign.edge[3], 1)
    out.icon = hold:CreateTexture(nil, "ARTWORK")
    local inset = g.px >= 18 and 2 or 1
    out.icon:SetPoint("TOPLEFT", hold, "TOPLEFT", inset, -inset)
    out.icon:SetPoint("BOTTOMRIGHT", hold, "BOTTOMRIGHT", -inset, inset)
    out.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    hand("SetIcon", out.icon)
    local okC, cd = pcall(CreateFrame, "Cooldown", nil, hold, "CooldownFrameTemplate")
    if okC and cd then
        cd:SetAllPoints(out.icon)
        if lvl then cd:SetFrameLevel(lvl + 1) end
        if cd.SetDrawBling then cd:SetDrawBling(false) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
        if cd.SetReverse then cd:SetReverse(true) end            -- fills in as it runs out
        hand("SetDurationCooldown", cd)
        out.sweep = cd
    end
    -- the letters over the sweep, never ON it: the game hides a sweep that has no time to count, and the stacks with it
    local top = CreateFrame("Frame", nil, hold)
    top:SetAllPoints(hold)
    if lvl then top:SetFrameLevel(lvl + 2) end
    local small = math.max(7, math.min(11, math.floor(g.px * 0.45)))
    out.stacks = top:CreateFontString(nil, "OVERLAY")
    out.stacks:SetFont(SG.FONT, small + 1, "OUTLINE")
    out.stacks:SetPoint("BOTTOMRIGHT", hold, "BOTTOMRIGHT", 0, 1)
    hand("SetApplicationCount", out.stacks)
    if g.px >= SG.SECS_MIN then
        out.secs = top:CreateFontString(nil, "OVERLAY")
        out.secs:SetFont(SG.FONT, small, "OUTLINE")
        out.secs:SetPoint("TOPLEFT", hold, "TOPLEFT", 1, -1)
        hand("SetDurationText", out.secs, {})
    end
    if sign.word then
        out.word = SG.Word(hold, sp, g.tx, g.y, sign.word, sign.size, sign.pw, sign.col)
    end
    button.sg = out
    return out
end

--- The words of `list` measured for a box: { [i] = { word, size } }, the one plate width, and `look` = what it all comes
--- to in one line. Boxes with the same look share a build, however wide they are (measured once per room and height).
SG.plans = {}
function SG.Plan(list, lsig, g)
    local key = table.concat({ lsig, g.px, g.x, g.y, g.room, g.tall }, "|")
    local p = SG.plans[key]
    if p then return p end
    p = { pw = 0 }
    local look = { lsig, g.px, g.x, g.y }
    for i, s in ipairs(list) do
        local word, size, tw = SG.Fit(s.words, g.room, g.tall)
        if word then
            p[i] = { word, size }
            p.pw = math.max(p.pw, math.ceil(tw) + 4)
            look[#look + 1] = i .. word .. size
        end
    end
    p.look = table.concat(look, "|")
    SG.plans[key] = p
    return p
end

-- ----------------------------------------------------------------- the box

local function live(s, want)
    if not s or s.live == want then return end
    s.live = want
    if s.row.SetEnabled then pcall(s.row.SetEnabled, s.row, want) end
end

--- One box's signs, for its unit: built once per set of signs and size (kept: a deck dragged back to a size it had finds
--- them again), never while the deck is being dragged, and a fight keeps what it has.
--- The deck is being pulled to a new size right now: nothing is built until it is let go (SG.Refresh).
function SG.Dragging() local RD = NS.RD return RD and RD.grip and RD.grip.sizing and true or false end

function SG.Arm(sp)
    local FA, DC = NS.FA, NS.DC
    if not (FA and FA.Available and FA.Available() and DC and sp.heal and sp.unit) then live(sp.sg, false) return false end
    local list, lsig = SG.List()
    if #list == 0 then live(sp.sg, false) return false end
    local s = sp.sg
    if s and s.of ~= list or not s then
        local g = SG.Geo(sp)
        local plan = SG.Plan(list, lsig, g)
        local sig = plan.look
        if s and s.sig == sig then
            s.of = list
        elseif not (s and (fight() or SG.Dragging())) then
            live(s, false)
            sp.sgs = sp.sgs or {}
            s = sp.sgs[sig] or SG.Build(sp, g, list, plan)
            if not s then return false end
            s.of = list
            sp.sg, sp.sgs[sig] = s, s
        end
    end
    if s.unit ~= sp.unit then
        pcall(s.row.SetUnit, s.row, sp.unit)
        s.unit = sp.unit
    end
    live(s, true)
    return true
end

function SG.Build(sp, g, list, plan)
    local FA, DC, bar = NS.FA, NS.DC, SG.Bar(sp)
    local okR, row = pcall(CreateFrame, "AuraContainer", nil, sp.deckPlate or sp.heal, "CustomAuraContainerTemplate")
    if not (okR and row) then return nil end
    row:SetSize(g.px, g.px)
    row:SetPoint("LEFT", bar, "LEFT", g.x, g.y)
    row:SetUnit(sp.unit)
    local s = { sig = plan.look, row = row, unit = sp.unit, g = g, slots = {}, roads = {} }
    for i, d in ipairs(list) do
        local fit = plan[i]
        local sign = { col = d.col, edge = d.edge, word = fit and fit[1], size = fit and fit[2], pw = plan.pw }
        local slot, road = DC.MakeSlot(row, "BiSSG" .. d.key, d.types and "HARMFUL|RAID_PLAYER_DISPELLABLE" or "HARMFUL", {
            candidateFilters = d.types and { includeDispelTypes = d.types } or { includeSpellIDs = d.ids },
            initializeFrame = FA.Placed(function(b) SG.Dress(b, sp, g, sign, SG.Level(bar, i)) end, g.px, "LEFT", row, 0, 0),
        }, s, d.key)
        s.slots[d.key] = slot
        s.roads[#s.roads + 1] = d.key .. " " .. tostring(road)
        if not slot then SG.refused = d.key .. " " .. tostring(road) end
    end
    if row.UpdateAllAuras then pcall(row.UpdateAllAuras, row) end
    SG.built = (SG.built or 0) + 1
    return s
end

--- MIND CONTROL: a friend you could attack. The client's own answer drives the word's alpha (a secret one goes straight
--- in). Never on a target's box or a pet.
function SG.PaintMC(sp)
    local m = sp.sgMC
    if not (on("mc") and sp.heal and sp.unit and not sp.pair and not (NS.FA and NS.FA.PairKind(sp.unit))
            and not tostring(sp.unit):find("pet", 1, true)) then
        if m then m:SetAlpha(0) end
        return
    end
    local g = SG.Geo(sp)
    if not m or m.of ~= g then
        local word, size, tw = SG.Fit(SG.MC, g.tx + g.room - SG.X, g.tall)
        word, size, tw = word or "MC", size or 6, tw or 10
        local pw = math.max(math.ceil(tw) + 4, g.tx + g.room - SG.X)       -- over the picture and the word under it
        if not m then
            m = CreateFrame("Frame", nil, sp.deckPlate or sp.heal)
            m:SetAllPoints(SG.Bar(sp))
            local l = SG.Level(SG.Bar(sp), 40)
            if l then m:SetFrameLevel(l) end
            m.word = SG.Word(m, sp, SG.X, g.y, word, size, pw, SG.COL.bad)
            m.text = m.word.text
            sp.sgMC = m
        else
            SG.SetWord(m.word, sp, SG.X, g.y, word, size, pw)
        end
        m.of = g
    end
    local ok, can = pcall(UnitCanAttack, "player", sp.unit)
    if not ok then m:SetAlpha(0) return end
    if secret(can) then
        if not (m.SetAlphaFromBoolean and pcall(m.SetAlphaFromBoolean, m, can, 1, 0)) then m:SetAlpha(0) end
    else
        m:SetAlpha(can == true and 1 or 0)
    end
end

--- A PRETEND SIGN on a box (the studio's pictures, the probe deck): the same dress, a picture and numbers of our own.
--- `key` as in SG.List ("cure", "noheal", "nocure", "reduce50", "past90%", "boss", "mc"); nil takes it away.
SG.PRETEND = {
    cure = { 132108, "9" }, noheal = { 136205, "4" }, nocure = { 136057, "18" }, reduce = { 132355, "7" },
    past = { 132297, "20" }, boss = { 135824, "14", "3" },
}
SG.SAMPLE = {
    cure = { "cure", {} }, noheal = { "bad", { "NO HEAL", "0%" } }, nocure = { "care", { "DON'T CURE", "NO CURE", "NO" } },
    reduce = { "care", { "-50%" } }, past = { "care", { "PAST 90%", "90%" } }, boss = { "boss", {} }, mc = { "bad", SG.MC },
}
function SG.Sample(sp, key)
    if sp.sgSample then sp.sgSample:Hide() sp.sgSample = nil end
    local kind = key and tostring(key):match("^%a+")
    local def = kind and SG.SAMPLE[kind]
    if not (def and sp.heal) then return nil end
    local g, bar = SG.Geo(sp), SG.Bar(sp)
    local b = CreateFrame("Frame", nil, sp.deckPlate or sp.heal)
    b:SetSize(g.px, g.px)
    b:SetPoint("LEFT", bar, "LEFT", g.x, g.y)
    sp.sgSample = b
    if kind == "mc" then
        local word, size, tw = SG.Fit(def[2], g.tx + g.room - SG.X, g.tall)
        local l = SG.Level(bar, 40)
        if l then b:SetFrameLevel(l) end
        b.word = SG.Word(b, sp, SG.X, g.y, word or "MC", size or 6, math.max((tw or 10) + 4, g.tx + g.room - SG.X), SG.COL.bad)
        return b
    end
    local word, size, tw = SG.Fit(def[2], g.room, g.tall)
    local col = SG.COL[def[1]]
    local out = SG.Dress(b, sp, g, { col = col, edge = col, word = word, size = size, pw = word and math.ceil(tw) + 4 }, SG.Level(bar, 39))
    local p = SG.PRETEND[kind]
    out.icon:SetTexture(p[1])
    if out.secs then out.secs:SetText(p[2]) end
    out.stacks:SetText(p[3] or "")
    b.word = out.word
    return b
end

function SG.Paint(sp, shown)
    if not sp then return end
    if not (shown and sp.unit) then
        live(sp.sg, false)
        if sp.sgMC then sp.sgMC:SetAlpha(0) end
        return
    end
    SG.Arm(sp)
    SG.PaintMC(sp)
end

--- The boxes build again at their next repaint (a cue switched, a line learned) - out of a fight.
function SG.Reset()
    if fight() then return false end
    SG.list, SG.plans = nil, {}
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        live(sp.sg, false)
        sp.sg, sp.sgs, sp.sgGeo = nil, nil, nil
    end
    return true
end

--- Every box on the deck asked again (a drag's end).
function SG.Refresh()
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        if sp.sg and sp.sg.live then SG.Arm(sp) end
        if sp.bd and sp.bd.live and NS.BD then NS.BD.Arm(sp) end
        if sp.cue then NS.RD.CueShow(sp, sp.cue.on) end
    end
end

--- `/bish dc`: what the boxes built, in two lines.
function SG.Status()
    local list, sig = SG.List()
    local n, one = 0, nil
    for _, sp in ipairs((NS.RD and NS.RD.spokes) or {}) do
        if sp.sg and sp.sg.live then
            n = n + 1
            one = one or sp
        end
    end
    local out = { ("debuff signs: %d kinds (%s) on %d boxes; refused: %s"):format(#list, sig or "", n, tostring(SG.refused or "nothing")) }
    if one then
        out[2] = ("  %s: picture %d px, word room %d, %s"):format(tostring(one.unit), one.sg.g.px, one.sg.g.room, table.concat(one.sg.roads, "; "))
    end
    return out
end

-- ride on the deck's repaints and sizes (HealPast.lua's road)
do
    local EN = NS.EN
    if EN and not EN.__sgWrapped then
        EN.__sgWrapped = true
        local paint, size = EN.Paint, EN.Size
        EN.Size = function(sp, ...)
            local r = size(sp, ...)
            if sp then
                sp.sgGeo = nil
                if sp.sg then sp.sg.of = nil end
            end
            return r
        end
        EN.Paint = function(sp, ...)
            local r, RD = paint(sp, ...), NS.RD
            SG.Paint(sp, r and not (RD and RD.Deck and not RD.Deck()))      -- (the deck's boxes only)
            return r
        end
    end
end
