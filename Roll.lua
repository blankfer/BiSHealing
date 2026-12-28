--[[ THE BOXES ROLL (28 Dec 2026, Arn: "the numbers don't just jump ... dropping down and the next number dropping from the top. I wanna
  do this to how it reorders the frames ... clearly shows these frames are moving, but it's not overly animated"; his pick of
  https://claude.ai/artifact/878ZL7fgCsEL6N4pcP41ZG: the number roll). When the deck lays itself out again and somebody else stands in
  a place, that place rolls like a digit: the old one drops out at the bottom, the new one drops in from the top, RO.SECS long.
  Places that keep their person stand still.

  THE REAL BOX IS NEVER TOUCHED: it is in its new place at once, and a click heals who stands there. Over it lies a plain cover
  (no mouse, clips) with two drawn cards. What a card shows is handed from the box's own bars and letters, never judged.
  Only out of a fight: RD.Arm runs in none, and a pull takes every cover away on the spot. Nothing runs while nothing rolls. ]]
local ADDON, NS = ...
local RO, RD = {}, NS.RD
NS.RO = RO

RO.SECS = 0.25
RO.LEVEL = 60                                         -- over everything a box carries (signs, casts, kick, cures)
RO.pool, RO.n = {}, 0

local at
for i, s in ipairs(RD.SW) do if s.key == "smartlit" then at = i end end
table.insert(RD.SW, (at or #RD.SW) + 1, { key = "roll", group = "LOOK", name = "Boxes roll", layout = true,
    tip = "When people change places, the boxes roll over like a number. Never in a fight." })
-- each its own switch (28 Dec 2026, Arn: "all these switches that i clicked i think we make them toggels so people can cusotmise"); untouched = as "roll" was set when it was the one for all
table.insert(RD.SW, (at or #RD.SW) + 2, { key = "rollbars", group = "LOOK", name = "Buttons roll", layout = true,
    tip = "On the mini action bars: a better potion, another trinket, more water (+40) or a spell that is ready again rolls in." })
table.insert(RD.SW, (at or #RD.SW) + 3, { key = "rollkick", group = "LOOK", name = "Interrupt rolls in", layout = true,
    tip = "An enemy's cast bar and your interrupt drop into the row under the health. Off: they are just there. You can click them from the first moment either way." })
table.insert(RD.SW, (at or #RD.SW) + 4, { key = "trail", group = "LOOK", name = "Pale trail after a hit", layout = true,
    tip = "The health jumps to the truth at once. The piece they just lost stays pale and drains away, so you see how big the hit was." })

RO.PARTS = { rollbars = true, rollkick = true }
local sw = RD.Sw
function RD.Sw(key)
    if RO.PARTS[key] then
        local d = NS.DB and NS.DB()
        local mine = type(d) == "table" and type(d.radar) == "table" and d.radar.sw
        if type(mine) ~= "table" or mine[key] == nil then return RD.Sw("roll") end
    end
    return sw(key)
end
function RO.On(part) return NS.RU and NS.RU.On() and RD.Sw(part or "roll") and true or false end

--- How far a roll is after `t` seconds, 0 to 1: quick off, soft landing.
function RO.Ease(t)
    local p = 1 - math.min(1, math.max(0, t / RO.SECS))
    return 1 - p * p * p
end

local function handed(bar)
    if not bar then return nil end
    local okM, lo, hi = pcall(bar.GetMinMaxValues, bar)
    local okV, v = pcall(bar.GetValue, bar)
    local okC, r, g, b = pcall(bar.GetStatusBarColor, bar)
    return { okM and lo or 0, okM and hi or 1, okV and v or 0, okC and r or 1, okC and g or 1, okC and b or 1 }
end

--- What stands in this box now, as it is drawn; nil = nobody, or not a person's box.
function RO.Look(sp)
    local c, unit = sp.ru, sp.unit
    if not (c and unit) or sp.pair or not sp.heal:IsShown() then return nil end
    local ok, who = pcall(UnitGUID, unit)
    who = ok and NS.Plain(who) or nil
    local pretend = NS.Studio and NS.Studio.Who(unit)                 -- (the pretend party has no ids)
    if pretend then who = pretend.name end
    if not who then return nil end
    local t = sp.deckTag
    local tag = t and t.hold and t:IsShown() and t
    return { who = who, c = c, key = ("%d %d %d %d"):format(c.l, c.t, c.r, c.b), level = sp.heal:GetFrameLevel(),
             hp = handed(sp.en and sp.en.bar), pw = c.row and handed(sp.foot) or nil,
             name = tag and tag.text:IsShown() and tag.text:GetText() or "", x = tag and tag.nameX or 0,
             group = tag and tag.group:IsShown() and tag.group:GetText() or "" }
end

--- Before the deck is laid out: who stands where. nil = nothing to roll from.
function RO.Before()
    RO.Stop()
    RO.SmallStop()
    if not RO.On() or not (RD.frame and RD.frame:IsShown()) then return nil end
    local was, any = {}, nil
    for _, sp in ipairs(RD.spokes) do
        local l = RO.Look(sp)
        if l then was[l.key], any = l, true end
    end
    return any and was or nil
end

local function bar(card)
    local b = CreateFrame("StatusBar", nil, card)
    b:SetStatusBarTexture(NS.EN.TEX)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    return b
end
local function build(cover)
    local RU, card = NS.RU, CreateFrame("Frame", nil, cover)
    card.ground = card:CreateTexture(nil, "BACKGROUND")
    card.ground:SetAllPoints(card)
    RU.Fill(card.ground, RU.GROUND)
    card.hp, card.pw = bar(card), bar(card)
    RU.Fill(card.hp.bg, RU.LOST)
    RU.Fill(card.pw.bg, RU.FOOT)
    card.tag = CreateFrame("Frame", nil, card)
    card.back = card.tag:CreateTexture(nil, "BACKGROUND")
    RU.Fill(card.back, RU.GROUND)
    card.text, card.group = card.tag:CreateFontString(nil, "OVERLAY"), card.tag:CreateFontString(nil, "OVERLAY")
    card.text:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
    local g = RD.GTAG.col
    card.group:SetTextColor(g[1], g[2], g[3], 1)
    return card
end

local function give(b, v)
    b:SetShown(v ~= nil)
    if not v then return end
    pcall(b.SetMinMaxValues, b, v[1], v[2])
    pcall(b.SetValue, b, v[3])
    pcall(b.SetStatusBarColor, b, v[4], v[5], v[6], 1)
end

--- One card drawn as its box was: health, the bar under it, the name.
function RO.Dress(card, l, M)
    local RU, c, u = NS.RU, l.c, M.u
    card:SetSize((c.r - c.l) * u, (c.b - c.t) * u)
    local function put(b, top, foot)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -(top - c.t) * u)
        b:SetSize((c.r - c.l) * u, (foot - top) * u)
    end
    put(card.hp, c.t, c.life)
    if c.row then put(card.pw, c.row[2], c.row[4]) end
    give(card.hp, l.hp)
    give(card.pw, l.pw)
    put(card.tag, c.t, c.t + M.tag)
    card.tag:SetFrameLevel(card.hp:GetFrameLevel() + 1)
    RU.Letters(card.text, M, M.name)
    RU.Letters(card.group, M, M.name)
    card.text:SetText(l.name)
    card.group:SetText(l.group)
    card.text:ClearAllPoints()
    card.text:SetPoint("LEFT", card.tag, "LEFT", l.x, 0)
    card.group:ClearAllPoints()
    card.group:SetPoint("LEFT", card.tag, "LEFT", 4 * u, 0)
    card.back:ClearAllPoints()
    card.back:SetPoint("TOPLEFT", card.tag, "TOPLEFT", 0, 0)
    card.back:SetPoint("BOTTOMRIGHT", card.text, "BOTTOMRIGHT", 4 * u, -M.tag * u)
    card.back:SetShown(l.name ~= "" or l.group ~= "")
end

--- After it: every place somebody else stands in now rolls. Answers how many.
function RO.Roll(was)
    local RU = NS.RU
    local M = RU.sizes
    if not (was and M and RO.On()) then return 0 end
    for _, sp in ipairs(RD.spokes) do
        local l = RO.Look(sp)
        local old = l and was[l.key]
        if old and old.who ~= l.who then
            local n = RO.n + 1
            local cv = RO.pool[n]
            if not cv then
                cv = CreateFrame("Frame", nil, RD.frame)
                cv:SetClipsChildren(true)
                cv.old, cv.new = build(cv), build(cv)
                RO.pool[n] = cv
            end
            RO.n = n
            cv:SetFrameLevel(l.level + RO.LEVEL)
            RU.Put(cv, M, l.c.l, l.c.t, l.c.r, l.c.b)
            RO.Dress(cv.old, old, M)
            RO.Dress(cv.new, l, M)
            cv.tall, cv.u = l.c.b - l.c.t, M.u
            cv:Show()
        end
    end
    if RO.n > 0 then
        RO.t = 0
        RO.Draw(0)
        RO.driver:Show()
    end
    return RO.n
end

--- Every rolling place at share `p` of its way, on whole screen pixels.
function RO.Draw(p)
    for i = 1, RO.n do
        local cv = RO.pool[i]
        local down = math.floor(cv.tall * p + 0.5)
        cv.old:ClearAllPoints()
        cv.old:SetPoint("TOPLEFT", cv, "TOPLEFT", 0, -down * cv.u)
        cv.new:ClearAllPoints()
        cv.new:SetPoint("TOPLEFT", cv, "TOPLEFT", 0, (cv.tall - down) * cv.u)
    end
end
function RO.Tick(dt)
    RO.t = RO.t + dt
    if RO.t >= RO.SECS then return RO.Stop() end
    RO.Draw(RO.Ease(RO.t))
end
--- Done, or a pull: the covers go, the real boxes stand there.
function RO.Stop()
    if RO.n == 0 then return end
    for i = 1, RO.n do RO.pool[i]:Hide() end
    RO.n = 0
    RO.driver:Hide()
end

-- ------------------------------------------------------------------ the mini action bars
--[[ WHAT IS NEW ROLLS IN (28 Dec 2026, Arn: "instead of just appearing there now it rolls in and it has that little plus one thing
  ... when I switch trinkets ... the waters if I get water from a mage, usually they give me 40"). After the bars are dressed
  RO.Bars compares each button with what it was: another picture rolls in; more of the item it uses rolls in too and says how
  many came, green, RO.SAY seconds. A second stack while it still says so adds up. Fewer is never said. Nothing for the first look
  and for RO.QUIET seconds after a loading screen (the bags are still coming in). Mana Tide, the potion and a trinket ready again:
  the dark picture drops out, the bright one drops in, in a fight too - a plain cover, the button under it takes the click. ]]
RO.SMALL, RO.REST, RO.SAY, RO.QUIET = 0.13, 0.35, 2, 5
RO.GAIN = { 0.180, 0.902, 0.659 }                     -- art (the green of a gain)
RO.live, RO.seen, RO.quiet = {}, setmetatable({}, { __mode = "k" }), 0

local function now() return GetTime and GetTime() or 0 end
local function count(id)
    local f = C_Item and C_Item.GetItemCount or GetItemCount
    if not (id and f) then return nil end
    local ok, n = pcall(f, id)
    n = ok and NS.Plain(n) or nil
    return type(n) == "number" and n or nil
end

--- What a button shows now: the picture, what it stands for, and how many (a thing you use up).
function RO.Shows(b, kind)
    if kind == "totem" then return b.base and b.base.GetTexture and b.base:GetTexture() or nil, b.totem end
    if kind == "buff" then return b.picTex, b.picTex end
    if kind == "eat" then return b.picTex, b.eat.id, count(b.eat.id), true end
    if kind ~= "tool" then return nil end
    local uses = b == RD.potion or b == RD.fuel or b == RD.rations
    return b.shieldTex or b.iconTex, b.item or (not uses and (b.shieldTex or b.iconTex)) or nil, uses and count(b.item) or nil, uses
end

--- How many came: more of the same, or a better one while the last is still there. nil = none, or it only took its place.
function RO.Came(was, id, n)
    if not (n and n > 0) then return nil end
    if was.id == id then return was.n and n > was.n and n - was.n or nil end
    if was.id == nil or (count(was.id) or 0) > 0 then return n end
    return nil
end

--- After the bars were dressed: what is new since the last look rolls in. Answers how many.
function RO.Bars(set)
    local rolled, quiet = 0, now() < RO.quiet or not RO.On("rollbars")
    for _, g in ipairs(set) do
        for _, it in ipairs(g.items) do
            local b = it.b
            local tex, id, n, uses = RO.Shows(b, it.kind)
            local was = RO.seen[b] or (RO.looked and (it.kind == "tool" or it.kind == "eat") and {}) or nil      -- (a button that was not there before)
            if it.kind == "tool" or it.kind == "timer" or it.kind == "eat" then RO.Cover(b) end       -- (made now: ready again may come in a fight)
            local comes = not RO.seen[b] and RO.On("rollbars") and (RO.fresh or (it.kind == "eat" and not NS.EA.live))
            if comes then                                                 -- (you said yes to it, or walked in: it comes, nobody gave it)
                local face = tex or b.picTex or (b.pic and b.pic.GetTexture and b.pic:GetTexture())
                if RO.Pic(b, nil, face, nil, false) then rolled = rolled + 1 end
            elseif tex and was and not quiet and id then
                local gain = RO.Came(was, id, n)
                if (gain or was.id ~= id) and RO.Pic(b, was.tex, tex, gain, false) then rolled = rolled + 1 end
            end
            if id or not (was and uses) then RO.seen[b] = { tex = tex, id = id, n = n }
            else was.id, was.n = nil, nil end                        -- (none left: the next one is news)
        end
    end
    if not quiet then RO.looked = true end
    return rolled
end

local function arrow(host, u, px)                     -- a small arrow up, whole pixels: its head, then its stem
    for i = 0, 4 do
        local t = host:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(RO.GAIN[1], RO.GAIN[2], RO.GAIN[3], 1)
        t:SetSize((i < 3 and 1 + 2 * i or 1) * px * u, px * u)
        t:SetPoint("TOP", host, "TOP", 0, -(1 + i) * px * u)
    end
end
local function picture(host)
    local t = host:CreateTexture(nil, "ARTWORK")
    if t.SetTexCoord then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    return t
end

--- The cover of one button, made once, out of a fight.
function RO.Cover(b)
    if b.roll or (InCombatLockdown and InCombatLockdown()) then return b.roll end
    local RU = NS.RU
    local M = RU.sizes
    if not M then return nil end
    local cv = CreateFrame("Frame", nil, b)
    cv:SetAllPoints(b)
    cv.clip = CreateFrame("Frame", nil, cv)
    cv.clip:SetAllPoints(cv)
    cv.clip:SetClipsChildren(true)
    cv.ground = cv.clip:CreateTexture(nil, "BACKGROUND")
    cv.ground:SetAllPoints(cv.clip)
    RU.Fill(cv.ground, RU.GROUND)
    cv.old, cv.new = picture(cv.clip), picture(cv.clip)
    cv.say = CreateFrame("Frame", nil, cv)
    cv.say:SetAllPoints(cv)
    cv.back, cv.up = cv.say:CreateTexture(nil, "BACKGROUND"), CreateFrame("Frame", nil, cv.say)
    cv.text = cv.say:CreateFontString(nil, "OVERLAY")
    cv.text:SetTextColor(RO.GAIN[1], RO.GAIN[2], RO.GAIN[3], 1)
    RU.Fill(cv.back, RU.GROUND)
    local px = math.max(1, math.floor(M.k + 0.5))
    cv.up:SetSize(7 * px * M.u, 7 * px * M.u)
    cv.up:SetPoint("TOPRIGHT", cv.say, "TOPRIGHT", 0, 0)
    cv.up.back = cv.up:CreateTexture(nil, "BACKGROUND")
    cv.up.back:SetAllPoints(cv.up)
    RU.Fill(cv.up.back, RU.GROUND)
    arrow(cv.up, M.u, px)
    cv:Hide()
    b.roll = cv
    return cv
end

--- `new` rolls in over `old` on button `b`; `gain` = how many came; `dark` = the old one was dark (it was cooling).
function RO.Pic(b, old, new, gain, dark)
    local M = NS.RU.sizes
    local cv = M and RO.On("rollbars") and b:IsShown() and RO.Cover(b)
    if not (cv and new) then return false end
    local more = gain and cv.t and cv.gain and cv.id == new
    if more then gain = gain + cv.gain end
    cv.gain, cv.id = gain, new
    cv.say:SetShown(gain ~= nil)
    if gain then
        NS.RU.Letters(cv.text, M, NS.RU.LEAST)
        cv.text:SetText("+" .. gain)
        cv.text:ClearAllPoints()
        cv.text:SetPoint("BOTTOM", cv.say, "BOTTOM", 0, 0)
        cv.back:ClearAllPoints()
        cv.back:SetPoint("BOTTOMLEFT", cv.say, "BOTTOMLEFT", 0, 0)
        cv.back:SetPoint("BOTTOMRIGHT", cv.say, "BOTTOMRIGHT", 0, 0)
        cv.back:SetHeight((NS.RU.LEAST + 1) * M.u)
    end
    cv.stay = RO.SMALL + (gain and RO.SAY or RO.REST)
    if more then cv.t = RO.SMALL return true end
    if b.GetFrameLevel then cv:SetFrameLevel(b:GetFrameLevel() + 20) cv.clip:SetFrameLevel(b:GetFrameLevel() + 21) cv.say:SetFrameLevel(b:GetFrameLevel() + 22) end
    cv.wide, cv.tall, cv.u = b:GetWidth(), math.floor(b:GetHeight() / M.u + 0.5), M.u
    cv.old:SetTexture(old)
    cv.new:SetTexture(new)
    cv.old:SetAlpha(dark and NS.RU.REST or 1)
    cv.old:SetSize(cv.wide, cv.tall * M.u)
    cv.new:SetSize(cv.wide, cv.tall * M.u)
    cv.t = 0
    RO.PicDraw(cv, 0)
    cv:Show()
    RO.live[cv] = true
    RO.small:Show()
    return true
end
--- Ready again: Mana Tide, the potion, a trinket, a class cooldown (`tex` = its picture).
function RO.Ready(b, tex)
    tex = tex or (b and b.iconTex)
    if not (tex and b.ruKind and not b.absent) then return false end
    return RO.Pic(b, tex, tex, nil, true)
end

function RO.PicDraw(cv, p)
    local down = math.floor(cv.tall * p + 0.5)
    cv.old:ClearAllPoints()
    cv.old:SetPoint("TOPLEFT", cv.clip, "TOPLEFT", 0, -down * cv.u)
    cv.new:ClearAllPoints()
    cv.new:SetPoint("TOPLEFT", cv.clip, "TOPLEFT", 0, (cv.tall - down) * cv.u)
end

-- ------------------------------------------------------------------ the interrupt
--- THE INTERRUPT ROLLS IN (his pick): their target starts a cast, the cast bar and the kick's picture drop into the row under the
--- health from its top. The button is the whole row and takes the click from the first moment; only the drawing moves.
function RO.Row(sp)
    local c, M, row = sp.ru, NS.RU.sizes, sp.rowAt
    if not (c and M and row and sp.castRow and RO.On("rollkick")) then return false end
    sp.rowT = 0
    RO.RowDraw(sp, 0)
    RO.live[sp] = true
    RO.small:Show()
    return true
end
function RO.RowDraw(sp, p)
    local M, row, b = NS.RU.sizes, sp.rowAt, sp.castStrip
    local up = math.floor(M.foot * (1 - p) + 0.5) * M.u
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", RD.frame, "TOPLEFT", row[1], up - row[2])
    b:SetPoint("BOTTOMRIGHT", RD.frame, "TOPLEFT", row[3], up - row[4])
    if sp.kickPx then RD.KickFace(sp.bogey, sp.kickPx, up) end
end

--- One picture of everything small that rolls or still says its number.
function RO.SmallTick(dt)
    local any
    for x in pairs(RO.live) do
        if x.rowT then
            x.rowT = x.rowT + dt
            local p = math.min(1, x.rowT / RO.SMALL)
            RO.RowDraw(x, 1 - (1 - p) ^ 3)
            if p >= 1 then x.rowT = nil RO.live[x] = nil else any = true end
        else
            local was = x.t
            x.t = was + dt
            if x.t >= x.stay then
                x.t, x.gain = nil, nil
                x:Hide()
                RO.live[x] = nil
            else
                any = true
                if was < RO.SMALL then RO.PicDraw(x, 1 - (1 - math.min(1, x.t / RO.SMALL)) ^ 3) end
            end
        end
    end
    if not any then RO.small:Hide() end
end
--- Everything small at its end, now (the deck is laid out again).
function RO.SmallStop()
    for x in pairs(RO.live) do if x.rowT then x.rowT = RO.SMALL end end
    RO.SmallTick(0)
end

-- ------------------------------------------------------------------ the pale trail
RO.PALE = { 0.949, 0.906, 0.784 }                     -- art
--- THE PALE TRAIL (his pick): a second bar behind the health, the same numbers, but the client lets it glide after them. The
--- health itself never glides: it says the truth at once. A box that took another person starts level.
function RO.Trail(e, sp, mx, v)
    local ease = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
    local t = e.trail
    if not (ease and NS.RU and NS.RU.On() and RD.Sw("trail")) then
        if t then t:Hide() e.trailFor = nil end
        return false
    end
    if not t then
        if InCombatLockdown and InCombatLockdown() then return false end
        t = CreateFrame("StatusBar", nil, e.box)
        t:SetAllPoints(e.box)
        t:SetStatusBarTexture(NS.EN.TEX)
        t:SetStatusBarColor(RO.PALE[1], RO.PALE[2], RO.PALE[3], 1)
        t:SetFrameLevel(e.box:GetFrameLevel())          -- over the box's ground, under the health
        e.trail = t
    end
    local same = e.trailFor == sp.unit and not sp.pair
    e.trailFor = sp.unit
    t:Show()
    pcall(t.SetMinMaxValues, t, 0, mx)
    if same then pcall(t.SetValue, t, v, ease) else pcall(t.SetValue, t, v) end
    return same and "glides" or "level"
end

RO.driver = CreateFrame("Frame")
RO.driver:Hide()
RO.driver:SetScript("OnUpdate", function(_, dt) RO.Tick(dt) end)
RO.small = CreateFrame("Frame")
RO.small:Hide()
RO.small:SetScript("OnUpdate", function(_, dt) RO.SmallTick(dt) end)
RO.events = CreateFrame("Frame")
RO.events:RegisterEvent("PLAYER_REGEN_DISABLED")
RO.events:RegisterEvent("PLAYER_ENTERING_WORLD")
RO.events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then RO.quiet = now() + RO.QUIET else RO.Stop() end
end)
