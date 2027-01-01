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
                            - on the row, beside that button, the row turns blue with the seconds and the BUTTON is the picture
                            (Arn's screenshot, 27 Dec: the same skull stood twice in one box)
    (no word)      grey     a boss's debuff nobody can remove (BossDebuffs.lua)
  A BLUE EDGE ALWAYS MEANS "YOUR CURE TAKES IT OFF", whatever the word says (a curable -75%: amber word, blue edge).

  THE HOSE: the client shows a sign only while such an aura is on them, and draws its icon, its sweep, its seconds and its
  stacks. Nothing here reads an aura. Everything is made inside the client's own button (initializeFrame), on a frame of
  ours in it, at a level by urgency.

  THE NOTIFICATION ROW (27 Dec 2026, Arn: "i like life tap row used for notifications like hellfire uses that too and all
  those type of debuffs and save the health bar for other stuff"): where the resource bar stands under the health (SG.Row),
  every sign is on IT, and the whole row takes the sign's colour; the mana steps aside while it says something. Over it, always:
  the enemy's cast, your interrupt, your cure (RD.ROW_UP). Also there: Hellfire and Life Tap (Burn.lua) and what the boss does
  to the tank next (BossTimes.lua) - our own words go through SG.Note. `/bish signs` shows them all for a moment.

  THE ROOM (SG.Geo): on the row, the left part the cures leave free. With no row, the left 70% of the health at most, never the
  right side (the missing health shows there). A narrow box takes the shorter word, then none: the picture alone. Nothing takes
  a click: the box heals.

  UNTESTED LIVE: the seconds written by the client (SetDurationText), the id filters in a raid fight, the stacking.
]]
local _, NS = ...
NS = NS or {}
local SG = {}
NS.SG = SG

SG.FONT = "Fonts\\ARIALN.TTF"
SG.PX_MIN, SG.PX_MAX, SG.PX_SHARE = 8, 26, 0.36      -- the picture: never wider than this share of the box
SG.CLEAR = 0.70                                      -- signs end here; the rest of the health stays empty
SG.ROW_MIN = 10                                      -- on the row: a shorter word before smaller letters
SG.X, SG.GAP, SG.WORD_MAX, SG.WORD_MIN = 2, 3, 13, 8
SG.SECS_MIN = 15                                     -- a picture smaller than this has no room for its seconds
SG.STEP = 3                                          -- frame levels a sign takes: the picture and the word, the sweep, the letters
SG.COL = {
    bad  = { 1.00, 0.35, 0.31, 1 },
    care = { 1.00, 0.76, 0.30, 1 },
    cure = { 0.37, 0.69, 1.00, 1 },                  -- art
    boss = { 0.62, 0.62, 0.66, 1 },
    fire = { 1.00, 0.55, 0.15, 1 },                  -- art (BN.BAND's orange)
}
SG.PLATE = { 0.05, 0.06, 0.07, 0.92 }
SG.ROW_CLEAR, SG.WASH, SG.WASH_A = 0.64, 0.40, 1     -- on the row: the cures' end stays free; how strong the sign's colour fills it
SG.HELL, SG.NOTE, SG.TOP = 9, 10, 11                 -- the urgency of Hellfire, of our own words, of mind control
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

--- The notification row (the resource bar under the health), nil = this box has none.
function SG.Row(sp)
    local EN = NS.EN
    return EN and EN.HasFoot and EN.HasFoot(sp) and sp.foot or nil
end
function SG.Health(sp) return (sp.en and sp.en.bar) or sp.heal or sp.deckPlate end
function SG.Bar(sp) return SG.Row(sp) or SG.Health(sp) end

--- The picture and the word on this box: { px, x, y, tx, room, h }. Asked once per size of the box (EN.Size forgets it).
function SG.Geo(sp)
    if sp.sgGeo and sp.sgGeo.w == sp.deckW then return sp.sgGeo end
    local row = SG.Row(sp)
    if row then
        local w, h = row.rowW, row.rowH
        local px = math.floor(math.max(SG.PX_MIN, math.min(SG.PX_MAX, h, w * SG.PX_SHARE)))
        local g = { w = sp.deckW, h = h, px = px, x = 0, y = 0, tall = h, row = row, clear = math.floor(w * SG.ROW_CLEAR) }
        if sp.ru and sp.rowCut then g.clear = math.min(g.clear, math.floor(sp.rowCut)) end      -- (the cures' half of the row)
        g.tx = px + SG.GAP
        g.room = g.clear - g.tx
        if g.room < 10 then g.room = 0 end
        sp.sgGeo = g
        return g
    end
    local g = SG.HealthGeo(sp)
    sp.sgGeo = g
    return g
end

--- Where on the health a sign may stand (no row), and where the heal cue starts.
function SG.HealthGeo(sp)
    local bar, EN = SG.Health(sp), NS.EN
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
    g.clear = math.floor(w * SG.CLEAR)
    g.room = g.clear - g.tx
    if g.room < 10 then g.room = 0 end
    return g
end

--- The row came, went or changed its size: every sign of this box finds its place again.
function SG.Forget(sp)
    sp.sgGeo = nil
    if sp.sg then sp.sg.of = nil end
end

--- The heal cue's place on the health: { on, x, y, room }. The health's left end when the signs have a row of their own, else
--- beside the picture's place (nobody may ask whether one is up); nil = no sign can stand there, the middle is free.
function SG.CueSpot(sp)
    if SG.Row(sp) then
        local g = SG.HealthGeo(sp)
        return { on = SG.Health(sp), x = g.x, y = g.y, room = g.clear - g.x }
    end
    if not SG.On() then return nil end
    local g = SG.Geo(sp)
    return { on = SG.Bar(sp), x = g.tx, y = g.y, room = g.room }
end

--- The frame level of sign `i` (0 = the boss's), the most urgent on top: over the dead mark and the heal cue's word; on the row
--- just over the mana, their enemy (Whom.lua, +1 and +2) and a wasted heal's word (+3) and under the cast, the kick and the cures (RD.ROW_UP).
function SG.Level(bar, i)
    local l = bar.GetFrameLevel and num(bar:GetFrameLevel())
    return l and l + (bar.isRow and 4 or 8) + math.min(i, SG.TOP) * SG.STEP or nil
end

--- The row in a sign's colour, dark enough to read a word on.
function SG.Wash(host, g, col)
    if not g.row then return nil end
    local t = host:CreateTexture(nil, "BACKGROUND", nil, -8)
    t:SetAllPoints(g.row)
    t:SetColorTexture(col[1] * SG.WASH, col[2] * SG.WASH, col[3] * SG.WASH, SG.WASH_A)
    return t
end

--- The letters' colour: white on the row, which has the sign's colour itself (his screenshots, 27 Dec: red on red was dull); the
--- sign's own on its dark plate over the health.
function SG.Ink(g, col) if g.row then return { 1, 1, 1 } end return col end     -- art

--- LETTERS ON THE ROW HAVE NO OUTLINE (his screenshots, 27 Dec: "i know the words are small but they look smudgy"): at this size
--- the black round a letter runs into the letter. The row is one solid colour: a shadow is enough. On a picture or over
--- the health they keep the outline.
function SG.Letters(fs, size, row)
    fs:SetFont(SG.FONT, size, row and "" or "OUTLINE")
    if fs.SetShadowOffset then
        fs:SetShadowOffset(row and 1 or 0, row and -1 or 0)
        fs:SetShadowColor(0, 0, 0, row and 0.8 or 0)
    end
end

--- The longest of `words` that fits `room` px in letters worth reading: word, size, width (nil: none fits).
function SG.Fit(words, room, tall, row)
    local RD = NS.RD
    if not (words and words[1] and room > 0 and RD and RD.FitLetters) then return nil end
    local fs = SG.ruler
    if not fs then
        fs = CreateFrame("Frame"):CreateFontString(nil, "OVERLAY")
        SG.ruler = fs
    end
    local top = math.max(6, math.min(SG.WORD_MAX, row and tall - 4 or math.floor(tall * 0.7)))
    local flags, least = row and "" or "OUTLINE", row and SG.ROW_MIN or SG.WORD_MIN
    fs:SetFont(SG.FONT, top, flags)
    for i, word in ipairs(words) do
        fs:SetText(word)
        local size, fits = RD.FitLetters(fs, SG.FONT, top, i == #words and 6 or math.min(top, least), room - 4, flags)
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
    SG.Letters(w.text, size, SG.Row(sp) ~= nil)
    w.text:SetText(word)
end

--- Do your cure buttons all stand on this box's row? Then a debuff they take off needs no picture of its own.
function SG.CureShown(sp)
    if not SG.Row(sp) then return false end
    local n = 0
    for _, c in ipairs(sp.cures or {}) do
        if c.box:GetAttribute("spell") then
            if not c.placed then return false end
            n = n + 1
        end
    end
    return n > 0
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
    out.wash = SG.Wash(hold, g, sign.edge)
    if sign.bare then
        local top = CreateFrame("Frame", nil, hold)
        top:SetAllPoints(hold)
        if lvl then top:SetFrameLevel(lvl + 2) end
        out.secs, out.stacks = top:CreateFontString(nil, "OVERLAY"), top:CreateFontString(nil, "OVERLAY")
        SG.Letters(out.secs, math.min(13, g.h - 4), true)
        out.secs:SetPoint("LEFT", hold, "LEFT", 3, 0)
        SG.Letters(out.stacks, 9, true)
        out.stacks:SetPoint("BOTTOMLEFT", out.secs, "BOTTOMRIGHT", 2, 0)
        hand("SetDurationText", out.secs, {})
        hand("SetApplicationCount", out.stacks)
        button.sg = out
        return out
    end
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
    -- the seconds on the row, big: in the word's place, or right of it. No room for that: the shade over the picture tells it
    local after = g.row and sign.word and sign.pw + 2 or 0
    local beside = g.row and g.room - after >= math.max(SG.SECS_MIN, 1.3 * math.min(13, g.h - 4))
    if beside or not g.row and g.px >= SG.SECS_MIN then
        out.secs = top:CreateFontString(nil, "OVERLAY")
        SG.Letters(out.secs, beside and math.min(13, g.h - 4) or small, beside)
        if beside then out.secs:SetPoint("LEFT", hold, "RIGHT", SG.GAP + after, 0) else out.secs:SetPoint("TOPLEFT", hold, "TOPLEFT", 1, -1) end
        hand("SetDurationText", out.secs, {})
    end
    if sign.word then
        out.word = SG.Word(hold, sp, g.tx, g.y, sign.word, sign.size, sign.pw, SG.Ink(g, sign.col))
        if g.row then out.word.plate:SetAlpha(0) end                -- (the whole row is its plate)
    end
    button.sg = out
    return out
end

--- The words of `list` measured for a box: { [i] = { word, size } }, the one plate width, and `look` = what it all comes
--- to in one line. Boxes with the same look share a build, however wide they are (measured once per room and height).
SG.plans = {}
function SG.Plan(list, lsig, g)
    local key = table.concat({ lsig, g.px, g.x, g.y, g.room, g.tall, g.row and "row" or "" }, "|")
    local p = SG.plans[key]
    if p then return p end
    p = { pw = 0 }
    local look = { lsig, g.px, g.x, g.y, g.row and "row" .. (g.room >= SG.SECS_MIN and 1 or 0) or "" }
    for i, s in ipairs(list) do
        local word, size, tw = SG.Fit(s.words, g.room, g.tall, g.row)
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
        local bare = SG.CureShown(sp)
        local sig = plan.look .. (bare and "|bare" or "")
        if s and s.sig == sig then
            s.of = list
        elseif not (s and (fight() or SG.Dragging())) then
            live(s, false)
            sp.sgs = sp.sgs or {}
            s = sp.sgs[sig] or SG.Build(sp, g, list, plan, bare)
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

function SG.Build(sp, g, list, plan, bare)
    local FA, DC, bar = NS.FA, NS.DC, SG.Bar(sp)
    local okR, row = pcall(CreateFrame, "AuraContainer", nil, sp.deckPlate or sp.heal, "CustomAuraContainerTemplate")
    if not (okR and row) then return nil end
    row:SetSize(g.px, g.px)
    row:SetPoint("LEFT", bar, "LEFT", g.x, g.y)
    row:SetUnit(sp.unit)
    local s = { sig = plan.look .. (bare and "|bare" or ""), row = row, unit = sp.unit, g = g, slots = {}, roads = {} }
    for i, d in ipairs(list) do
        local fit = plan[i]
        local sign = { col = d.col, edge = d.edge, word = fit and fit[1], size = fit and fit[2], pw = plan.pw, bare = bare and d.key == "cure" or nil }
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
        local word, size, tw = SG.Fit(SG.MC, g.clear - SG.X, g.tall, g.row)
        word, size, tw = word or "MC", size or 6, tw or 10
        local pw = math.max(math.ceil(tw) + 4, g.clear - SG.X)             -- over the picture and the word under it
        if not m then
            m = CreateFrame("Frame", nil, sp.deckPlate or sp.heal)
            m.word = SG.Word(m, sp, SG.X, g.y, word, size, pw, SG.COL.bad)
            m.text = m.word.text
            sp.sgMC = m
        else
            SG.SetWord(m.word, sp, SG.X, g.y, word, size, pw)
        end
        local ink = SG.Ink(g, SG.COL.bad)
        m.text:SetTextColor(ink[1], ink[2], ink[3], 1)
        m:ClearAllPoints()
        m:SetAllPoints(SG.Bar(sp))
        local l = SG.Level(SG.Bar(sp), SG.TOP)
        if l then m:SetFrameLevel(l) end
        m.wash = m.wash or SG.Wash(m, g, SG.COL.bad)
        if m.wash then m.wash:SetShown(g.row ~= nil) end
        m.word.plate:SetAlpha(g.row and 0 or 1)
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

--- OUR OWN WORD ON THE ROW (what no aura says: Life Tap, the boss's next hit). `d` = { icon, words, col, count } - the longest
--- of `words` that fits, "#" in it = the number `n`; too narrow for any, the number stands on the picture. The same `d` again
--- with another `n` writes one text and nothing else. `d` nil takes it away.
function SG.Note(sp, key, d, n)
    local all = sp and sp.sgNotes
    local m = all and all[key]
    if not d then
        if m then m:Hide() end
        return nil
    end
    local g = SG.Geo(sp)
    if not m then
        m = CreateFrame("Frame", nil, sp.deckPlate or sp.heal)
        m.edge = m:CreateTexture(nil, "BACKGROUND")
        m.icon = m:CreateTexture(nil, "ARTWORK")
        m.icon:SetPoint("TOPLEFT", m.edge, "TOPLEFT", 1, -1)
        m.icon:SetPoint("BOTTOMRIGHT", m.edge, "BOTTOMRIGHT", -1, 1)
        m.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        m.plate = m:CreateTexture(nil, "BACKGROUND")
        m.plate:SetColorTexture(SG.PLATE[1], SG.PLATE[2], SG.PLATE[3], SG.PLATE[4])
        m.text = m:CreateFontString(nil, "OVERLAY")
        if m.text.SetWordWrap then m.text:SetWordWrap(false) end
        sp.sgNotes = all or {}
        sp.sgNotes[key] = m
    end
    if m.of ~= g or m.d ~= d then
        local bar = SG.Bar(sp)
        m.of, m.d = g, d
        m:ClearAllPoints()
        m:SetAllPoints(bar)
        local l = SG.Level(bar, SG.NOTE)
        if l then m:SetFrameLevel(l) end
        local pic = not (g.row and d.lit)                        -- (Life Tap lights the mana bar itself: no picture there)
        local x, room = pic and g.tx or g.x + 3, pic and g.room or g.clear - g.x - 3
        local try, back = {}, {}
        for i, w in ipairs(d.words) do try[i] = w:gsub("#", "8") back[try[i]] = w end
        local word, size, tw = SG.Fit(try, room, g.tall, g.row)
        m.word = word and back[word] or (d.count and "#") or nil
        m.edge:ClearAllPoints()
        m.edge:SetPoint("LEFT", bar, "LEFT", g.x, g.y)
        m.edge:SetSize(g.px, g.px)
        m.edge:SetColorTexture(d.col[1], d.col[2], d.col[3], 1)
        m.edge:SetShown(pic)
        m.icon:SetShown(pic)
        if pic then m.icon:SetTexture(d.icon) end
        SG.Letters(m.text, size or math.max(8, math.min(12, g.px - 3)), g.row and word)
        local ink = SG.Ink(g, d.col)
        m.text:SetTextColor(ink[1], ink[2], ink[3], 1)
        m.text:ClearAllPoints()
        if word then m.text:SetPoint("LEFT", bar, "LEFT", x, g.y) else m.text:SetPoint("CENTER", m.edge, "CENTER", 0, 0) end
        m.plate:ClearAllPoints()
        m.plate:SetPoint("LEFT", bar, "LEFT", x - 1, g.y)
        m.plate:SetSize(math.ceil(tw or 1) + 4, (size or 8) + 4)
        m.plate:SetShown(word ~= nil and not g.row)
        if m.wash then m.wash:Hide() end
        m.wash = nil
        if g.row and not d.lit then
            m.washes = m.washes or {}
            m.wash = m.washes[d] or SG.Wash(m, g, d.col)
            m.washes[d] = m.wash
            m.wash:Show()
        end
        m.n = nil
        if not m.word then m.text:SetText("") end
    end
    if m.word and m.n ~= (n or "") then
        m.n = n or ""
        m.text:SetText((m.word:gsub("#", tostring(m.n))))
    end
    m:Show()
    return m
end

--- A PRETEND SIGN on a box (the studio's pictures, the probe deck): the same dress, a picture and numbers of our own.
--- `key` as in SG.List ("cure", "noheal", "nocure", "reduce50", "past90%", "boss", "mc"); nil takes it away.
SG.PRETEND = {
    cure = { 132108, "9" }, noheal = { 136205, "4" }, nocure = { 136057, "18" }, reduce = { 132355, "7" },
    past = { 132297, "20" }, boss = { 135824, "14", "3" }, hell = { 135818, "9" },
}
SG.SAMPLE = {
    cure = { "cure", {} }, noheal = { "bad", { "NO HEAL", "0%" } }, nocure = { "care", { "DON'T CURE", "NO CURE", "NO" } },
    reduce = { "care", { "-50%" } }, past = { "care", { "PAST 90%", "90%" } }, boss = { "boss", {} }, mc = { "bad", SG.MC },
    hell = { "fire", { "FIRE" } },
}
function SG.Pretended(b, out, p)
    if out.secs then out.secs:SetText(p[2]) end
    out.stacks:SetText(p[3] or "")
    b.word = out.word
    return b
end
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
        local word, size, tw = SG.Fit(def[2], g.clear - SG.X, g.tall, g.row)
        local l = SG.Level(bar, SG.TOP)
        if l then b:SetFrameLevel(l) end
        SG.Wash(b, g, SG.COL.bad)
        b.word = SG.Word(b, sp, SG.X, g.y, word or "MC", size or 6, math.max((tw or 10) + 4, g.clear - SG.X), SG.Ink(g, SG.COL.bad))
        if g.row then b.word.plate:SetAlpha(0) end
        return b
    end
    local word, size, tw = SG.Fit(def[2], g.room, g.tall, g.row)
    local col = SG.COL[def[1]]
    local bare = kind == "cure" and SG.CureShown(sp) or nil
    local out = SG.Dress(b, sp, g, { col = col, edge = col, word = word, size = size, pw = word and math.ceil(tw) + 4, bare = bare }, SG.Level(bar, SG.NOTE))
    local p = SG.PRETEND[kind]
    if out.icon then out.icon:SetTexture(p[1]) end
    if bare then                                                         -- the lit button, made up too
        local c, t = sp.cures[1], nil
        b.lit = CreateFrame("Frame", nil, b)
        local side = sp.slot and sp.slot.pc or g.px                       -- as big as the real one (Radar.lua, armCures)
        b.lit:SetSize(side, side)
        b.lit:SetPoint("CENTER", c.box, "CENTER", 0, 0)
        b.lit:SetFrameLevel(sp.heal:GetFrameLevel() + NS.RD.ROW_UP + 2)
        if sp.ru and c.want then NS.RU.CureLike(b.lit, c) return SG.Pretended(b, out, p) end
        b.lit.icon = b.lit:CreateTexture(nil, "OVERLAY")
        b.lit.icon:SetAllPoints(b.lit)
        b.lit.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        pcall(function() t = C_Spell.GetSpellTexture(c.cure) end)
        b.lit.icon:SetTexture(t or p[1])
    end
    return SG.Pretended(b, out, p)
end

function SG.Paint(sp, shown)
    if not sp then return end
    if not (shown and sp.unit) then
        live(sp.sg, false)
        if sp.sgMC then sp.sgMC:SetAlpha(0) end
        for _, m in pairs(sp.sgNotes or {}) do m:Hide() end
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

--- `/bish signs`: every sign, made up, on the boxes you have, a new one on each box every SG.SHOW_EVERY s; once round, then
--- away. Out of a fight only (and a pull ends it).
SG.SHOW = { "cure", "hell", "tap", "hit", "boss", "nocure", "mc", "res" }
SG.SHOW_EVERY = 2.5
SG.HIT = { icon = 132155, words = { "SLASH #", "#" }, col = { 1.00, 0.35, 0.31 }, count = true }      -- art
function SG.Pretend(sp, key)
    local EN, BN = NS.EN, NS.BN
    SG.Sample(sp, SG.SAMPLE[key] and key or nil)
    SG.Note(sp, "tap", key == "tap" and BN.TAP_NOTE or nil)
    EN.FootLight(sp, key == "tap")
    SG.Note(sp, "boss", key == "hit" and SG.HIT or nil, 2)
    local had = sp.pretend
    sp.pretend = key == "res" and { "DEAD", true } or nil
    if had or sp.pretend then EN.PaintStatus(sp) end
end
function SG.Show()
    local RD, boxes = NS.RD, {}
    if SG.showing then SG.ShowEnd() return 0 end
    if fight() or not (RD and RD.Deck and RD.Deck() and C_Timer and C_Timer.NewTicker) then return nil end
    for _, sp in ipairs(RD.spokes or {}) do
        if sp.unit and sp.en and sp.deckPlate and sp.deckPlate:IsShown() and not (NS.FA and NS.FA.PairKind(sp.unit)) then boxes[#boxes + 1] = sp end
    end
    if #boxes == 0 then return nil end
    local step = 0
    local function turn()
        if step >= #SG.SHOW or fight() then SG.ShowEnd() return end
        for i, sp in ipairs(boxes) do SG.Pretend(sp, SG.SHOW[(i - 1 + step) % #SG.SHOW + 1]) end
        step = step + 1
    end
    SG.showing = { boxes = boxes, ticker = C_Timer.NewTicker(SG.SHOW_EVERY, turn) }
    turn()
    return #boxes
end
function SG.ShowEnd()
    local s = SG.showing
    if not s then return end
    SG.showing = nil
    s.ticker:Cancel()
    for _, sp in ipairs(s.boxes) do SG.Pretend(sp, nil) end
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
