--[[
  BiSHealing / Forever :: Bars.lua - THE MINI ACTION BARS (27 Dec 2026), on the ruler's pixels (Ruler.lua).

  Arn, 27 Dec: "those are the mini action bars lets call them", "lets rethink the mini actions bars and add our smartness to
  them". Their pick of the sketches: BY JOB. Every button under the people - the tools, the trinkets, the totems, the class
  buttons and the big cooldowns - is the same square, in the group of what it is FOR:

      MANA     Mana Tide, Mana Spring, the potion, the drink, a trinket that gives mana
      SAVE     Grounding, the other trinkets, the res, your big cooldowns
      YOU      your shield, your food, the buffs you hand out
      TOTEMS   call / bring / recall, then air, water, earth, fire (a line under each: how long it still stands)

  THREE LOOKS, no boxes round nothing: BRIGHT = a click does something now; DARK = it would do nothing (seconds on it while it
  cools); a RED EDGE inside it = press it now. The buttons themselves are the old ones (Radar.lua, ClassRow.lua): what they
  cast, when they light and what Shift does is theirs. This file only says where they stand and how dark is dark.

  ONE TIGHT BLOCK (28 Dec 2026, Arn: "the mini actions bars are leaving a bunch of empty space, its bigger than my healin frame
  now", with a picture of his own two full rows): the groups follow each other, a small gap between two, in as few lines as
  fit and just as wide as the boxes over them. The switch "Words under the buttons" gives each group its word and its room.
]]
local ADDON, NS = ...
NS = NS or {}
local RU, RD, CR = NS.RU, NS.RD, NS.CR
if not (RU and RD) then return end

RU.BTN, RU.BGAP, RU.KIND = 22, 2, 10               -- at 100%: a button, between two, between two groups
RU.REST = 0.35                                     -- how much of a dark button's picture is seen
RU.SECS = { 1, 0.824, 0.478 }                      -- art (the seconds on a cooling button)
RU.TIGHT = { least = 20, most = 26, kind = 6, spread = 10 }      -- the block: the smallest and biggest button, between two groups, and how wide that may grow to end flush
RU.JOBS = {
    { key = "mana", word = "MANA", tools = { "tide", "reserve", "potion", "fuel" } },
    { key = "save", word = "SAVE", tools = { "chaff", "trink1", "trink2", "res" }, timers = true },
    { key = "you", word = "YOU", tools = { "shield", "rations" }, buffs = true },
    { key = "give", word = "GIVE", gives = true },
    { key = "totems", word = "TOTEMS", totems = true },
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
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.barwords = true

local function kept()
    local d = NS.DB and NS.DB()
    if type(d) ~= "table" then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    d.radar.bars = type(d.radar.bars) == "table" and d.radar.bars or {}
    return d.radar.bars, d.radar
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
                if RU.HasTool(k) and not (b.trinket and b.mana) then add(b, "tool", k) end
            end
        end
        if tools and job.key == "mana" then                 -- a trinket whose use gives mana is mana
            for _, k in ipairs({ "trink1", "trink2" }) do
                if RU.HasTool(k) and RD[k].mana then add(RD[k], "tool", k .. "m") end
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
                if b.macro then
                    any = true
                    if totems then add(b, "tool", b.kind) end
                end
            end
            if any and timers then for k = 1, #RD.TOTEM_TIMERS do add(RD.TotemTimer(k), "totem", "t" .. k) end end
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

--- The edge that says "press me now": inside the button, so it never touches its neighbour (RD.Attn makes it).
function RU.AttnFit(b)
    local f, M = b.attn, RU.sizes
    if not (f and M) then return end
    f:ClearAllPoints()
    f:SetAllPoints(b)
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
            if b.plate then b.plate:SetVertexColor(RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], 1) end
            if b.SetClipsChildren then b:SetClipsChildren(true) end      -- (the client's cover is a hair wider than the button)
        end
        if b.trinket then
            for _, x in pairs({ b.word or false, b.num or false }) do if x then x:SetAlpha(0) end end
            if b.pink then b.pink:Hide() end
            b.face:SetAlpha(b.use and 1 or 0)                            -- nothing to click on it: dark
            RU.Seconds(b.cd, M, true)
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
    if not b.ruWhy and (kind == "tool" or kind == "totem") then
        b.ruWhy = true
        b:HookScript("OnEnter", sayWhy)
    end
end

-- ------------------------------------------------------------------ the totems

--- A totem's square: the one a click drops, bright while its place is free; while one stands, that one, dark, and its time
--- as a line under it.
function RU.DressTotem(t, M)
    local c = RD.TOTEM_TIMERS[t.k].col
    t.bg:SetColorTexture(c[1] * 0.25, c[2] * 0.25, c[3] * 0.25, 1)       -- (nothing learned yet: its element's dark colour)
    for _, e in ipairs(t.edges or {}) do e:Hide() end
    whole(t.base, t)
    whole(t.icon, t)
    t.base:SetAlpha(1)
    t.icon:SetVertexColor(RU.REST + 0.05, RU.REST + 0.05, RU.REST + 0.05, 1)
    if t.cd then t.cd:SetAlpha(0) end
    if not t.line then
        t.line = CreateFrame("StatusBar", nil, t)
        t.line:SetStatusBarTexture(RD.WHITE)
        t.line:SetMinMaxValues(0, 1)
        t.line:SetValue(0)
        t.line.bg = t.line:CreateTexture(nil, "BACKGROUND")
        t.line.bg:SetAllPoints(t.line)
        RU.Fill(t.line.bg, RU.GROUND)
    end
    t.line:SetStatusBarColor(c[1], c[2], c[3], 1)
    t.line:ClearAllPoints()
    t.line:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -M.u)
    t.line:SetPoint("TOPRIGHT", t, "BOTTOMRIGHT", 0, -M.u)
    t.line:SetHeight(RU.LinePx(M) * M.u)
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
            RU.TotemLine(t)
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

--- The block: places, height, the button's size. `n` = the buttons of each group. The fewest lines with a button of RU.TIGHT.least or more; the lines are filled alike, and a line ends flush with the boxes.
function RU.BarFill(M, w, n, lines, size)
    local T, all = RU.TIGHT, 0
    local function px(v, low) return math.max(low, math.floor(v * M.k + 0.5)) end
    local g, kind, least, most = px(RU.BGAP, 2), px(T.kind, 4), px(T.least, 16), px(T.most, 16)
    for _, c in ipairs(n) do all = all + c end
    if all == 0 then return {}, 0, least end
    local rows, s, per
    for r = 1, all do                                          -- `per` in a line, and the gaps the fullest line has
        rows, per = r, math.ceil(all / r)
        local worst, k, groups = 0, 0, 0
        for i, c in ipairs(n) do
            for j = 1, c do
                if k == per then k, groups = 0, 0 end
                if j == 1 and k > 0 then groups = groups + 1 end
                k = k + 1
                worst = math.max(worst, groups)
            end
        end
        s = math.min(most, math.floor((w - (per - 1) * g - worst * (kind - g)) / per))
        if s >= least then break end
    end
    s = size or math.max(s, math.min(least, w))
    local step = s + (lines and RU.LinePx(M) + 1 or 0)
    local at, line, y = {}, {}, 0
    local function close()                                     -- the line's gaps grow a little, so its last button ends where the boxes end
        local last, gaps = line[#line], 0
        for i = 2, #line do if line[i].new then gaps = gaps + 1 end end
        local free = last and w - last.x - s or 0
        if gaps > 0 and free > 0 and free <= gaps * px(T.spread, 1) then
            local seen = 0
            for i, p in ipairs(line) do
                if i > 1 and p.new then seen = seen + 1 end
                p.x = p.x + math.floor(free * seen / gaps + 0.5)
            end
        end
        line = {}
    end
    for i, c in ipairs(n) do
        at[i] = {}
        for j = 1, c do
            if #line == per then close() y = y + step + g end
            local before = line[#line]
            local p = { y = y, new = j == 1, x = before and before.x + s + (j == 1 and kind or g) or 0 }
            line[#line + 1], at[i][j] = p, p
        end
    end
    close()
    return at, y + step, s, rows
end
--- The same with the consumes (`own[i]`) in a row of their own under the others - as long as that takes no more rows: one potion alone goes at the end.
function RU.BarBlock(M, w, n, lines, own)
    local at, high, s, rows = RU.BarFill(M, w, n, lines)
    local up, down, any = {}, {}, false
    for i, c in ipairs(n) do
        local low = own and own[i] and c > 0
        up[i], down[i] = low and 0 or c, low and c or 0
        any = any or low
    end
    if not any then return at, high, s end
    local _, _, s1, r1 = RU.BarFill(M, w, up, lines)
    local _, _, s2, r2 = RU.BarFill(M, w, down, lines)
    if not r1 or r1 + (r2 or 0) > rows then return at, high, s end
    s1 = math.min(s1, s2)
    local a, h1 = RU.BarFill(M, w, up, lines, s1)
    local b, h2 = RU.BarFill(M, w, down, lines, s1)
    local g = math.max(2, math.floor(RU.BGAP * M.k + 0.5))
    for i, list in ipairs(b) do
        for j, p in ipairs(list) do a[i][j] = { x = p.x, y = p.y + h1 + g } end
    end
    return a, h1 + g + h2, s1
end
--- WITH WORDS: where each group and button goes, in screen pixels from the bars' own corner, in a strip `w` wide: groups side by side,
--- the next line when one does not fit; a group longer than a whole line breaks inside. `own[i]` = that group starts a line.
--- `n` = the buttons of each group, `ww` = the width of each group's word (0 = none). Answers places, words, height.
function RU.BarPlaces(M, w, n, ww, lines, own)
    local s = math.max(16, math.floor(RU.BTN * M.k + 0.5))
    local g, kind = math.max(2, math.floor(RU.BGAP * M.k + 0.5)), math.max(6, math.floor(RU.KIND * M.k + 0.5))
    local words = false
    for _, x in ipairs(ww) do if x > 0 then words = true end end
    local low = (lines and RU.LinePx(M) + 1 or 0)
    local step = s + low + (words and M.name + 5 + kind or g + 2)     -- (a word stands nearer to its own buttons than to the next line)
    local most = math.max(1, math.floor((w + g) / (s + g)))
    local at, says, x, y = {}, {}, 0, 0
    for i, count in ipairs(n) do
        local first = math.min(count, most)
        local wide = math.max(first * (s + g) - g, ww[i])
        if x > 0 and (x + wide > w or (own and own[i])) then x, y = 0, y + step end
        at[i] = {}
        says[i] = { x = x, y = y + s + low + 2 }
        for j = 1, count do
            local col, row = (j - 1) % most, math.floor((j - 1) / most)
            at[i][j] = { x = x + col * (s + g), y = y + row * step }
        end
        local rows = math.ceil(count / most)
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
    local n, ww, own = {}, {}, {}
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
    if words then places, says, high, s = RU.BarPlaces(M, w, n, ww, lines, own) else places, high, s = RU.BarBlock(M, w, n, lines, own) end
    for i, g in ipairs(set) do
        for j, it in ipairs(g.items) do
            local p, b = places[i][j], it.b
            RU.Put(b, M, l + p.x, top + p.y, l + p.x + s, top + p.y + s)
            b.swHidden = nil
            b:Show()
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
            for _, x in pairs({ b.word or false, b.num or false }) do if x then x:SetAlpha(1) end end
            if b.pink then b.pink:Show() end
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
