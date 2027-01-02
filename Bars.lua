--[[
  BiSHealing / Forever :: Bars.lua - THE MINI ACTION BARS (27 Dec 2026), on the ruler's pixels (Ruler.lua).

  Arn, 27 Dec: "those are the mini action bars lets call them", "lets rethink the mini actions bars and add our smartness to
  them". Their pick of the sketches: BY JOB. Every button under the people - the tools, the trinkets, the totems, the class
  buttons and the big cooldowns - is the same square, in the group of what it is FOR:

      MANA     Water Shield, Mana Tide, Mana Spring, the potion, the drink, a trinket that gives mana
      SAVE     Grounding, the other trinkets, the res, your big cooldowns
      YOU      your other shield, your food, the buffs you hand out
      TOTEMS   two, then call / bring / recall, then two, in the order you like (air, water, earth, fire)

  THREE LOOKS, no boxes round nothing: BRIGHT = a click does something now; DARK = it would do nothing (seconds on it while it
  cools); a RED EDGE inside it = press it now. The buttons themselves are the old ones (Radar.lua, ClassRow.lua): what they
  cast, when they light and what Shift does is theirs. This file only says where they stand and how dark is dark.

  JUSTIFIED TO THE BOXES (28 Dec 2026, Arn: "the mini actions bars are leaving a bunch of empty space, its bigger than my healin
  frame now", then "our rule should be we justify spacing to how big the healing bar thing, but still sepereate stuff like totems
  should still be on its own row, water air the triple summon bring recall earth fire"): every row begins and ends where the
  boxes do and the room left goes between its groups; the totems have a row of their own in his order, three consumes or more
  theirs. The switch "Words under the buttons" gives each group its word and its room instead.

  A TOTEM LOOKS LIKE A TRINKET (28 Dec 2026, Arn: "totems dropped, should fill out the size depending on how big the frames are, and
  look like the trinkers, i click a totem it shows the timer till it expire the name is the cool down bar"): its picture and its
  name, the four of them sharing all the room of their row; while one stands, the place of its name is a bar that runs out, with
  the time on it. No room for a name = a plain square with the line under it. "people should be able to arrange what order they
  want their totems ... i want air totem first": RU.TotemOrder, the row under "Totem timers".
]]
local ADDON, NS = ...
NS = NS or {}
local RU, RD, CR = NS.RU, NS.RD, NS.CR
if not (RU and RD) then return end

RU.BTN, RU.BGAP, RU.KIND = 22, 2, 10               -- at 100%: a button, between two, between two groups
RU.REST = 0.35                                     -- how much of a dark button's picture is seen
RU.SECS = { 1, 0.824, 0.478 }                      -- art (the seconds on a cooling button)
RU.TIGHT = { least = 20, most = 26, wide = 34, kind = 6 }        -- the block: the smallest and biggest button (the biggest on a very wide deck), the least between two groups
RU.FEW_EATS = 2                                                  -- so few consumes stand in the first row, more get a row of their own
RU.TOTEM_ORDER = { 4, 3, 2, 1 }                                    -- the game's totem places: air, water | call bring recall | earth, fire (his order)
RU.TOTEM_WORD = { "FIRE", "EARTH", "WATER", "AIR" }
RU.MANA_SHIELD = "Water Shield"                                    -- (his: "its also a mana button so it should be with the mana stuff")
RU.JOBS = {
    { key = "mana", word = "MANA", tools = { "shield", "tide", "reserve", "potion", "fuel" } },
    { key = "save", word = "SAVE", tools = { "chaff", "trink1", "trink2", "res" }, timers = true },
    { key = "you", word = "YOU", tools = { "shield", "rations" }, buffs = true },
    { key = "give", word = "GIVE", gives = true },
    { key = "totems", word = "TOTEMS", totems = true, line = true },      -- (a row of its own)
    { key = "eats", word = "CONSUMES", eats = true, line = true },     -- (a line of its own under the others: Eats.lua)
}
RU.TOOL_KEYS = { "tide", "reserve", "potion", "fuel", "chaff", "trink1", "trink2", "res", "shield", "rations" }

local function combat() return InCombatLockdown and InCombatLockdown() and true or false end

-- the switch for the words, beside the tools' own
local at
for i, s in ipairs(RD.SW) do if s.key == "timers" then at = i end end
table.insert(RD.SW, (at or #RD.SW) + 1, { key = "barwords", group = "LAYOUT", name = "Words under the buttons", layout = true, off = true,
    tip = "Off: the mini action bars are one tight block, as wide as the boxes. On: MANA, SAVE, YOU, GIVE, TOTEMS under their own buttons, with room between (the words leave when a fight starts)." })
table.insert(RD.SW, (at or #RD.SW) + 2, { key = "saywhy", group = "LOOK", name = "Say why a button is lit", layout = true,
    tip = "Point at a button that lights up: one line says why, like \"you do not have Water Shield\"." })
table.insert(RD.SW, (at or #RD.SW) + 3, { key = "trinkfill", group = "LAYOUT", name = "Trinkets fill the row", layout = true,
    tip = "On: your two trinkets grow into the empty room beside them, all of it takes the click. Off: as long as their name, in the middle, each in a thin box." })
table.insert(RD.SW, (at or #RD.SW) + 4, { key = "trinknames", group = "LAYOUT", name = "Names in the trinket menu", layout = true,
    tip = "Hold Shift over a trinket. On: each one with its name and its time. Off: a small block of pictures." })
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.barwords = true

local function kept()
    local d = NS.DB and NS.DB()
    if type(d) ~= "table" then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    d.radar.bars = type(d.radar.bars) == "table" and d.radar.bars or {}
    return d.radar.bars, d.radar
end

-- ------------------------------------------------------------------ the totems' order

--- The four places from left to right, yours or ours: { slot, slot, slot, slot }. Anything odd in the save = ours.
function RU.TotemOrder()
    local own, seen, n = kept().totems, {}, 0
    if type(own) == "table" then
        for i = 1, 4 do
            local s = own[i]
            if type(s) == "number" and RU.TOTEM_WORD[s] and not seen[s] then seen[s] = true n = n + 1 end
        end
    end
    local out = {}
    for i = 1, 4 do out[i] = n == 4 and own[i] or RU.TOTEM_ORDER[i] end
    return out
end
--- That totem one place to the left; the first one goes to the end. Kept; the deck is laid out again out of a fight.
function RU.MoveTotem(slot)
    local o, at = RU.TotemOrder(), nil
    for i = 1, 4 do if o[i] == slot then at = i end end
    if not at then return nil end
    table.remove(o, at)
    table.insert(o, at == 1 and 4 or at - 1, slot)
    kept().totems = o
    if RD.Active() and not combat() then RD.Arm() else RD.pending = true end
    return o
end
RD.SW_AFTER = RD.SW_AFTER or {}
RD.SW_AFTER.timers = function(p, y, font)
    local h, w = RD.SW_ROW_H or 18, (RD.SW_W or 200) - 8
    local row = CreateFrame("Frame", nil, p)
    row:SetPoint("TOPLEFT", p, "TOPLEFT", 4, y)
    row:SetSize(w, h)
    row.b = {}
    function row:Paint()
        local o = RU.TotemOrder()
        for i, b in ipairs(self.b) do b.slot = o[i] b.text:SetText(RU.TOTEM_WORD[o[i]]) end
    end
    local each = math.floor((w - 24) / 4)
    for i = 1, 4 do
        local b = CreateFrame("Button", nil, row)
        b:SetPoint("LEFT", row, "LEFT", 24 + (i - 1) * each, 0)
        b:SetSize(each - 2, h)
        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetAllPoints(b)
        b.hl:SetColorTexture(1, 1, 1, 0.14)
        b.text = b:CreateFontString(nil, "OVERLAY")
        b.text:SetFont(font, 10, "")
        b.text:SetTextColor(1, 1, 1, 1)
        b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
        b:SetScript("OnClick", function(self) RU.MoveTotem(self.slot) row:Paint() end)
        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("THE TOTEMS' ORDER")
            GameTooltip:AddLine("Click one: it moves one place to the left, the first one goes to the end. CALL, BRING and RECALL stay in the middle.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        row.b[i] = b
    end
    row:Paint()
    p.totemRow = row
    return y - h, row
end

-- ------------------------------------------------------------------ which buttons

--- Does this tool have a place? Something you know or carry; a potion, drink or food you ran out of keeps its place (dark),
--- so the buttons beside it stay where your hand knows them.
function RU.HasTool(key)
    local b = RD[key]
    if not b then return false end
    if b.trinket then return not b.absent end
    if key == "shield" then return b.shieldName ~= nil end
    if key == "res" then return (NS.FM and NS.FM.ResSpell and NS.FM.ResSpell() or b.spell) ~= nil end
    if key == "potion" or key == "fuel" or key == "rations" then
        local seen = kept()
        seen.icon = type(seen.icon) == "table" and seen.icon or {}
        if b.item and b.iconTex then seen.icon[key] = b.iconTex end
        return b.item ~= nil or seen.icon[key] ~= nil
    end
    return b.macro ~= nil
end

--- The buttons now, by job: { { job, items = { { b, kind }, ... } }, ... } - only the jobs that have one - and one line that
--- says which they are (a new one = the deck is laid out again).
function RU.Buttons()
    local out, sig = {}, {}
    local function word(b) return b.trinket and ":" .. RU.TrinketSays(b) .. (b.use and "" or "-") or "" end      -- (another trinket on: another width)
    local tools, totems, timers = RD.Sw("tools"), RD.Sw("totems"), RD.Sw("timers")
    local boxes = {}
    if CR and RD.Sw("ctimers") then
        local L, R = CR.Timers()
        for _, s in ipairs(L) do boxes[#boxes + 1] = s end
        for _, s in ipairs(R) do boxes[#boxes + 1] = s end
    end
    for _, job in ipairs(RU.JOBS) do
        local items = {}
        local function add(b, kind, name) items[#items + 1] = { b = b, kind = kind } sig[#sig + 1] = name end
        if tools and job.tools then
            for _, k in ipairs(job.tools) do
                local b = RD[k]
                local other = k == "shield" and (b.shieldName == RU.MANA_SHIELD) ~= (job.key == "mana")
                if k == "shield" and NS.TP and NS.TP.Takes(b.shieldName) then other = true end      -- (its button is on top: TopRow.lua)
                if k == "shield" and CR and RD.Sw("cbtns") and CR.Holds(b.shieldName) then other = true end      -- (or among the buffs, ClassRow.lua)
                if RU.HasTool(k) and not (b.trinket and b.mana) and not other then add(b, "tool", k .. word(b)) end
            end
        end
        if tools and job.key == "mana" then                 -- a trinket whose use gives mana is mana
            for _, k in ipairs({ "trink1", "trink2" }) do
                if RU.HasTool(k) and RD[k].mana then add(RD[k], "tool", k .. "m" .. word(RD[k])) end
            end
        end
        if job.timers then for _, s in ipairs(boxes) do add(CR.Box(s), "timer", s.name) end end
        if job.buffs and CR and RD.Sw("cbtns") then
            for _, def in ipairs(CR.Buttons()) do
                local b = CR.Button(def.key)
                b.def = def
                add(b, "buff", def.key)
            end
        end
        if job.gives and NS.GF and CR then
            for _, def in ipairs(NS.GF.Buttons()) do
                local b = CR.Button(def.key)
                b.def = def
                add(b, "give", def.key)
            end
        end
        if job.eats and NS.EA then for _, b in ipairs(NS.EA.Buttons()) do add(b, "eat", b.eat.key) end end
        if job.totems then
            local any
            for _, b in ipairs(RD.TOTEMS or {}) do
                if b.macro then any = true end
            end
            local function clocks(part)
                if not (any and timers) then return end
                for _, slot in ipairs(part) do
                    for k = 1, #RD.TOTEM_TIMERS do
                        local t = RD.TotemTimer(k)
                        if t.slot == slot then add(t, "totem", "t" .. k) items[#items].part, items[#items].flex = part, true end
                    end
                end
            end
            local o = RU.TotemOrder()
            clocks({ o[1], o[2] })
            for _, b in ipairs(RD.TOTEMS or {}) do if totems and b.macro then add(b, "tool", b.kind) end end
            clocks({ o[3], o[4] })
        end
        if #items > 0 then out[#out + 1] = { job = job, items = items } end
    end
    return out, table.concat(sig, " ")
end

-- ------------------------------------------------------------------ how a button looks

--- The seconds on a cooling button: the client's own number, in our letters; a global cooldown gets none.
function RU.Seconds(cd, M, dark)
    if not cd then return end
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
    if cd.SetMinimumCountdownDuration then pcall(cd.SetMinimumCountdownDuration, cd, 2500) end
    if cd.SetCountdownAbbrevThreshold then pcall(cd.SetCountdownAbbrevThreshold, cd, 90) end    -- "2m", then plain seconds
    if dark then
        if cd.SetSwipeTexture then pcall(cd.SetSwipeTexture, cd, RD.WHITE) end
        if cd.SetSwipeColor then pcall(cd.SetSwipeColor, cd, RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], 0.6) end
        if cd.SetDrawSwipe then cd:SetDrawSwipe(true) end
    end
    if not cd.GetRegions then return end
    for _, r in ipairs({ cd:GetRegions() }) do
        if r and r.GetObjectType and r:GetObjectType() == "FontString" then
            if r.SetFont then pcall(r.SetFont, r, RU.FONT, M.name * M.u, "") end
            if r.SetTextColor then pcall(r.SetTextColor, r, RU.SECS[1], RU.SECS[2], RU.SECS[3], 1) end
            if r.ClearAllPoints and r.SetPoint then
                pcall(r.ClearAllPoints, r)
                pcall(r.SetPoint, r, "CENTER", cd, "CENTER", 0, 0)
            end
        end
    end
end

--- A TRINKET YOU CAN CLICK CARRIES ITS FIRST WORD (28 Dec 2026, Arn: "trinkers also need their old longer space with the first word of the trinket so people know what they
--- are clicking when they click it, that name changes to the cool down times"). `b.more` = the screen pixels right of its picture.
--- BOTH THE SAME WIDTH, one without a Use too (28 Dec 2026, Arn: "even if a trinket does not have a use effect keep them the same longer size to keep them centererd"): its
--- word is quieter, its picture lit like the other's (Arn, 26 Nov: "always show trinket icon lit"). An empty place says so.
function RU.TrinketSays(b) return b.wordPlain or "Empty" end
function RU.TrinketRoom(b, M, w)
    local most
    for key in pairs(RD.TRINKET_SLOTS) do
        local wide = RD[key] and not RD[key].absent and RU.TrinketNeeds(RD[key], M, w)
        if wide and wide > (most or 0) then most = wide end
    end
    return b.word and most or nil
end
--- What one's own word asks for.
function RU.TrinketNeeds(b, M, w)
    if not b.word then return nil end
    RU.Letters(b.word, M, M.name)
    b.word:SetWidth(0)
    b.word:SetText(RU.TrinketSays(b))
    local ok, wide = pcall(b.word.GetStringWidth, b.word)
    wide = ok and type(wide) == "number" and math.ceil(wide * M.k) or 0
    return math.max(math.floor(M.name * 2.4), math.min(wide + 8, M.name * 6, math.floor(w / 3)))      -- (room for "4:59"; a very long word is cut)
end
--- The dark place right of its picture, `b.more` wide: part of the click.
local function side(b, M)
    local more, on = b.more or 0, b.more ~= nil
    if b.SetHitRectInsets and not combat() then b:SetHitRectInsets(0, -more * M.u, 0, 0) end               -- (the word is the button too)
    if on and not b.wordGround then
        b.wordGround = b:CreateTexture(nil, "BACKGROUND")
        RU.Fill(b.wordGround, RU.GROUND)
    end
    if b.wordGround then
        b.wordGround:SetShown(on)
        b.wordGround:ClearAllPoints()
        b.wordGround:SetPoint("TOPLEFT", b, "TOPRIGHT", 0, 0)
        b.wordGround:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", more * M.u, 0)
    end
    return more, on
end
--- THE BOX THAT SAYS HOW FAR THE CLICK GOES (29 Dec 2026, Arn: "or put a box around so i know whats clickable"): only while they do not fill the row.
local function rim(b, M, on)
    on = on and not RD.Sw("trinkfill")
    if not (b.wordRim or on) then return end
    if not b.wordRim then
        b.wordRim = {}
        for i = 1, 4 do b.wordRim[i] = b:CreateTexture(nil, "OVERLAY") RU.Fill(b.wordRim[i], RU.SOFT) b.wordRim[i]:SetAlpha(0.55) end
    end
    local right = (b.more or 0) * M.u
    for i, t in ipairs(b.wordRim) do
        t:SetShown(on)
        t:ClearAllPoints()
        if i <= 2 then
            local y = i == 1 and "TOP" or "BOTTOM"
            t:SetPoint(y .. "LEFT", b, y .. "LEFT", 0, 0) t:SetPoint(y .. "RIGHT", b, y .. "RIGHT", right, 0) t:SetHeight(M.u)
        else
            local x, by = i == 3 and "LEFT" or "RIGHT", i == 3 and 0 or right
            t:SetPoint("TOP" .. x, b, "TOP" .. x, by, 0) t:SetPoint("BOTTOM" .. x, b, "BOTTOM" .. x, by, 0) t:SetWidth(M.u)
        end
    end
end
function RU.DressTrinket(b, M)
    local more, on = side(b, M)
    rim(b, M, on)
    if b.pink then                                                                                         -- (no box; a queued trinket's picture hangs on it)
        for _, t in ipairs(b.pink.edges or {}) do t:Hide() end
        b.pink:ClearAllPoints()
        b.pink:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
        b.pink:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", more * M.u, 0)
    end
    for _, x in pairs({ b.word or false, b.num or false }) do if x then x:SetAlpha(on and 1 or 0) end end
    if not on then return end
    RU.Letters(b.word, M, M.name)
    local ink = b.use and RU.INK or RU.SOFT
    b.word:SetTextColor(ink[1], ink[2], ink[3], 1)
    if b.word.SetWordWrap then b.word:SetWordWrap(false) end
    b.word:SetText(RU.TrinketSays(b))
    b.word:SetWidth((more - 6) * M.u)
    b.word:ClearAllPoints()
    b.word:SetPoint("LEFT", b, "RIGHT", 4 * M.u, 0)
    b.word:SetJustifyH("LEFT")
    if b.num then
        b.num:ClearAllPoints()
        b.num:SetPoint("TOPLEFT", b, "TOPRIGHT", 0, 0)
        b.num:SetSize(more * M.u, b:GetHeight())
        RU.Seconds(b.num, M)
        if b.num.SetCountdownAbbrevThreshold then pcall(b.num.SetCountdownAbbrevThreshold, b.num, RD.TRINK_FULL) end      -- ("4:59": there is room)
        if b.cd and b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(b.cooling and true or false) end         -- (one time, not two)
    end
end
--- Back to the chip of the old deck (its place and size: RD.SizeChip).
function RU.UndressTrinket(b)
    b.more = nil
    if b.wordGround then b.wordGround:Hide() end
    for _, t in ipairs(b.wordRim or {}) do t:Hide() end
    for _, t in ipairs(b.pink and b.pink.edges or {}) do t:Show() end
    if b.num then
        b.num:SetAlpha(1)
        b.num:ClearAllPoints()
        b.num:SetPoint("TOPLEFT", b, "TOPRIGHT", 1, 0)
    end
    if not b.word then return end
    b.word:SetAlpha(1)
    b.word:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", RD.TRINK_FONT, "")
    b.word:SetWidth(0)
    b.word:ClearAllPoints()
    b.word:SetPoint("LEFT", b, "RIGHT", 3, 0)
end

--- The edge that says "press me now": inside the button, so it never touches its neighbour (RD.Attn makes it).
function RU.AttnFit(b)
    local f, M = b.attn, RU.sizes
    if not (f and M) then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    f:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", (b.more or 0) * M.u, 0)      -- (a trinket: round its word too)
    for i, t in ipairs(f.edges or {}) do if i <= 2 then t:SetHeight(M.edge * M.u) else t:SetWidth(M.edge * M.u) end end
end

--- The dark picture that is always there, under whatever lights: made once a button.
local function base(b)
    if b.ruBase then return b.ruBase end
    b.ruGround = b:CreateTexture(nil, "BACKGROUND")
    b.ruGround:SetAllPoints(b)
    RU.Fill(b.ruGround, RU.GROUND)
    b.ruBase = b:CreateTexture(nil, "BORDER")
    b.ruBase:SetAllPoints(b)
    if b.ruBase.SetTexCoord then b.ruBase:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    return b.ruBase
end
local function rest(b, tex)
    local t = base(b)
    local smart = RD.Sw("smartlit")
    t:SetTexture(tex)
    t:SetAlpha(smart and RU.REST or 1)
    if t.SetDesaturated then pcall(t.SetDesaturated, t, smart and true or false) end
    b.ruGround:Show()
    t:SetShown(tex ~= nil)
end
--- A tool's dark picture: its own, else the one it had last (a potion you ran out of).
function RU.Rest(b)
    local seen = kept().icon or {}
    local key = (b == RD.potion and "potion") or (b == RD.fuel and "fuel") or (b == RD.rations and "rations")
    rest(b, b.shieldTex or b.iconTex or (key and seen[key]))
end
local function whole(t, b) if t then t:ClearAllPoints() t:SetAllPoints(b) end end

local function sayWhy(b)
    local why = GameTooltip and b.ruKind and RU.On() and RD.Sw("saywhy") and RU.Why(b)
    if not why then return false end
    if GameTooltip.IsOwned and not GameTooltip:IsOwned(b) then return false end      -- (its pop-out took the tooltip's place)
    local c = RD.ATTN_AMBER
    GameTooltip:AddLine("Lit: " .. why .. ".", c[1], c[2], c[3], true)
    GameTooltip:Show()
    return true
end

--[[ A BUTTON FEELS LIKE A KEY (29 Dec 2026, Arn, a picture of the bars: "can we make these feel more tactile pls"). A light line along its
  top and left, a dark one along its bottom and right: it stands out and you see where it ends. The mouse on it: lit a little. Pressed:
  the lines swap, the picture sinks a pixel or two and goes darker; let go: a short flash. A key you bound does the same. All of it is
  one plain frame of ours over the button, its colours and the pictures' cut: nothing of the button itself moves, so a fight allows it. ]]
RU.FRONT = { 0.27, 0.32, 0.36 }                                    -- art (a key's front edge: lighter than the deck, darker than a picture)
RU.SINK, RU.TAP = 2, 0.12                                          -- how many screen pixels a picture sinks; a bound key's press, in seconds
local function sink(b, M, down)
    local _, z, deep = RU.KeyDepth()
    local h = math.max(8, b:GetHeight())
    local d = down and 0.84 * deep * M.u / h or 0
    -- at rest the whole picture stands ABOVE the key's front edge, nothing of it under the edge
    local k = b.ruKey
    local edged = k and k:IsShown() and not (k.what and k.what.bare)
    local more = edged and not down and math.min(0.08, 0.84 * z * M.u / math.max(8, h - z * M.u)) or 0
    for _, t in ipairs({ b.ruBase or false, b.pic or false, b.food or false, b.shieldIcon or false, b.base or false, b.icon or false }) do
        if t and t.SetTexCoord then t:SetTexCoord(0.08, 0.92, 0.08 - d, 0.92 - d + more) end
    end
end
--- How deep a key is, in screen pixels: its light line, its dark line, how far a picture sinks ("Light", "Medium", "Deep").
RU.DEPTH = { low = { 1, 1, 1 }, mid = { 1, 2, RU.SINK }, deep = { 2, 3, 3 } }
function RU.KeyDepth()
    local d = RU.DEPTH[NS.YO and NS.YO.Get("depth") or "mid"]
    return d[1], d[2], d[3]
end
--- Four lines on `k` (its .top .left .low .right), standing out or pressed in; `host` = the frame that carries them, when it is not `k`.
--- Shared with the row's keys (Press.lua).
function RU.KeyLines(k, M, inn, host)
    local a, z = RU.KeyDepth()
    local u, on = M.u, host or k
    for _, side in ipairs({ "top", "left", "low", "right" }) do
        if not k[side] then k[side] = on:CreateTexture(nil, "OVERLAY", nil, 5) end
        k[side]:ClearAllPoints()
    end
    local i = (inn or 0) * u
    k.a, k.z = a * u, z * u
    k.top:SetPoint("TOPLEFT", on, "TOPLEFT", i, -i) k.top:SetPoint("TOPRIGHT", on, "TOPRIGHT", -i, -i) k.top:SetHeight(a * u)
    k.low:SetPoint("BOTTOMLEFT", on, "BOTTOMLEFT", i, i) k.low:SetPoint("BOTTOMRIGHT", on, "BOTTOMRIGHT", -i, i) k.low:SetHeight(z * u)
    k.left:SetPoint("TOPLEFT", on, "TOPLEFT", i, -i - a * u) k.left:SetPoint("BOTTOMLEFT", on, "BOTTOMLEFT", i, i + z * u) k.left:SetWidth(a * u)
    k.right:SetPoint("TOPRIGHT", on, "TOPRIGHT", -i, -i - a * u) k.right:SetPoint("BOTTOMRIGHT", on, "BOTTOMRIGHT", -i, i + z * u) k.right:SetWidth(a * u)
end
function RU.KeyLook(k)
    local up = not k.down
    RU.Fill(k.top, up and RU.INK or RU.GROUND, up and (k.over and 0.6 or 0.3) or 0.9)
    RU.Fill(k.left, up and RU.INK or RU.GROUND, up and (k.over and 0.35 or 0.16) or 0.7)
    -- THE KEY'S FRONT EDGE IS SEEN (30 Dec 2026, Arn: "bottom of the mini action bar button cut off"): it was the deck's own dark over
    -- the picture's foot, so every picture looked chopped. A health box keeps the dark line: light there would look like health.
    local cap = k.wash and not (k.what and k.what.bare)
    RU.Fill(k.low, up and (cap and RU.FRONT or RU.GROUND) or RU.INK, up and (cap and 1 or 0.8) or 0.3)
    RU.Fill(k.right, up and RU.GROUND or RU.INK, up and 0.6 or 0.16)
    if k.what and k.what.bare or not k.wash then                    -- (a health box: nothing over the health may look like lost health; pressed = its lines only, the dark one thick)
        if k.a then k.top:SetHeight(up and k.a or k.z) k.low:SetHeight(up and k.z or k.a) end
        return
    end
    if k.down then RU.Fill(k.wash, RU.GROUND, 0.45) else RU.Fill(k.wash, RU.INK, k.over and 0.16 or 0.06) end      -- (at rest a touch lighter than the ground: a cap, not a hole)
end
local keyLook = RU.KeyLook
function RU.KeyPress(b, down)
    local k, M = b.ruKey, RU.sizes
    if not (k and M and k:IsShown()) or (k.down or false) == (down or false) then return false end
    k.down = down or nil
    keyLook(k)
    sink(b, M, down)
    if k.pop then k.pop:Stop() if not down then k.pop:Play() end end
    if down and NS.PS then NS.PS.Click() end
    return true
end
--- `what` (nil = a button of the bars) = { sw = its switch, up = how many layers over the button, bare = no wash (a health box), flash }
function RU.Key(b, M, what)
    local k = b.ruKey
    if not RD.Sw(what and what.sw or "press") then
        if k and k:IsShown() then RU.KeyPress(b, false) k:Hide() sink(b, M, false) end
        return nil
    end
    if not k then
        if what and InCombatLockdown and InCombatLockdown() then return nil end
        k = CreateFrame("Frame", nil, b)
        k.what = what
        if k.EnableMouse then k:EnableMouse(false) end
        k.wash = k:CreateTexture(nil, "ARTWORK")
        k.wash:SetAllPoints(k)
        k.flash = CreateFrame("Frame", nil, k)
        k.flash:SetAllPoints(k)
        if k.flash.EnableMouse then k.flash:EnableMouse(false) end
        k.flash:SetAlpha(0)
        local light = k.flash:CreateTexture(nil, "ARTWORK")
        light:SetAllPoints(k.flash)
        RU.Fill(light, RU.INK, what and what.flash or 0.45)
        if k.flash.CreateAnimationGroup then
            local ok, g = pcall(k.flash.CreateAnimationGroup, k.flash)
            if ok and g then
                local a = g:CreateAnimation("Alpha")
                a:SetFromAlpha(1) a:SetToAlpha(0) a:SetDuration(0.22)
                k.pop = g
            end
        end
        b.ruKey = k
        b:HookScript("OnEnter", function() k.over = true keyLook(k) end)
        b:HookScript("OnLeave", function() k.over = nil keyLook(k) end)
        b:HookScript("OnMouseDown", function(self) k.held = true RU.KeyPress(self, true) end)
        b:HookScript("OnMouseUp", function(self) k.held = nil RU.KeyPress(self, false) end)
        b:HookScript("OnHide", function(self) k.held, k.over = nil, nil if k.down then k.down = nil sink(self, RU.sizes or M, false) end keyLook(k) end)
        b:HookScript("PostClick", function(self)                   -- (a bound key: no mouse goes down)
            if k.held or not (C_Timer and C_Timer.After) then return end
            if RU.KeyPress(self, true) then C_Timer.After(RU.TAP, function() if not k.held then RU.KeyPress(self, false) end end) end
        end)
    end
    if k.SetFrameLevel and b.GetFrameLevel then
        k:SetFrameLevel(b:GetFrameLevel() + (what and what.up or 7))                    -- over the picture, its sweep and its number; under "press me now" (+ 8)
        k.flash:SetFrameLevel(b:GetFrameLevel() + (what and what.up or 7))
    end
    local u = M.u
    k:ClearAllPoints()
    k:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    k:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", (b.more or 0) * u, 0)      -- (a trinket, a totem: its word is the button too)
    RU.KeyLines(k, M)
    keyLook(k)
    k:Show()
    if not (what and what.bare) then sink(b, M, k.down) end
    return k
end

--- One button in the bars' dress. `kind` = tool / buff / give / eat / timer / totem.
function RU.Dress(b, kind, M)
    b.ruKind = kind
    if kind == "tool" then
        if b == RD.res and not b.iconTex then RD.SpellIcon(b, NS.FM.ResSpell()) end
        RU.Rest(b)
        whole(b.food, b)
        if b.shieldIcon then
            whole(b.shieldIcon, b)
            for i, t in ipairs(b.shieldRim or {}) do if i <= 2 then t:SetHeight(M.edge * M.u) else t:SetWidth(M.edge * M.u) end end
            RD.ShieldFit()
            if b.plate then b.plate:SetVertexColor(RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], 1) end
            if b.SetClipsChildren then b:SetClipsChildren(true) end      -- (the client's cover is a hair wider than the button)
        end
        if b.trinket then
            b.face:SetAlpha(b.use and 1 or 0)                            -- nothing to click on it: dark
            RU.Seconds(b.cd, M, true)
            RU.DressTrinket(b, M)
        elseif b.cd and b.cd.wait then
            RU.Seconds(b.cd, M, true)
            if b.GetFrameLevel and b.cd.SetFrameLevel then b.cd:SetFrameLevel(b:GetFrameLevel() + 6) end
        end
        if b == RD.chaff and b.groundCd then RU.Seconds(b.groundCd, M, true) end
        if b.life then b.life:SetAlpha(0) end                            -- (each totem has its own line)
        if b == RD.res and b.word then
            b.word:SetFont(RU.FONT, RU.LEAST * M.u, "")
            b.word:ClearAllPoints()
            b.word:SetPoint("BOTTOM", b, "BOTTOM", 0, 0)
            if not b.wordBack then
                b.wordBack = b:CreateTexture(nil, "ARTWORK")
                RU.Fill(b.wordBack, RU.GROUND)
                b.wordBack:SetPoint("TOPLEFT", b.word, "TOPLEFT", -1, 0)
                b.wordBack:SetPoint("BOTTOMRIGHT", b.word, "BOTTOMRIGHT", 1, 0)
            end
            b.wordBack:SetShown((b.word.__res or "") ~= "")
        end
        if b.knob then b.knob:Hide() end
    elseif kind == "buff" then
        if CR then CR.AimButton(b) end
        rest(b, b.picTex)
        whole(b.pic, b)
    elseif kind == "give" then
        NS.GF.Dress(b, M)
        rest(b, b.picTex)
        whole(b.pic, b)
    elseif kind == "eat" then
        NS.EA.Dress(b, M)
        rest(b, b.picTex)
        whole(b.pic, b)
    elseif kind == "timer" then
        rest(b, b.pic.GetTexture and b.pic:GetTexture() or nil)
        whole(b.pic, b)
        for _, t in ipairs(b.edges or {}) do t:Hide() end
        b.bg:Hide()
        b.word:SetAlpha(0)
        if b.cd then b.cd:ClearAllPoints() b.cd:SetAllPoints(b) RU.Seconds(b.cd, M, true) end
    elseif kind == "totem" then
        RU.DressTotem(b, M)
    end
    if b.attn then RU.AttnFit(b) end
    RU.Key(b, M)
    if not b.ruWhy and (kind == "tool" or kind == "totem") then
        b.ruWhy = true
        b:HookScript("OnEnter", sayWhy)
    end
end

-- ------------------------------------------------------------------ the totems

--- A totem: the picture of the one a click drops and its name; while it stands, the place of the name is its time running out
--- (RU.PaintTotems). Without room for a name (`t.more` nil): a square, dark while it stands, its time as a line under it.
function RU.DressTotem(t, M)
    local c = RD.TOTEM_TIMERS[t.k].col
    local more, on = side(t, M)
    t.bg:SetColorTexture(c[1] * 0.25, c[2] * 0.25, c[3] * 0.25, 1)       -- (nothing learned yet: its element's dark colour)
    for _, e in ipairs(t.edges or {}) do e:Hide() end
    whole(t.base, t)
    whole(t.icon, t)
    t.base:SetAlpha(1)
    local v = on and 1 or RU.REST + 0.05
    t.icon:SetVertexColor(v, v, v, 1)
    if not t.line then
        t.line = CreateFrame("StatusBar", nil, t)
        t.line:SetStatusBarTexture(RD.WHITE)
        t.line:SetMinMaxValues(0, 1)
        t.line:SetValue(0)
        t.line.bg = t.line:CreateTexture(nil, "BACKGROUND")
        t.line.bg:SetAllPoints(t.line)
        RU.Fill(t.line.bg, RU.GROUND)
        t.word = t:CreateFontString(nil, "ARTWORK")
        t.word:SetJustifyH("LEFT")
        if t.word.SetWordWrap then t.word:SetWordWrap(false) end
    end
    local k = on and RU.TOTEM_BAR or 1
    t.line:SetStatusBarColor(c[1] * k, c[2] * k, c[3] * k, 1)
    t.line:ClearAllPoints()
    t.line:SetPoint("TOPLEFT", t, on and "TOPRIGHT" or "BOTTOMLEFT", 0, on and 0 or -M.u)
    if on then t.line:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", more * M.u, 0)
    else
        t.line:SetPoint("TOPRIGHT", t, "BOTTOMRIGHT", 0, -M.u)
        t.line:SetHeight(RU.LinePx(M) * M.u)
    end
    RU.Letters(t.word, M, M.name)
    t.word:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
    t.word:ClearAllPoints()
    t.word:SetPoint("LEFT", t, "RIGHT", 4 * M.u, 0)
    t.wordOf = nil
    if t.cd then
        t.cd:SetAlpha(0)
        if on then
            t.cd:ClearAllPoints()
            t.cd:SetPoint("TOPLEFT", t, "TOPRIGHT", 0, 0)
            t.cd:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", more * M.u, 0)
            if t.cd.SetFrameLevel then t.cd:SetFrameLevel(t.line:GetFrameLevel() + 1) end
            RU.Seconds(t.cd, M)
            if t.cd.SetCountdownAbbrevThreshold then pcall(t.cd.SetCountdownAbbrevThreshold, t.cd, RD.TIMER_FULL) end      -- ("4:59": there is room)
        end
    end
end
RU.TOTEM_BAR = 0.6                                                -- art (its element's colour, dark enough for the time on it)
--- Its name as far as there is room: all of it, else up to " of ", else the first word (cut at the edge).
function RU.TotemWord(t)
    local M, name = RU.sizes, t.totem and t.totem:gsub("%s+Totem$", "") or RU.TOTEM_WORD[t.slot]
    local key = name .. t.more
    if t.wordOf == key or not M then return end
    t.wordOf = key
    local room = (t.more - 6) * M.u
    t.word:SetWidth(0)
    local function fits(s, px)
        RU.Letters(t.word, M, px)
        t.word:SetText(s)
        local ok, wide = pcall(t.word.GetStringWidth, t.word)
        return ok and type(wide) == "number" and wide <= room
    end
    local first, done = name:match("^%S+"), false
    for _, s in ipairs({ name, (name:gsub(" of .*$", "")), first }) do
        if fits(s, M.name) then done = true break end
    end
    if not done then                                     -- (a little smaller, then whole letters: no "Stones...")
        for px = M.name - 1, RU.LEAST, -1 do if fits(first, px) then done = true break end end
        if not done then RU.Cut(t.word, first, room) end
    end
    t.word:SetWidth(room)
end
function RU.LinePx(M) return math.max(3, math.floor(3 * M.k + 0.5)) end

--- The line's time: the client's own (it runs in a fight too); out of one the plain start and length do.
function RU.TotemLine(t)
    local L = t.line
    if not (L and RU.On()) then return false end
    local obj
    if GetTotemDuration then
        local ok, o = pcall(GetTotemDuration, t.slot)
        if ok then obj = o end
    end
    if t.more then                                       -- (its place empty: its name stands there, not a bar at nothing)
        local okH, have = pcall(GetTotemInfo, t.slot)
        have = okH and NS.Plain(have)
        if type(have) ~= "boolean" then have = RD.slotUp[t.slot] end        -- (hidden in a fight: what the updates said of this place)
        if have == false then obj = nil end
    end
    if obj and L.SetTimerDuration and Enum and Enum.StatusBarTimerDirection then
        local I = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
        if pcall(L.SetTimerDuration, L, obj, I, Enum.StatusBarTimerDirection.RemainingTime) then L:Show() return true end
    end
    L:SetMinMaxValues(0, 1)
    L:SetValue(0)
    L:SetShown(false)
    return false
end

--- Press it now? In a fight: this one is gone while others of yours still stand (it ran out or was killed).
function RU.TotemAsk(t)
    if not t.totem or not (RD.inFight or combat()) then return nil end
    if RD.slotUp[t.slot] == false and RD.TotemsUp() then return "red", "it ran out, the others still stand" end
    return nil
end
function RU.PaintTotems()
    if not RU.On() then return end
    for _, t in ipairs(RD.timers or {}) do
        if t.ruKind and t:IsShown() then
            local stands = RU.TotemLine(t)
            t.word:SetShown(t.more ~= nil and not stands)
            if t.more then
                RU.TotemWord(t)
                if t.cd then t.cd:SetAlpha(stands and 1 or 0) end
            end
            RD.AttnSet(t, (RU.TotemAsk(t)))
        end
    end
end

-- ------------------------------------------------------------------ where they stand

--- WHY IT IS LIT (his yes to "Says why", 27 Dec 2026): one line in its tooltip, only while it asks for a press and only
--- where the tooltip did not say it yet (the mana tools name their own line, a class buff names who is next). nil = nothing.
function RU.Why(b)
    if b.ruKind == "totem" then
        local ask, why = RU.TotemAsk(b)
        return ask and why or nil
    end
    if b == RD.chaff then
        if RD.ChaffLit(RD.inFight or combat(), RD.anyCast) then return "an enemy is casting and your interrupt is not ready" end
    elseif b == RD.reserve then
        if RD.inFight and RD.ReserveOpen(true) then return "Mana Tide and your potion are used up, and no water totem stands" end
    elseif b == RD.rations or b == RD.shield then
        local buff = b == RD.shield and b.shieldName or b == RD.rations and b.item and "Well Fed" or nil
        local left = buff and RD.BuffLeft(buff)                 -- (nil in a fight: the game does not say)
        if left == 0 then return ("you do not have %s"):format(buff) end
        if left and left <= RD.ATTN_RED_LEFT then return ("%s is almost over"):format(buff) end
    end
    return nil
end
--- The groups' words: only for who asked for them (they cost a line under every row).
function RU.Words()
    local _, radar = kept()
    local sw = radar and radar.sw
    return type(sw) == "table" and sw.barwords == true
end

--- The rows of the block: each a list of runs (buttons that stand close), each run a list of items.
function RU.BarRows(set)
    local first, rest, mid, after = {}, {}, { mid = true, fill = RD.Sw("trinkfill") }, 1
    local function runs(row, items)
        local run, part
        for _, it in ipairs(items) do
            if not run or it.part ~= part then run, part = {}, it.part row[#row + 1] = run end
            run[#run + 1] = it
        end
    end
    for _, g in ipairs(set) do
        if g.job.line and not (g.job.eats and #g.items <= RU.FEW_EATS) then
            local row = {}
            runs(row, g.items)
            rest[#rest + 1] = row
        else
            local own = {}
            for _, it in ipairs(g.items) do
                if it.b and it.b.trinket then mid[#mid + 1] = it else own[#own + 1] = it end
            end
            runs(first, own)
            if g.job.key == "mana" then after = #first + 1 end
        end
    end
    -- THE TWO TRINKETS SIDE BY SIDE IN THE MIDDLE (28 Dec 2026, Arn: "keep the trinkets in the middle can have empty space to the
    -- left and right of the two of them but next to each otehr"): mana left of them, the rest right
    if #mid > 0 then table.insert(first, after, mid) end
    if #first > 0 then table.insert(rest, 1, first) end
    return rest
end
--- The block: each button's place as { x, y, item }, the height, a button's size. The biggest size that needs no line more than the smallest does; every line justified: the room left over goes between its runs.
function RU.BarBlock(M, w, rows, lines)
    local T = RU.TIGHT
    local function px(v, low) return math.max(low, math.floor(v * M.k + 0.5)) end
    local g, kind = px(RU.BGAP, 2), px(T.kind, 4)
    local least = math.min(px(T.least, 16), w)
    local most = math.max(least, math.min(math.max(px(T.most, 16), math.floor(w / 20)), px(T.wide, 16)))
    local function cut(s)                                      -- the lines at this size: { { item, run }, ... , wide = }
        local out = {}
        for _, row in ipairs(rows) do
            local line = { wide = 0 }
            out[#out + 1] = line
            for i, run in ipairs(row) do
                local whole = -g
                for _, it in ipairs(run) do whole = whole + s + (it.more or 0) + g end
                if #line > 0 and whole <= w and line.wide + kind + whole > w then line = { wide = 0 } out[#out + 1] = line end      -- (a run stays together)
                for j, it in ipairs(run) do
                    local gap = #line == 0 and 0 or j == 1 and kind or g
                    local own = s + (it.more or 0)
                    if #line > 0 and line.wide + gap + own > w then line, gap = { wide = 0 }, 0 out[#out + 1] = line end
                    line[#line + 1] = { it = it, run = i, x = line.wide + gap, mid = run.mid, fill = run.fill }
                    line.wide = line.wide + gap + own
                end
            end
        end
        return out
    end
    if #rows == 0 then return {}, 0, least end
    local s, cuts = least, cut(least)
    for try = most, least + 1, -1 do
        local c = cut(try)
        if #c == #cuts then s, cuts = try, c break end
    end
    -- THE TOTEMS SHARE THE ROOM THAT IS LEFT in their line, each its name's place (`flex`); too little for a time: squares with a line under them
    local wide, need = {}, 0
    for n, line in ipairs(cuts) do
        local k = 0
        for _, p in ipairs(line) do if p.it.flex then k = k + 1 end end
        if k > 0 then
            wide[n] = (w - line.wide) / k >= math.floor(M.name * 2.4) and k or nil
            if not wide[n] then need = need + 1 end
        end
    end
    local at, step = {}, s + (lines and (need > 0 or next(wide) == nil) and RU.LinePx(M) + 1 or 0)
    for n, line in ipairs(cuts) do
        local free, gaps, each = w - line.wide, 0, false
        local k, given = wide[n], 0
        if k then
            local one, over, i = math.floor(free / k), free % k, 0
            for _, p in ipairs(line) do
                p.x = p.x + given
                if p.it.flex then
                    i = i + 1
                    p.more = one + (i <= over and 1 or 0)
                    given = given + p.more
                end
            end
            free = 0
        end
        local a, z
        for i, p in ipairs(line) do if p.mid then a, z = a or i, i end end
        if a and not k then                                    -- the trinkets in the middle, what is left of them left, the rest at the right edge
            -- THEY GROW INTO WHAT IS LEFT (29 Dec 2026, Arn: "because we left empty space next to them either we make the button size adjust on the fly out of combat to
            -- fill in empty space or put a box around"): the same for both, so nothing beside a trinket is empty and every pixel of it is a click
            if line[a].fill and free > 0 then
                local one, over, given = math.floor(free / (z - a + 1)), free % (z - a + 1), 0
                for i = a, #line do
                    local p = line[i]
                    p.x = p.x + given
                    if i <= z then p.more = (p.it.more or 0) + one + (i - a < over and 1 or 0) given = given + p.more - (p.it.more or 0) end
                end
                free = 0
            end
            local wideOf = line[z].x + s + (line[z].more or line[z].it.more or 0) - line[a].x
            local low = a > 1 and line[a].x or 0
            local x = math.max(low, math.min(math.floor((w - wideOf) / 2), line[a].x + free))
            local by = x - line[a].x
            for i, p in ipairs(line) do
                if i > z then p.x = p.x + free elseif i >= a then p.x = p.x + by end
            end
            free = 0
        end
        for i = 2, #line do if line[i].run ~= line[i - 1].run then gaps = gaps + 1 end end
        if gaps == 0 and not a and #line > 1 and free / (#line - 1) + g <= s then gaps, each = #line - 1, true end      -- (one run alone: its buttons spread, while that still reads as a row)
        local seen = 0
        for i, p in ipairs(line) do
            if i > 1 and (each or p.run ~= line[i - 1].run) then seen = seen + 1 end
            at[#at + 1] = { x = p.x + (gaps > 0 and math.floor(free * seen / gaps + 0.5) or 0), y = (n - 1) * (step + g), it = p.it, line = n, more = p.more }
        end
    end
    return at, #cuts * (step + g) - g, s
end
--- WITH WORDS: where each group and button goes, in screen pixels from the bars' own corner, in a strip `w` wide: groups side by side,
--- the next line when one does not fit; a group longer than a whole line breaks inside. `own[i]` = that group starts a line.
--- `n` = the buttons of each group, `ww` = the width of each group's word (0 = none). Answers places, words, height.
function RU.BarPlaces(M, w, n, ww, lines, own, more)
    local s = math.max(16, math.floor(RU.BTN * M.k + 0.5))
    local g, kind = math.max(2, math.floor(RU.BGAP * M.k + 0.5)), math.max(6, math.floor(RU.KIND * M.k + 0.5))
    local words = false
    for _, x in ipairs(ww) do if x > 0 then words = true end end
    local low = (lines and RU.LinePx(M) + 1 or 0)
    local step = s + low + (words and M.name + 5 + kind or g + 2)     -- (a word stands nearer to its own buttons than to the next line)
    local at, says, x, y = {}, {}, 0, 0
    for i, count in ipairs(n) do
        local spots, wide, cx, row = {}, ww[i], 0, 0
        for j = 1, count do
            local c = s + (more and more[i][j] or 0)
            if cx > 0 and cx + c > w then cx, row = 0, row + 1 end
            spots[j] = { cx, row }
            cx = cx + c + g
            wide = math.max(wide, cx - g)
        end
        if x > 0 and (x + wide > w or (own and own[i])) then x, y = 0, y + step end
        at[i] = {}
        says[i] = { x = x, y = y + s + low + 2 }
        for j = 1, count do
            at[i][j] = { x = x + spots[j][1], y = y + spots[j][2] * step }
        end
        local rows = row + 1
        if rows > 1 then
            says[i].y = says[i].y + (rows - 1) * step
            y = y + (rows - 1) * step
            x = w
        else
            x = x + wide + kind
        end
    end
    return at, says, y + s + low + (words and M.name + 5 or 0), s
end

--- Lays every button at `top` (screen pixels from the window's top), from `l`, `w` wide. Out of a fight only. Answers the
--- height taken, 0 = no buttons.
function RU.Bars(M, l, top, w)
    local set, sig = RU.Buttons()
    RU.barSig = sig
    RU.HideOthers(set)
    local words = RU.Words()
    local hold = RU.barWords
    if not hold then
        hold = CreateFrame("Frame", nil, RD.frame)
        hold:SetAllPoints(RD.frame)
        hold.w = {}
        RU.barWords = hold
    end
    local n, ww, own, more = {}, {}, {}, {}
    for i, g in ipairs(set) do
        more[i] = {}
        for j, it in ipairs(g.items) do
            if it.b.trinket then it.b.more = RU.TrinketRoom(it.b, M, w) it.more = it.b.more end
            more[i][j] = it.more or 0
        end
    end
    for i = 1, math.max(#set, #hold.w) do
        local fs = hold.w[i]
        if not fs then
            fs = hold:CreateFontString(nil, "OVERLAY")
            fs.back = hold:CreateTexture(nil, "BACKGROUND")
            RU.Fill(fs.back, RU.GROUND)
            fs.back:SetPoint("TOPLEFT", fs, "TOPLEFT", -3 * M.u, 0)
            fs.back:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 3 * M.u, 0)
            hold.w[i] = fs
        end
        RU.Letters(fs, M, RU.LEAST)
        fs:SetTextColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], 1)
        local g = set[i]
        fs:SetText(g and words and g.job.word or "")
        fs:SetShown(g ~= nil and words)
        fs.back:SetShown(g ~= nil and words)
        if g then
            n[i], own[i] = #g.items, g.job.line
            local okW, wide = pcall(fs.GetStringWidth, fs)
            ww[i] = words and math.ceil(((okW and type(wide) == "number") and wide or 40) * M.k) + 6 or 0
        end
    end
    if #set == 0 then return 0 end
    local lines = false
    for _, g in ipairs(set) do for _, it in ipairs(g.items) do if it.kind == "totem" then lines = true end end end
    local places, says, high, s
    if words then places, says, high, s = RU.BarPlaces(M, w, n, ww, lines, own, more) else
        local at
        at, high, s = RU.BarBlock(M, w, RU.BarRows(set), lines)
        places = {}
        for _, p in ipairs(at) do places[p.it] = p end
    end
    for i, g in ipairs(set) do
        for j, it in ipairs(g.items) do
            local p, b = places[it] or places[i][j], it.b
            RU.Put(b, M, l + p.x, top + p.y, l + p.x + s, top + p.y + s)
            b.ruX = l + p.x                                              -- (its left edge in the window, in screen pixels: the trinket menu)
            b.swHidden = nil
            b:Show()
            if it.kind == "totem" then b.more = p.more elseif b.trinket then b.more = p.more or it.more end
            RU.Dress(b, it.kind, M)
            if it.kind == "timer" then CR.ArmBox(b) end
        end
        hold.w[i]:ClearAllPoints()
        if says then hold.w[i]:SetPoint("TOPLEFT", RD.frame, "TOPLEFT", (l + says[i].x + 3) * M.u, -(top + says[i].y) * M.u) end
    end
    if CR then CR.Seed() CR.PaintTimers() CR.Listen() end
    RD.LearnTimers()
    RD.PaintTimers()
    RU.BarFight(combat())
    if NS.RO then NS.RO.Bars(set) end
    return high
end

--- Every button without a place now is out of sight (switched off, or nothing to use). Out of a fight only.
function RU.HideOthers(set)
    if combat() then return end
    local on = {}
    for _, g in ipairs(set) do for _, it in ipairs(g.items) do on[it.b] = true end end
    local function off(b) if b and not on[b] then if b:IsShown() then b.swHidden = true end b:Hide() end end
    for _, k in ipairs(RU.TOOL_KEYS) do off(RD[k]) end
    for _, b in ipairs(RD.TOTEMS or {}) do off(b) end
    for _, t in ipairs(RD.timers or {}) do off(t) end
    if CR then
        for _, b in pairs(CR.btn) do off(b) end
        for _, t in pairs(CR.box) do off(t) end
    end
    if NS.EA then for _, b in pairs(NS.EA.btn) do off(b) end end
    if RD.manaBox then RD.manaBox:Hide() end
    if RD.kitBox then RD.kitBox:Hide() end
    RD.toolCols = nil
end

--- A fight starts or ends: the words go or come; the buttons never move.
function RU.BarFight(fight)
    if RU.barWords then RU.barWords:SetShown(not fight) end
end

--- After the tools were armed anew (a trinket changed, the bags came in, a spell learned): the same buttons are dressed
--- again; other buttons = the deck is laid out again, once, a moment later. Out of a fight only.
function RU.BarsCheck()
    if not (RU.barSig and RU.On() and RU.sizes) or combat() then return false end
    local set, sig = RU.Buttons()
    if sig ~= RU.barSig then
        if RU.barWait or not (C_Timer and C_Timer.After) then return "waits" end
        RU.barWait = true
        C_Timer.After(0, function()
            RU.barWait = nil
            if not combat() and RU.On() and RU.barSig ~= select(2, RU.Buttons()) then RD.Arm() end
        end)
        return "waits"
    end
    RU.HideOthers(set)
    for _, g in ipairs(set) do for _, it in ipairs(g.items) do RU.Dress(it.b, it.kind, RU.sizes) end end
    RU.PaintTotems()                                      -- (the dress hides each totem's time: whose stands shows it again)
    if NS.RO then NS.RO.Bars(set) end
    return "same"
end

--- Back to the old rows (the engineer's view, the radar): what only these bars set, put back.
function RU.BarsOff()
    if not RU.barSig then return false end
    RU.barSig = nil
    if RU.barWords then RU.barWords:Hide() end
    local function off(b)
        if not (b and b.ruKind) then return end
        b.ruKind = nil
        if b.ruBase then b.ruBase:Hide() b.ruGround:Hide() end
        if b.ruKey then RU.KeyPress(b, false) b.ruKey:Hide() end
        b:SetSize(RD.SYS_PX, RD.SYS_PX)
        local function inn(t, i)
            if not t then return end
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", b, "TOPLEFT", i, -i)
            t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -i, i)
        end
        inn(b.food, 2)
        inn(b.shieldIcon, 2)
        if b.attn then inn(b.attn, -2) end
        if b.trinket then
            RU.UndressTrinket(b)
        end
        if b.cd and b.cd.SetHideCountdownNumbers and b.face then b.cd:SetHideCountdownNumbers(true) end
        if b.life then b.life:SetAlpha(1) end
        if b.line then b.line:Hide() end
    end
    for _, k in ipairs(RU.TOOL_KEYS) do off(RD[k]) end
    for _, b in ipairs(RD.TOTEMS or {}) do off(b) end
    for _, t in ipairs(RD.timers or {}) do
        off(t)
        for _, e in ipairs(t.edges or {}) do e:Show() end
        t.bg:SetColorTexture(0, 0, 0, 0.4)                                -- art (RD.TotemTimer's own)
        t.base:SetAlpha(RD.TIMER_DIM)
        t.icon:SetVertexColor(1, 1, 1, 1)
        for _, x in ipairs({ t.base, t.icon }) do
            x:ClearAllPoints()
            x:SetPoint("TOPLEFT", t, "TOPLEFT", 2, -2)
            x:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 2, 2)
        end
        if t.cd then t.cd:SetAlpha(1) end
    end
    if NS.EA then for _, b in pairs(NS.EA.btn) do off(b) b:Hide() end end
    if CR then
        for _, b in pairs(CR.btn) do off(b) end
        for _, t in pairs(CR.box) do
            off(t)
            for _, e in ipairs(t.edges or {}) do e:Show() end
            t.bg:Show()
            t.word:SetAlpha(1)
            t.pic:ClearAllPoints()
            t.pic:SetPoint("TOPLEFT", t, "TOPLEFT", 2, -2)
            t.pic:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 2, 2)
            t.pic:SetWidth(RD.SYS_PX - 4)
            if t.cd then
                t.cd:ClearAllPoints()
                t.cd:SetPoint("TOPLEFT", t.pic, "TOPRIGHT", 2, 0)
                t.cd:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -2, 2)
                if t.cd.SetDrawSwipe then t.cd:SetDrawSwipe(false) end
            end
        end
    end
    return true
end

local ev = CreateFrame("Frame")
RU.barEvents = ev
pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
    RU.BarFight(event == "PLAYER_REGEN_DISABLED")
    RU.PaintTotems()
end)
