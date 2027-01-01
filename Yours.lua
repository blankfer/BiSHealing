--[[ THE FRAMES YOUR OWN (28 Dec 2026, Arn: "people are sticklers about their frames so we make a whole thing where they can customize
  colors and all that stuff"). What classic's cells could do and the deck could not, on the new deck:
    num     nil / "lost" (health they still need, heals on the way taken off) / "pct": beside the name on its dark tag, never on
            the right of the health (Arn's rule: how much is missing must stay to be seen there)
    colour  nil = by class / "health" = green, amber, red by how hurt they are (the names take the class) / "own" = YO.own, yours
    ring    nil / "me" / "target": that name in gold. No ring: an edge on the deck always means "look here"
    hover   true = the box of whoever your mouse is on, anywhere on the screen, is lit
  Out of range (`/bish dim`) is one setting for both looks. All of it starts off: nobody's deck changes. The commands and the
  options' rows act on the look you are on (YO.Here), like show, hide and size do. Every number and every answer the game hides is
  handed on untouched. ]]
local _, NS = ...
local YO, RD, RU, FG = {}, NS.RD, NS.RU, NS.FG
NS.YO = YO

YO.GOLD = { 1, 0.820, 0.290 }                         -- art
YO.WASH = { 1, 1, 1, 0.16 }
YO.OK = { num = { lost = true, pct = true }, colour = { health = true, own = true }, ring = { me = true, target = true }, hover = { [true] = true }, depth = { low = true, deep = true } }
YO.READS = 0.55                                       -- how light a letter on the tag must be
-- the number's room, in letters' heights: "8.8K" and the gap before it, measured in the game's own letters (19 + 4 of 11, 22 + 4 of
-- 13). It was 2.9: "Kestra" stood as "Kes", for a place no number ever filled (the probe's pictures, 30 Dec 2026). "10.8K" and a
-- boss's "176K" still fit, into the tag's own margin.
YO.WIDE = { lost = 2.1, pct = 2.3 }

--- Is the new deck the look you are on?
function YO.Here() return RD.Picked() and RU.On() end
local function kept(make)
    local d = NS.DB and NS.DB()
    if type(d) ~= "table" then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    if type(d.radar.yours) ~= "table" then
        if not make then return {} end
        d.radar.yours = {}
    end
    return d.radar.yours
end
--- A setting now (nil = the deck's own way).
function YO.Get(key)
    local v = kept()[key]
    if YO.OK[key] and v ~= nil and YO.OK[key][v] then return v end
    return nil
end
local function part(x) return type(x) == "number" and x == x and math.max(0, math.min(1, x)) or nil end
--- Your own bar colour, or nil.
function YO.Own()
    local c = kept().own
    if type(c) ~= "table" then return nil end
    local r, g, b = part(c[1]), part(c[2]), part(c[3])
    return r and g and b and { r, g, b } or nil
end
--- Change one: anything it does not know = back to the deck's own way. `own` goes with colour "own".
function YO.Set(key, v, own)
    if not YO.OK[key] then return nil end
    local t = kept(true)
    if v == nil or not YO.OK[key][v] then v = nil end
    if type(own) == "table" then t.own = { own[1], own[2], own[3] } end
    if key == "colour" and v == "own" and not YO.Own() then v = nil end
    t[key] = v
    YO.Again()
    return YO.Get(key)
end
-- THE LETTERS AND THE OTHER COLOURS (28 Dec 2026, "Every colour" in the tablet). The deck's own stay in YO.OWN; yours are written into
-- the ruler's tables (RU.LOST, RU.POWER), so everything that paints with them follows without knowing.
YO.LETTERS = { least = 90, most = 140, step = 10 }                 -- % of the deck's own letters: out of a fight only (boxes are cut by it)
YO.TINTS = { lost = function() return RU.LOST end, mana = function() return RU.POWER[0] end, rage = function() return RU.POWER[1] end,
             energy = function() return RU.POWER[3] end }
YO.OWN = {}
for k, at in pairs(YO.TINTS) do local c = at() YO.OWN[k] = { c[1], c[2], c[3] } end
function YO.Letters()
    local v, L = tonumber(kept().letters), YO.LETTERS
    return v and math.max(L.least, math.min(L.most, math.floor(v + 0.5))) or 100
end
function YO.SetLetters(v)
    v = tonumber(v)
    kept(true).letters = v ~= 100 and v or nil                      -- (held inside the range where it is read)
    YO.Relay()
    return YO.Letters()
end
--- Laid out again: now, or when the fight is over.
function YO.Relay()
    if InCombatLockdown and InCombatLockdown() then RD.pending = true return "after" end
    if RD.Active() then RD.Arm() end
    return "now"
end
local function triple(c)
    if type(c) ~= "table" then return nil end
    local r, g, b = part(c[1]), part(c[2]), part(c[3])
    return r and g and b and { r, g, b } or nil
end
--- The colour now, and whether it is yours.
function YO.Tint(key)
    local own = YO.OWN[key]
    if not own then return nil end
    local c = triple(kept()[key])
    return c or own, c ~= nil
end
--- nil = the deck's own again. `quiet` = saved and worn, painted by the caller later (a colour wheel being turned).
function YO.SetTint(key, c, quiet)
    if not YO.OWN[key] then return nil end
    kept(true)[key] = triple(c)
    YO.Dye()
    if not quiet then YO.Again() end
    return YO.Tint(key)
end
--- Yours into the ruler's own tables (RU.Sizes asks at every layout: the save is there by then).
function YO.Dye()
    for key, at in pairs(YO.TINTS) do
        local to, c = at(), YO.Tint(key)
        to[1], to[2], to[3] = c[1], c[2], c[3]
    end
end
--- Everything back to the deck's own way.
function YO.Reset()
    local d = NS.DB and NS.DB()
    if type(d) == "table" and type(d.radar) == "table" then d.radar.yours, d.radar.boxH = nil, nil end
    YO.Dye()
    YO.Relay()
    YO.Again()
end
--- What a classic player has set, on the deck (for the day they move over: nothing they chose is lost). Never over a choice made here.
function YO.FromClassic(d)
    local t = kept(true)
    if t.num == nil and d.text ~= "off" then t.num = d.text == "percent" and "pct" or "lost" end
    if t.colour == nil and d.color == "health" then t.colour = "health" end
    if t.ring == nil then t.ring = d.ring == "target" and "target" or "me" end
    if t.hover == nil and d.hover ~= false then t.hover = true end
    YO.Again()
    return t
end

local function boxes() return RD.spokes or {} end
--- The deck laid out again (now, or after the fight: the number takes room from the name) and painted.
function YO.Again()
    if not (RU.On() and RD.Deck and RD.Deck()) then return false end
    for _, sp in ipairs(boxes()) do if sp.ru and sp.unit then RU.Name(sp) end end
    RD.PaintDeckBox()
    for _, sp in ipairs(boxes()) do if sp.ru and sp.unit and NS.EN then NS.EN.Paint(sp) end end
    YO.HoverAll()
    return true
end

-- ------------------------------------------------------------------ the number and the name, on the tag
--- The room the number takes on the tag, in screen pixels (0 = none).
function YO.Room(M)
    local n = YO.Get("num")
    return n and math.ceil(M.name * YO.WIDE[n]) or 0
end
--- Called after a name is put on its tag (Ruler.lua RU.Name): the number's label beside it, the dark ground under both, the colours.
function YO.Tag(sp, t, M)
    local n, fs = YO.Get("num"), t.num
    if n and not fs then
        fs = t.hold:CreateFontString(nil, "OVERLAY")
        fs:SetJustifyH("LEFT")
        fs:SetTextColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], 1)
        t.num = fs
    end
    if fs then
        fs:SetShown(n ~= nil)
        if n then
            RU.Letters(fs, M, M.name)
            fs:ClearAllPoints()
            if t.text:IsShown() then fs:SetPoint("LEFT", t.text, "RIGHT", 4 * M.u, 0) else fs:SetPoint("LEFT", t.hold, "LEFT", t.nameX, 0) end
        end
    end
    if (n ~= nil) ~= (t.numOn == true) then
        t.numOn = n ~= nil or nil
        t.back:ClearAllPoints()
        t.back:SetPoint("TOPLEFT", t.hold, "TOPLEFT", 0, 0)
        if n then t.back:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 4 * M.u, -M.tag * M.u)
        elseif t.text:IsShown() then t.back:SetPoint("BOTTOMRIGHT", t.text, "BOTTOMRIGHT", 4 * M.u, -M.tag * M.u)
        else t.back:SetPoint("BOTTOMRIGHT", t.hold, "BOTTOMLEFT", (t.ru.lead + 6) * M.u, 0) end
    end
    if n then t:Show() t.back:Show() end
    YO.Mark(sp)
end
--- The number: with every health event. A dead one has none.
function YO.Num(sp, dead)
    local t = sp.deckTag
    local fs = t and t.num
    if not (fs and t.numOn) then return false end
    local n, done = YO.Get("num"), false
    if not dead and n == "lost" then done = FG.PaintMissing(fs, sp.unit)
    elseif not dead and n == "pct" then done = FG.PaintPercent(fs, sp.unit) end
    if not done then fs:SetText("") end
    return done
end
--- A class's colour as letters on the dark tag: the dark ones (a shaman's blue) lighter, so they read.
function YO.Ink(c)
    if not c then return nil end
    local light = 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3]
    if light >= YO.READS then return c end
    local k = (YO.READS - light) / (1 - light)
    return { c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k }
end
--- The name's colour: gold for you or your target (whichever you picked), the class while the bar says how hurt they are.
function YO.Mark(sp)
    local t = sp.deckTag
    if not (t and t.text and sp.unit) then return nil end
    local c, who = RU.INK, YO.Get("ring")
    if YO.Get("colour") and UnitClass then
        local ok, _, cls = pcall(UnitClass, sp.unit)
        c = ok and YO.Ink(FG.CLASS_COLOR[NS.Plain(cls) or ""]) or c
    end
    if who == "me" and NS.IsPlayer and NS.IsPlayer(sp.unit) == true then c = YO.GOLD
    elseif who == "target" and not sp.pair and UnitIsUnit then
        local ok, same = pcall(UnitIsUnit, sp.unit, "target")
        if ok and NS.Secret and NS.Secret(same) then
            local pick, G = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean, YO.GOLD
            if pick then
                local o1, r = pcall(pick, same, G[1], c[1])
                local o2, g = pcall(pick, same, G[2], c[2])
                local o3, b = pcall(pick, same, G[3], c[3])
                if o1 and o2 and o3 and pcall(t.text.SetTextColor, t.text, r, g, b, 1) then return "secret" end
            end
        elseif ok and (same == true or same == 1) then c = YO.GOLD end
    end
    t.text:SetTextColor(c[1], c[2], c[3], 1)
    return c
end
function YO.Marks()
    if YO.Get("ring") ~= "target" or not RU.On() then return 0 end
    local n = 0
    for _, sp in ipairs(boxes()) do if sp.ru and sp.unit and not sp.pair then n = n + 1 YO.Mark(sp) end end
    return n
end

-- ------------------------------------------------------------------ the bar
--- The bar's colour in place of the class's, for Engineer.lua's EN.Paint: true = painted; a colour = use this one.
function YO.Colour(sp, e, pet)
    local how = YO.Get("colour")
    if how == "own" then return YO.Own() end
    if how == "health" and not pet then
        e.bar.unit, e.bar.bar = sp.unit, e.bar              -- (the grid's own painter takes a cell: a bar and its person)
        return FG.PaintByHealth(e.bar) or nil
    end
    return nil
end

-- ------------------------------------------------------------------ the mouse
--- One box lit or not: a hidden answer goes to the client, which picks the alpha.
function YO.Hover(sp, over)
    local p = sp.deckPlate
    if not p then return false end
    local w = p.light
    local same
    if over and sp.unit then
        local ok, yes = pcall(UnitIsUnit, sp.unit, "mouseover")
        if ok then same = yes end
    end
    local hidden = NS.Secret and NS.Secret(same)
    if not hidden and not (same == true or same == 1) then
        if w then w:Hide() end
        return false
    end
    if not w then
        w = CreateFrame("Frame", nil, p.mateHold or p)      -- (over the bar, no mouse: every click still heals)
        w:SetAllPoints(sp.heal)
        w:EnableMouse(false)
        local t = w:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints(w)
        t:SetColorTexture(YO.WASH[1], YO.WASH[2], YO.WASH[3], YO.WASH[4])
        p.light = w
    end
    w:Show()
    if hidden then
        if not pcall(w.SetAlphaFromBoolean, w, same, 1, 0) then w:Hide() return false end
        return "secret"
    end
    w:SetAlpha(1)
    return true
end
function YO.HoverAll()
    if not RU.On() then return false end
    local over = false
    if YO.Get("hover") and UnitExists and UnitIsUnit then
        local ok, there = pcall(UnitExists, "mouseover")
        over = ok and NS.Plain(there) and true or false
    end
    if not over and not YO.lit then return false end
    YO.lit = over
    for _, sp in ipairs(boxes()) do if sp.ru and sp.unit then YO.Hover(sp, over) end end
    return over
end
local all = FG.HoverAll                                  -- (the grid's watch: when the mouse lands on somebody, and when it leaves)
function FG.HoverAll(...)
    YO.HoverAll()
    return all(...)
end
YO.events = CreateFrame("Frame")
pcall(YO.events.RegisterEvent, YO.events, "PLAYER_TARGET_CHANGED")
YO.events:SetScript("OnEvent", function() YO.Marks() end)

-- ------------------------------------------------------------------ the commands: on the look you are on
local DO, say = NS.DO, NS.Print
local function here(name, f)
    local classic = DO[name]
    DO[name] = function(how)
        if YO.Here() then return f(how) end
        return classic(how)
    end
end
local NEXT = { none = "lost", lost = "pct", pct = "off" }
here("number", function(how)
    if how == "%" or how == "percent" then how = "pct" elseif how == "missing" then how = "lost" end
    if how ~= "lost" and how ~= "pct" and how ~= "off" then how = NEXT[YO.Get("num") or "none"] end
    local now = YO.Set("num", how)
    say(now == "lost" and "beside each name: the health they still need" or now == "pct" and "beside each name: their health in %" or "no number on the deck")
    return now or "off"
end)
here("colour", function(on)
    if on == nil then on = YO.Get("colour") ~= "health" end
    local now = YO.Set("colour", on and "health" or nil)
    say(now and "bars coloured by health - green, amber, red" or "bars in class colours")
    return now or "class"
end)
here("ring", function(how)
    if how ~= "me" and how ~= "target" and how ~= "off" then how = YO.Get("ring") == "target" and "me" or "target" end
    local now = YO.Set("ring", how)
    say(now == "target" and "your target's name is gold" or now == "me" and "your own name is gold" or "no gold name")
    return now or "off"
end)
here("hover", function(how)
    local on
    if how == "on" or how == true then on = true elseif how == "off" or how == false then on = false else on = not YO.Get("hover") end
    YO.Set("hover", on or nil)
    say(on and "the box your mouse is on lights up" or "no light for your mouse")
    return on
end)
--- For the options' rows: the deck's values in classic's words while you are on it, else `d` itself.
function YO.View(d)
    if not YO.Here() then return d end
    local n = YO.Get("num")
    return { text = n == "pct" and "percent" or n == "lost" and "missing" or "off", color = YO.Get("colour") == "health" and "health" or "class",
             ring = YO.Get("ring") or "off", hover = YO.Get("hover") == true }
end
