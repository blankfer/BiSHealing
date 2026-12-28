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
table.insert(RD.SW, (at or #RD.SW) + 1, { key = "roll", group = "LOOK", name = "Boxes roll to a new order", layout = true,
    tip = "When the order changes, the boxes that change roll over like a number, a quarter of a second. Never in a fight." })

function RO.On() return NS.RU and NS.RU.On() and RD.Sw("roll") and true or false end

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

RO.driver = CreateFrame("Frame")
RO.driver:Hide()
RO.driver:SetScript("OnUpdate", function(_, dt) RO.Tick(dt) end)
RO.events = CreateFrame("Frame")
RO.events:RegisterEvent("PLAYER_REGEN_DISABLED")
RO.events:SetScript("OnEvent", RO.Stop)
