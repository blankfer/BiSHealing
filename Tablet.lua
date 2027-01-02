--[[ THE TABLET (28 Dec 2026): ONE WINDOW FOR EVERYTHING IN HEALING. Arn: "people are sticklers about their frames so we make a whole thing where they can customize
  colors and all that stuff when we make a new options window and a new binds window"; his picks of https://claude.ai/artifact/Fyq7SKp9QZZEg8z7NG6PGu: words at the
  side, a click is set by pressing it on a box. Mine where he left it open: the pretend party stands in the window, a few good looks come first.
    Ten pages (29 Dec 2026, sorted the way the game sorts its own options), a search on top, what is rare under "More", BELOW it (30 Dec: it opened above the key and nobody
                    saw what came). What can be pressed stands up as a key, what only tells you something lies deep (TB.Key, well). WHAT stands on them is one list: Pages.lua.
    Your clicks     every button of the mouse by name, what it may do beside it; or press the box the way you want to click (Mouse.lua's binds)
    Share           a page behind General: the line that carries how yours is set
  It keeps nothing of its own but its place: every press goes through the setters the old windows use. They stay until this one was seen working.
  Look, keys and letters are the family's (Libs\BiSKit\Glass.lua). NOTHING SECURE IN HERE. Never in a fight: it goes when one starts and does not open in one.
  `/bish tablet`. TB.Lines(page) = what a list holds; TB.Act(line) = what a press on one does: the suite presses the same. ]]
local _, NS = ...
local TB, RD, RU, FG = {}, NS.RD, NS.RU, NS.FG
NS.TB = TB

TB.W, TB.H, TB.NAV, TB.SIDE = 800, 560, 146, 252                 -- 1.43 to 1
TB.FIND = 150                                                     -- the search box
TB.ROW, TB.ROWS = 30, 14                                          -- a line of a list; how many stand on a page
TB.PAGES = { { key = "frames", word = "Frames" }, { key = "layout", word = "Layout" }, { key = "clicks", word = "Your clicks" }, { key = "controls", word = "Controls" }, { key = "bars", word = "Action bars" },
             { key = "buffs", word = "Buffs and debuffs" }, { key = "combat", word = "Combat" }, { key = "sound", word = "Power Word: Sense", sub = "How do you want to be told?" }, { key = "connected", word = "Connected" },
             { key = "general", word = "General" } }
--- Pages behind one of them: the word on top, and whose key at the side stays lit.
TB.BEHINDS = { share = { "Share", "general" }, find = { "Search" }, trinkets = { "Your trinkets", "bars" } }
--- What the older words open: the page, and what stands open on it.
TB.DOORS = { cues = { "buffs" }, buffs = { "buffs", "watch" } }
TB.more = {}                                                      -- the pages whose rare settings are shown
TB.query = ""
function TB.PageWord(key)
    for _, page in ipairs(TB.PAGES) do if page.key == key then return page.word end end
    return TB.BEHINDS[key] and TB.BEHINDS[key][1] or ""
end
TB.LOOKS = { { key = "class", word = "Class colours", bars = { { 0.78, 0.61, 0.43 }, { 0.00, 0.44, 0.87 }, { 0.67, 0.83, 0.45 }, { 1, 1, 1 } } },                          -- art
             { key = "health", word = "By health", bars = { { 0.18, 0.75, 0.44 }, { 0.85, 0.70, 0.23 }, { 0.82, 0.28, 0.24 }, { 0.18, 0.75, 0.44 } } },                     -- art
             { key = "calm", word = "Calm", own = { 0.302, 0.498, 0.471 } }, { key = "strong", word = "Strong", own = { 0.224, 1, 0.620 } } }                               -- art
TB.COLOURS = { { "lost", "Lost health" }, { "mana", "Mana" }, { "rage", "Rage" }, { "energy", "Energy" } }

local function fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function glass() local T = _G.BiSTheme return T and T.Glass and T.Glass.Window and T.Glass or nil end
local function radar() local d = NS.DB() d.radar = type(d.radar) == "table" and d.radar or {} return d.radar end

-- ------------------------------------------------------------------ your frames
--- The look that is on: a key of TB.LOOKS, "own" (a colour of yours that is none of them).
function TB.Look()
    local how = NS.YO.Get("colour")
    if how ~= "own" then return how or "class" end
    local c = NS.YO.Own()
    for _, l in ipairs(TB.LOOKS) do
        if l.own and math.abs(l.own[1] - c[1]) + math.abs(l.own[2] - c[2]) + math.abs(l.own[3] - c[3]) < 0.02 then return l.key end
    end
    return "own"
end
function TB.SetLook(key)
    for _, l in ipairs(TB.LOOKS) do
        if l.key == key then
            if l.own then NS.YO.Set("colour", "own", l.own) else NS.YO.Set("colour", key == "health" and key or nil) end
        end
    end
    TB.Paint()
    return TB.Look()
end
function TB.Colour(key)
    if key == "own" then return NS.YO.Own() or { 0.00, 0.44, 0.87 } end     -- art
    return (NS.YO.Tint(key))
end
--- A colour of yours. While the wheel is turned the pretend party follows at once, the real deck a moment later (TB.LATER).
TB.LATER = 0.15
function TB.SetColour(key, c)
    if key == "own" then NS.YO.Set("colour", "own", c) else NS.YO.SetTint(key, c, true) end
    TB.Party()
    if TB.soon then return end
    TB.soon = true
    local function go() TB.soon = nil NS.YO.Again() TB.Paint() end
    if C_Timer and C_Timer.After then C_Timer.After(TB.LATER, go) else go() end
end
--- The game's own colour wheel over a colour of ours. Cancel puts it back.
function TB.Wheel(key)
    local F = _G.ColorPickerFrame
    if not (F and F.SetupColorPickerAndShow) then TB.Say("The game's colour wheel is not there.") return false end
    local was = TB.Colour(key)
    local how, own = NS.YO.Get("colour"), NS.YO.Own()
    local mine = key ~= "own" and select(2, NS.YO.Tint(key))
    local turned                                                            -- (the wheel tells its first colour as it opens: that is nobody's choice)
    F:SetupColorPickerAndShow({ r = was[1], g = was[2], b = was[3], hasOpacity = false,
        swatchFunc = function()
            local r, g, b = F:GetColorRGB()
            if not turned and math.abs(r - was[1]) + math.abs(g - was[2]) + math.abs(b - was[3]) < 0.01 then return end
            turned = true
            TB.SetColour(key, { r, g, b })
        end,
        cancelFunc = function()
            if not turned then return end
            if key == "own" then NS.YO.Set("colour", how, own) TB.Paint() else NS.YO.SetTint(key, mine and was or nil) TB.Paint() end
        end })
    return true
end

-- ------------------------------------------------------------------ your clicks
TB.SAYS = { left = "left click", right = "right click", middle = "wheel click", wheelup = "wheel up", wheeldown = "wheel down", button4 = "thumb 1", button5 = "thumb 2" }
TB.side, TB.got = "", nil                                         -- "" a friend, FM.HARM an enemy; what you pressed: { mod, slot }
local function first(s) return s:sub(1, 1):upper() .. s:sub(2) end
--- "Shift + left click".
function TB.Words(mod, slot) return first((mod ~= "" and mod:gsub("%-", "") .. " + " or "") .. (TB.SAYS[slot] or slot)) end
--- Which modifier is held: one, as the binds have it.
function TB.Mod()
    if IsShiftKeyDown and IsShiftKeyDown() then return "shift-" end
    if IsControlKeyDown and IsControlKeyDown() then return "ctrl-" end
    if IsAltKeyDown and IsAltKeyDown() then return "alt-" end
    return ""
end
--- You pressed that click: the next spell you press goes on it.
function TB.Press(slot, mod)
    if not TB.SAYS[slot or ""] then return nil end
    TB.mod = mod or TB.Mod()
    local g = TB.got
    if g and g[1] == TB.mod and g[2] == slot then TB.got = nil else TB.got = { TB.mod, slot } end          -- (a second press lets go of it)
    TB.Paint()
    return TB.got
end
local function after()
    NS.FM.Apply()
    local w = NS.FM.win
    if w and w.Refresh and w:IsShown() then w:Refresh() end
    TB.Paint()
end
--- That click does this from now on (nil = nothing any more). A booster goes in front of the heal that is there (FM.Landing).
function TB.Bind(cast)
    local FM, g = NS.FM, TB.got
    if not g then return false end
    if fight() then TB.Say("After the fight.") return false end
    local key = TB.side .. g[1]
    if cast then FM.Set(key, g[2], FM.Landing(key, g[2], cast)) else FM.Clear(key, g[2]) end
    after()
    TB.Say(TB.Words(g[1], g[2]) .. (cast and ": " .. TB.CastWords(FM.Get(key, g[2])) or " is free again") .. ".")
    return true
end
--- What the cursor carries (a spell or a macro out of the book), onto a click.
function TB.Drop(mod, slot)
    local spell = NS.FM.CursorSpell()
    if not spell then return false end
    if mod then TB.got = { mod, slot } end
    local done = TB.Bind(spell)
    if done and ClearCursor then ClearCursor() end
    TB.got = nil
    if done then TB.Paint() end
    return true                                                       -- (the hand was full: in a fight it says why, and is no press)
end
function TB.Rank(mod, slot)
    if fight() then TB.Say("After the fight.") return nil end
    local new = NS.FM.CycleRank(TB.side .. mod, slot)
    after()
    return new
end
--- Every click that does something, in the order of the hand: { mod, slot, cast }.
function TB.Binds()
    local out = {}
    for _, m in ipairs(NS.FM.MODS) do
        for _, s in ipairs(NS.FM.SLOTS) do
            local cast = NS.FM.Get(TB.side .. m.key, s.key)
            if cast then out[#out + 1] = { kind = "bind", mod = m.key, slot = s.key, cast = cast, name = TB.Words(m.key, s.key), says = NS.FM.CallWords(cast, s) } end
        end
    end
    return out
end
--- What you may pick for it: your spells, then the pings (a friend's box).
function TB.Choices()
    local FM, out = NS.FM, {}
    for _, s in ipairs(FM.Palette(TB.side == "" and FM.PALETTE or FM.HARM_PALETTE)) do
        out[#out + 1] = { cast = FM.Cast(s.name, s.rank), name = s.name, icon = TB.Icon(s.name) }
    end
    if TB.side == "" then
        for _, p in ipairs(FM.PINGS) do
            local atlas = FM.PingAtlas(p.key)
            if atlas then out[#out + 1] = { cast = FM.PingBind(p.key), name = "Ping: " .. p.word, atlas = atlas } end
        end
    end
    return out
end
function TB.Icon(cast)
    local FM = NS.FM
    if FM.MacroOf(cast) then
        local ok, _, tex = pcall(GetMacroInfo or function() end, FM.MacroOf(cast))
        return ok and tex or nil
    end
    local _, _, heal = FM.Front(cast)
    local name = FM.Split(heal or cast)
    local fn = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
    local ok, tex = pcall(fn or function() end, name)
    return ok and tex or nil
end

-- ------------------------------------------------------------------ the lists
--- Is a switch line on?
function TB.IsOn(l) if l.get then return l.get() end return RD.Sw(l.key) end
--- Do it, and keep what it would have written in the chat: the window says it at its foot. Answers what the setter answered, else those words.
local function quiet(fn, ...)
    local words
    NS.hush = function(text) words = text end
    local fine, why = pcall(fn, ...)
    NS.hush = nil
    if not fine then error(why, 0) end
    return type(why) == "string" and why or words and first((words:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) or nil
end
--- The knob of a switch line: on, or off.
function TB.Flip(l)
    if fight() then TB.Say("After the fight.") return false end
    local why
    if l.set then why = quiet(l.set, not TB.IsOn(l)) else RD.SetSw(l.key, not RD.Sw(l.key)) end
    TB.Paint()
    TB.Say(type(why) == "string" and why or l.tip)
    return true
end
--- A press on a line. `i` = which of its keys (an order's word, 3 and 4 = a number's - and +), `row` = the line on the screen.
function TB.Act(l, i, row)
    local why
    local was, more = TB.open, TB.more[TB.page or ""]
    local p = TB.f and TB.f.pages[TB.page or ""]
    local stood = {}
    for _, q in ipairs(p and p.list and p.list.lines or {}) do stood[q.key or q.name] = true end
    TB.lit = nil
    if l.kind == "bind" then
        if not TB.Drop(l.mod, l.slot) then TB.mod, TB.got = l.mod, { l.mod, l.slot } end
    elseif fight() then TB.Say("After the fight.") return false
    elseif l.kind == "switch" and not l.act then return TB.Flip(l)
    elseif l.kind == "order" then RU.MoveTotem(l.words[i or 1].slot)
    elseif l.kind == "step" then
        if i ~= 3 and i ~= 4 then return false end
        why = quiet(l.by, i == 3 and -1 or 1)
    elseif l.act then why = quiet(l.act, row)
    else return false end
    if TB.open ~= was then TB.Reveal() elseif TB.more[TB.page or ""] and not more then TB.Reveal("more") end
    TB.was = (TB.open ~= was or TB.more[TB.page or ""] ~= more) and stood or nil                     -- (what is new on the page rolls in, once)
    TB.Paint()
    TB.was = nil
    if type(why) == "string" then TB.Say(why) end
    return true
end

-- ------------------------------------------------------------------ the window
local G
TB.HINT = { "Point at a setting to read what it does.", clicks = "Drag a spell onto a click, or press the click and then the spell. Right-click takes it off.", share = "",
            trinkets = "Drag them. Out of a fight the first one that is ready goes on. The same one may stand on both sides. Right-click takes it out." }
function TB.Say(text)
    local f = TB.f
    if f then f.note:SetText(text and text ~= "" and text or TB.HINT[TB.page] or TB.HINT[1]) end
end
local function text(p, size, name, x, y, w, o)
    local s = G.Text(p, size, name, o or { how = "LEFT" })
    s:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    if w then s:SetWidth(w) end
    return s
end
--- What a line under the mouse says, at the foot of the page.
local function tells(b, tip)
    b:HookScript("OnEnter", function(self) TB.Say(type(tip) == "function" and tip(self) or tip) end)
    b:HookScript("OnLeave", function() TB.Say("") end)
end
-- ------------------------------------------------------------------ KEYS YOU CAN PRESS (30 Dec 2026)
-- Arn: "the button making it feel more tactile is made it like 10 times better. For the setting think of it the same way, the look and feel".
-- The deck's rule (RU.Key) in this window: WHAT STANDS UP CAN BE PRESSED, WHAT LIES DEEP ONLY TELLS YOU SOMETHING. A key is a cap on a dark foot; pressed it goes
-- down, and what is picked or open stays down. Nothing secure here, so the cap really moves. The colours are mixed from the look that is on, by day and by night.
TB.FOOT, TB.PUSH = 3, 2                                            -- how high a cap stands, how far a press takes it
local WORN = setmetatable({}, { __mode = "k" })
local function mix(a, b, t) return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t end
local BLACK, WHITE = { 0, 0, 0 }, { 1, 1, 1 }                      -- art
--- The colour of a part: "cap", "over" (the mouse on it), "foot", "light" (its upper edge), "well", "shade" (a well's upper edge), and the picked key's four.
function TB.Shade(part)
    local g, ink, fill = { G.rgb("ground") }, { G.rgb("ink") }, { G.rgb("fill") }
    local day = g[1] + g[2] + g[3] > 1.5
    if part == "cap" then if day then return 1, 1, 1 end return mix(g, ink, 0.17)
    elseif part == "over" then return mix(g, ink, day and 0.04 or 0.25)
    elseif part == "foot" then return mix(g, ink, day and 0.30 or 0.08)
    elseif part == "light" then if day then return 1, 1, 1 end return mix(g, ink, 0.36)
    elseif part == "well" then return mix(g, ink, day and 0.08 or 0.065)
    elseif part == "shade" then if day then return mix(g, ink, 0.22) end return mix(g, BLACK, 0.6)
    elseif part == "fill" then return fill[1], fill[2], fill[3]
    elseif part == "fillover" then return mix(fill, WHITE, 0.12)
    elseif part == "fillfoot" then return mix(fill, BLACK, 0.45)
    elseif part == "filllight" then return mix(fill, WHITE, 0.35) end
end
local function wear(o, part)
    WORN[o] = part
    local r, g, b = TB.Shade(part)
    o:SetColorTexture(r, g, b, 1)
    return o
end
--- Another look, or the day turned to night: all of them again.
function TB.Dress() for o, part in pairs(WORN) do wear(o, part) end end
--- A place that lies deep: `r` = its corner (nil = square).
local function well(f, r)
    f.well = wear(r and G.Rounded(f, "BACKGROUND", r) or f:CreateTexture(nil, "BACKGROUND"), "well")
    f.well:SetAllPoints(f)
    f.lip = wear(f:CreateTexture(nil, "BORDER"), "shade")
    f.lip:SetPoint("TOPLEFT", f, "TOPLEFT", r or 0, 0) f.lip:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(r or 0), 0) f.lip:SetHeight(1)
    return f
end
local CHEV = { down = { { -4, 2, 0, -2 }, { 0, -2, 4, 2 } }, up = { { -4, -2, 0, 2 }, { 0, 2, 4, -2 } }, next = { { -2, 4, 2, 0 }, { 2, 0, -2, -4 } } }
--- A key. o = { word, w, h, size, fit = as wide as its word, left = the word at its left, kind = "card" or "fill", fn }.
function TB.Key(parent, o)
    local b = CreateFrame("Button", nil, parent)
    local r = 7
    b:SetSize(o.w or 80, o.h or 28)
    b.foot = G.Rounded(b, "BACKGROUND", r)
    local face = CreateFrame("Frame", nil, b)
    b.face = face
    if face.EnableMouse then face:EnableMouse(false) end
    b.ground = G.Rounded(face, "BACKGROUND", r)
    b.light = face:CreateTexture(nil, "ARTWORK")
    b.light:SetPoint("TOPLEFT", face, "TOPLEFT", r - 2, 0) b.light:SetPoint("TOPRIGHT", face, "TOPRIGHT", 2 - r, 0) b.light:SetHeight(1)
    b.word = G.Text(face, o.size or 13, "ink", { how = o.left and "LEFT" or "CENTER" })
    b.word:SetPoint(o.left and "LEFT" or "CENTER", face, o.left and "LEFT" or "CENTER", o.left and 10 or 0, 0)
    local function place()
        local down = b.stay or b.down
        local at = down and TB.PUSH or 0
        face:ClearAllPoints()
        face:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -at) face:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, TB.FOOT - at)
        b.light:SetShown(not down)
    end
    local function colour()
        local f = b.kind == "fill"
        wear(b.ground, f and (b.over and "fillover" or "fill") or b.over and "over" or "cap")
        wear(b.foot, f and "fillfoot" or "foot") wear(b.light, f and "filllight" or "light")
        G.Wear(b.word, "ink", f and "onFill" or b.dull and "dim" or "ink")
        for _, l in ipairs(b.lines or {}) do G.Wear(l, "tint", f and "onFill" or "ink") end
    end
    --- "fill" = the one that is picked; `dull` = its word says that there is nothing.
    function b:Kind(kind, dull)
        kind = kind == "fill" and "fill" or "card"
        if self.kind == kind and self.dull == (dull or nil) then return end
        self.kind, self.dull = kind, dull or nil
        colour()
    end
    --- It stays down: picked, or what it opens is open.
    function b:Stay(on) if (self.stay or false) ~= (on and true or false) then self.stay = on and true or nil place() end end
    function b:Press(on)
        if (self.down or false) == (on and true or false) then return end
        self.down = on and true or nil
        place()
        if on and NS.PS and NS.PS.Click then NS.PS.Click() end
    end
    function b:Say(word)
        if self.said == word then return end
        self.said = word
        self.word:SetText(word)
        if o.fit then G.fits[self] = o.w or 0 self:Room() end
    end
    function b:Room() self:SetWidth(math.max(o.w or 0, math.ceil(self.word:GetStringWidth() or 0) + 24)) end
    --- A small arrow at its right: "down" (it opens under it), "up" (it is open), "next" (it goes to another page), nil.
    function b:Chev(way)
        if self.way == way then return end
        self.way = way
        self.lines = self.lines or {}
        for i = 1, 2 do
            local l = self.lines[i]
            if not l and way then
                l = face:CreateLine(nil, "OVERLAY")
                l:SetTexture(G.WHITE) l:SetThickness(1.5)
                self.lines[i] = l
            end
            if l then l:SetShown(way ~= nil) end
            if way then local p = CHEV[way][i] l:SetStartPoint("RIGHT", face, p[1] - 14, p[2]) l:SetEndPoint("RIGHT", face, p[3] - 14, p[4]) end
        end
        colour()
    end
    b:SetScript("OnEnter", function(self) self.over = true colour() end)
    b:SetScript("OnLeave", function(self) self.over = nil colour() end)
    b:SetScript("OnMouseDown", function(self) self:Press(true) end)
    b:SetScript("OnMouseUp", function(self) self:Press(false) end)
    b:SetScript("OnHide", function(self) self.over = nil self:Press(false) colour() end)
    if o.fn then b:SetScript("OnClick", o.fn) end
    b:Kind(o.kind)
    b:Say(o.word or "")
    place()
    return b
end
--- What just came is brought in: from a little under its place, one line after the other. Off with "Animations".
function TB.RollIn(f, i)
    if not (RD.Sw("roll") and f.CreateAnimationGroup) then return false end
    if not f.come then
        local ok, g = pcall(f.CreateAnimationGroup, f)
        if not (ok and g) then return false end
        local under, up, a = g:CreateAnimation("Translation"), g:CreateAnimation("Translation"), g:CreateAnimation("Alpha")
        under:SetOffset(0, -8) under:SetDuration(0) under:SetOrder(1)
        up:SetOffset(0, 8) up:SetOrder(2)
        a:SetFromAlpha(0) a:SetToAlpha(1) a:SetOrder(2)
        f.come, f.comeUp, f.comeIn = g, up, a
    end
    f.come:Stop()
    local secs = 0.12 + math.min(i or 0, 8) * 0.02
    f.comeUp:SetDuration(secs) f.comeIn:SetDuration(secs)
    f.come:Play()
    return true
end
TB.BUILD = {}
TB.PAINT = {}

--- A list that rolls with the wheel or by its grip: `rows` lines of TB.Lines(page), the rest under them.
local function list(p, page, y, rows, w)
    local L = CreateFrame("Frame", nil, p)
    L:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y) L:SetSize(w, rows * TB.ROW)
    L.at, L.rows, L.n, L.page = 0, {}, rows, page
    L:EnableMouseWheel(true)
    L:SetScript("OnMouseWheel", function(self, d) self.at = self.at - d * 3 self:Paint() end)
    -- how much more there is: a groove with a grip in it
    local rail = CreateFrame("Frame", nil, L)
    L.rail = well(rail, 4)
    rail:SetPoint("TOPRIGHT", L, "TOPRIGHT", 2, 0) rail:SetPoint("BOTTOMRIGHT", L, "BOTTOMRIGHT", 2, 0) rail:SetWidth(10)
    L.thumb = TB.Key(rail, { w = 10, h = 40 })
    --- The grip `far` points lower (or higher) than it was taken at.
    function L:Slide(from, far)
        local most, free = math.max(0, #self.lines - self.n), self:GetHeight() - self.thumb:GetHeight()
        if most == 0 or free <= 0 then return end
        self.at = math.floor(from + far * most / free + 0.5)
        self:Paint()
    end
    local function cursor() local _, cy = GetCursorPosition() return cy / math.max(0.01, L:GetEffectiveScale()) end
    L.thumb:HookScript("OnMouseDown", function(self)
        local y0, at0 = cursor(), L.at
        self:SetScript("OnUpdate", function() L:Slide(at0, y0 - cursor()) end)                     -- cost: only while the grip is held
    end)
    for _, s in ipairs({ "OnMouseUp", "OnHide" }) do L.thumb:HookScript(s, function(self) self:SetScript("OnUpdate", nil) end) end
    local function row(i)
        local b = CreateFrame("Button", nil, L)
        b:SetPoint("TOPLEFT", L, "TOPLEFT", 0, -(i - 1) * TB.ROW) b:SetSize(w - 14, TB.ROW)
        b.tray = wear(b:CreateTexture(nil, "BACKGROUND", nil, -2), "well")
        b.tray:SetPoint("TOPLEFT", b, "TOPLEFT", 14, 0) b.tray:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
        b.lip = wear(b:CreateTexture(nil, "BORDER"), "shade")
        b.lip:SetPoint("TOPLEFT", b, "TOPLEFT", 14, 0) b.lip:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0) b.lip:SetHeight(1)
        b.wash = G.Wear(G.Rounded(b, "BACKGROUND", 8), "ground", "ink", 0.10) b.wash:Hide()
        b.rule = G.Wear(b:CreateTexture(nil, "ARTWORK"), "ground", "ink", 0.14) b.rule:SetHeight(1)
        b.icon = b:CreateTexture(nil, "ARTWORK") b.icon:SetSize(20, 20)
        b.name = G.Text(b, 14, "ink", { how = "LEFT" })
        b.says = G.Text(b, 13, "dim", { how = "RIGHT" })
        b.keys, b.chips = {}, {}
        local function over(on)
            local l = b.line
            if not on or not l or l.kind == "head" or l.kind == "note" then b.wash:SetShown(l and l.lit or false) TB.Say("") if GameTooltip then GameTooltip:Hide() end return end
            b.wash:Fit() b.wash:SetShown(not l.whole) TB.Say(l.tip)
            if l.item and GameTooltip and GameTooltip.SetHyperlink then
                GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
                if pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. l.item) then GameTooltip:Show() end
            end
        end
        local function points(q) q:HookScript("OnEnter", function() over(true) end) q:HookScript("OnLeave", function() over(false) end) return q end
        -- made when a line first wants one: most rows never carry a number or an order
        --- The key at the right of the line: what it is now, or what it does.
        function b:Cap()
            if not self.cap then self.cap = points(TB.Key(self, { h = 24, fn = function() if b.line then TB.Act(b.line, nil, b) end end })) end
            return self.cap
        end
        --- The whole line one key: one of several, or More.
        function b:Whole()
            if not self.big then self.big = points(TB.Key(self, { h = TB.ROW - 4, size = 14, left = true, fn = function() if b.line then TB.Act(b.line, nil, b) end end })) end
            return self.big
        end
        function b:Small(k)
            if not self.keys[k] then
                self.keys[k] = points(TB.Key(self, { w = 34, h = 24, fn = function() TB.Act(b.line, k) end }))
            end
            return self.keys[k]
        end
        --- The hole a number stands in, between its keys.
        function b:Hole()
            if not self.hole then self.hole = well(CreateFrame("Frame", nil, self), 6) self.hole:SetSize(64, 22) self.hole.word = G.Text(self.hole, 14, "ink", { how = "CENTER" }) self.hole.word:SetPoint("CENTER", self.hole, "CENTER", 0, 0) end
            return self.hole
        end
        b.hold = CreateFrame("Button", nil, b) b.hold:SetSize(38, 20) b.hold:SetPoint("RIGHT", b, "RIGHT", -8, 0)
        b.hold:SetScript("OnClick", function() if b.line then TB.Flip(b.line) end end)
        b.track = G.Rounded(b.hold, "BACKGROUND", 10)
        b.knobAt = CreateFrame("Frame", nil, b.hold) b.knobAt:SetSize(16, 16)
        if b.knobAt.EnableMouse then b.knobAt:EnableMouse(false) end
        local drop = CreateFrame("Frame", nil, b.hold) drop:SetPoint("TOPLEFT", b.knobAt, "TOPLEFT", 0, -2) drop:SetPoint("BOTTOMRIGHT", b.knobAt, "BOTTOMRIGHT", 0, -2)
        G.Rounded(drop, "BORDER", 8):SetColorTexture(0, 0, 0, 0.45)                                  -- art (the knob's shadow: it stands up too)
        b.knobAt:SetFrameLevel(drop:GetFrameLevel() + 1)
        b.knob = G.Rounded(b.knobAt, "OVERLAY", 8)
        points(b.hold)
        function b:Up()
            if not self.up then
                self.up = points(TB.Key(self, { word = "Up", w = 38, h = 24, fn = function()
                    if fight() then TB.Say("After the fight.") return end
                    local why = b.line and b.line.up and b.line.up()
                    TB.Paint()
                    if type(why) == "string" then TB.Say(why) end
                end }))
                self.up:SetPoint("RIGHT", self.hold, "LEFT", -8, -1)
            end
            return self.up
        end
        b:SetScript("OnClick", function(self) if self.line and self.line.kind ~= "order" then TB.Act(self.line, nil, self) end end)
        -- a press anywhere on the line takes its key down with it
        b:SetScript("OnMouseDown", function(self) if self.cap and self.cap:IsShown() then self.cap:Press(true) end end)
        b:SetScript("OnMouseUp", function(self) if self.cap then self.cap:Press(false) end end)
        points(b)
        L.rows[i] = b
        return b
    end
    function L:Dress(b, l)
        local kind = l.kind
        b.line = l
        local low, sw, step, order = kind == "head", kind == "switch", kind == "step", kind == "order"
        l.whole = kind == "option" or kind == "more"
        local wide = self:GetWidth() - 14
        local at = (l.tray and 24 or 8) + (l.sub and not l.tray and 16 or 0)
        b.tray:SetShown(l.tray or false) b.lip:SetShown(l.tray == "first")
        -- the whole line one key
        if l.whole then
            local q = b:Whole()
            q:ClearAllPoints() q:SetPoint("LEFT", b, "LEFT", l.tray and 22 or 8, 0) q:SetWidth(wide - (l.tray and 30 or 16))
            q:Say(l.name) q:Kind(l.on and "fill" or "card") q:Stay(l.on or kind == "more" and l.open)
            q:Chev(kind == "more" and (l.open and "up" or "down") or nil)
        end
        if b.big then b.big:SetShown(l.whole) end
        for k = 1, math.max(#b.chips, l.chips and #l.chips or 0) do
            local c, t = l.chips and l.chips[k], b.chips[k]
            if c and not t then
                t = b:Whole().face:CreateTexture(nil, "OVERLAY") t:SetSize(12, 12)
                t.rim = b.big.face:CreateTexture(nil, "ARTWORK", nil, 2) t.rim:SetColorTexture(0, 0, 0, 0.55)                -- art (blue on the blue key is still a drop of colour)
                t.rim:SetPoint("TOPLEFT", t, "TOPLEFT", -1, 1) t.rim:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 1, -1)
                b.chips[k] = t
            end
            if t then t:SetShown(c and true or false) t.rim:SetShown(c and true or false) end
            if c then t:ClearAllPoints() t:SetPoint("RIGHT", b.big.face, "RIGHT", -10 - (#l.chips - k) * 16, 0) t:SetColorTexture(c[1], c[2], c[3], 1) end
        end
        -- the name, with a picture before it
        if l.icon then
            b.icon:ClearAllPoints() b.icon:SetPoint("LEFT", b, "LEFT", at, 0)
            b.icon:SetTexture(l.icon) b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            at = at + 28
        end
        b.icon:SetShown(l.icon and true or false)
        b.name:SetShown(not l.whole)
        b.name:ClearAllPoints()
        b.name:SetPoint(low and "BOTTOMLEFT" or "LEFT", b, low and "BOTTOMLEFT" or "LEFT", at, low and 5 or 0)
        G.Wear(b.name, "ink", (low or kind == "note" or l.item and not TB.IsOn(l)) and "dim" or "ink")
        G.Size(b.name, low and 12 or 14)
        b.name:SetText(l.name)
        -- the right side, from the edge inwards
        local right = 8
        b.hold:SetShown(sw)
        if sw then
            local on = TB.IsOn(l)
            b.on = on
            -- (off = a quarter of the letters' colour: "line2" is white in some colours, and the white knob was gone in it, live 29 Dec 2026)
            G.Wear(b.track, "ground", on and "fill" or "ink", on and 1 or 0.25)
            G.Wear(b.knob, "ground", on and "onFill" or "ink")
            b.knobAt:ClearAllPoints() b.knobAt:SetPoint("LEFT", b.hold, "LEFT", on and 20 or 2, 0)
            right = right + 46
        end
        if sw and l.up then b:Up():Show() right = right + 46 elseif b.up then b.up:Hide() end
        for k = 1, 4 do
            local on = order or step and k > 2
            local q = on and b:Small(k) or b.keys[k]
            if q then q:SetShown(on) end
            if on then
                q:SetWidth(order and 52 or 34)
                q:ClearAllPoints() q:SetPoint("RIGHT", b, "RIGHT", -8 - (order and (4 - k) * 56 or k == 3 and 106 or 0), -1)
                q:Say(order and l.words[k].word or k == 3 and "-" or "+")
            end
        end
        if step then b:Hole():ClearAllPoints() b.hole:SetPoint("RIGHT", b, "RIGHT", -46, 0) b.hole.word:SetText(l.says or "") end
        if b.hole then b.hole:SetShown(step) end
        if step then right = right + 142 elseif order then right = right + 228 end
        -- what it is now: on a key when a press does something, plain when it only says so
        local press = l.act and not l.whole and not low
        local says = l.says or ""
        b.says:ClearAllPoints() b.says:SetWidth(0)
        b.says:SetText((press or step or l.whole) and "" or says)
        if press then
            local q = b:Cap()
            q:Say(says)
            q:Chev(l.next and "next" or l.open ~= nil and (l.open and "up" or "down") or nil)
            q:Stay(l.open)
            q.word:ClearAllPoints()
            local arrow = q.way and 18 or 0
            q.word:SetPoint("LEFT", q.face, "LEFT", 11, 0)
            q.word:SetWidth(0)
            local room = math.min(wide - at - right - 100, math.ceil(q.word:GetStringWidth() or 0) + 2)
            q.word:SetWidth(math.max(1, room))
            q:SetWidth(room + 22 + arrow)
            q:ClearAllPoints() q:SetPoint("RIGHT", b, "RIGHT", -right, -1)
            right = right + room + 30 + arrow
        elseif says ~= "" and not (l.whole or step) then
            b.says:SetPoint("RIGHT", b, "RIGHT", -right, 0) b.says:SetJustifyH("RIGHT") G.Wear(b.says, "ink", "dim")
            local room = math.min(190, math.ceil(b.says:GetStringWidth() or 0) + 2)
            b.says:SetWidth(math.max(1, room))
            right = right + room + 8
        end
        if b.cap then b.cap:SetShown(press and true or false) end
        b.name:SetWidth(math.max(40, wide - at - right))
        b.rule:SetShown(low)
        if low then
            b.name:SetWidth(math.ceil(b.name:GetStringWidth() or 0) + 2)
            b.rule:ClearAllPoints() b.rule:SetPoint("LEFT", b.name, "RIGHT", 10, 0) b.rule:SetPoint("RIGHT", b, "RIGHT", -8, 0) b.rule:SetPoint("BOTTOM", b, "BOTTOM", 0, 11)
        end
        if l.lit then b.wash:Fit() b.wash:Show() else b.wash:Hide() end
    end
    --- That line in sight. `under` = with what is open under it.
    function L:See(key, under)
        for i, l in ipairs(TB.Lines(self.page)) do
            if l.key == key then
                if l.kind == "more" then self.at = math.max(0, i - 2)                             -- (what it opened stands under it, and nothing else took its place)
                elseif i <= self.at + 1 or i > self.at + self.n - (under and 7 or 1) then self.at = math.max(0, i - (under and 3 or 4)) end
                return true
            end
        end
        return false
    end
    function L:Paint()
        local lines = TB.Lines(self.page)
        self.lines = lines
        local most = math.max(0, #lines - self.n)
        self.at = math.max(0, math.min(most, self.at))
        local new = 0
        for i = 1, math.max(self.n, #self.rows) do
            local l = i <= self.n and lines[self.at + i] or nil
            if l and i == self.n and l.kind == "head" and self.at < most then l = nil end          -- (a heading with nothing under it yet)
            local b = self.rows[i] or l and row(i)
            if b then
                b:SetShown(l and true or false)
                if l then self:Dress(b, l) end
                if l and TB.was and not TB.was[l.key or l.name] then new = new + 1 TB.RollIn(b, new) end
            end
        end
        self.rail:SetShown(most > 0)
        if most > 0 then
            local h = self.n * TB.ROW
            local t = math.max(28, h * self.n / #lines)
            self.thumb:SetHeight(t) self.thumb:ClearAllPoints()
            self.thumb:SetPoint("TOPRIGHT", self.rail, "TOPRIGHT", 0, -(h - t) * self.at / most)
        end
    end
    return L
end

local function lists(key)
    if TB.BUILD[key] then return end                                                                -- (a page of its own making)
    TB.BUILD[key] = function(p, w) p.list = list(p, key, 0, TB.ROWS, w) end
    TB.PAINT[key] = function(p) p.list:Paint() end
end
for _, page in ipairs(TB.PAGES) do lists(page.key) end
lists("find")
--- What was opened comes into sight with what is under it.
function TB.Reveal(key)
    local p = TB.f and TB.f.pages[TB.page or ""]
    key = key or TB.open and TB.open:match("[^/]*$")
    if p and p.list and key then p.list:See(key, true) end
end

-- the line that carries how yours is set: "export" shows it, "import" takes one
function TB.BUILD.share(p, w)
    p.words = text(p, 14, "ink", 0, 0, w, { how = "LEFT", wrap = true })
    local box = CreateFrame("Frame", nil, p)
    p.well = box
    box:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -64) box:SetSize(w, 220)
    well(box, 10)
    local roll = CreateFrame("ScrollFrame", nil, box)
    roll:SetPoint("TOPLEFT", box, "TOPLEFT", 10, -10) roll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -10, 10)
    local e = CreateFrame("EditBox", nil, roll)
    p.edit = e
    e:SetMultiLine(true) e:SetAutoFocus(false) e:SetSize(w - 20, 200)
    G.Size(e, 13) G.Wear(e, "ink", "ink")
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    roll:SetScrollChild(e)
    roll:EnableMouseWheel(true)
    roll:SetScript("OnMouseWheel", function(self, d) self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - d * 40))) end)
    box:EnableMouse(true) box:SetScript("OnMouseDown", function() e:SetFocus() end)
    p.go = TB.Key(p, { word = "Use it", w = 110, h = 32, kind = "fill", fn = function() TB.Paste(e:GetText()) end })
    p.go:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -14)
end
function TB.PAINT.share(p)
    local out = TB.shareMode ~= "import"
    p.words:SetText(out and "This line holds how your frames are set. Copy it with Ctrl + C and send it to a friend, or keep it for your other character."
        or "Click in the box, press Ctrl + V, then Use it. It takes the place of yours.")
    p.go:SetShown(not out)
    if p.mode ~= TB.shareMode then
        p.mode = TB.shareMode
        p.edit:SetText(out and NS.CU.Export() or "")
        p.edit:SetFocus()
        if out then p.edit:HighlightText() end
    end
end
-- ------------------------------------------------------------------ your trinkets (31 Dec 2026, Arn's own drawing)
-- Two columns of squares, top and bottom, the first one first; under them the drawer: all you carry, by the first word of their name. "only drag and drop": onto
-- a square = that place, anywhere else on a column = the next empty one; "right clicking a trinket on the top or bottom trinket sends them back to the trinket drawer".
TB.SQUARES = { rows = 5, high = 38, across = 4, down = 4, drawer = 248 }
local function tile(p, w, h, hand)
    local b = TB.Key(p, { w = w, h = h, size = 14, left = true })
    b.pic = b.face:CreateTexture(nil, "ARTWORK") b.pic:SetSize(h - 9, h - 9) b.pic:SetPoint("LEFT", b.face, "LEFT", 4, 0) b.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.word:ClearAllPoints() b.word:SetPoint("LEFT", b.face, "LEFT", h + 3, 0)
    b:RegisterForDrag("LeftButton")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnDragStart", function(self) hand.lift(self) end)
    b:SetScript("OnDragStop", function() hand.land() end)
    b:SetScript("OnReceiveDrag", function(self) hand.take(self) end)
    b:SetScript("OnClick", function(self, button) if not hand.take(self) then hand.click(self, button) end end)
    if hand.tip then b:HookScript("OnEnter", function(self) TB.Say(hand.tip(self)) end) b:HookScript("OnLeave", function() TB.Say("") end) end
    b:HookScript("OnEnter", function(self)
        if TB.lifted or not (GameTooltip and self.id) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetHyperlink and pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. self.id) then GameTooltip:Show() else GameTooltip:Hide() end
    end)
    b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return b
end
local TRINKETHAND = { lift = function(b) return TB.Lift(b) end, land = function() TB.Land() end, take = function() return TB.FromBag() end,
    click = function(b, button) if button == "RightButton" and b.slot then NS.TR.SetIn(b.slot, b.id, false) end end }
local function dress(b, id, word)
    b.id = id
    b.pic:SetTexture(NS.TR.Icon(id) or 134400)
    b:Say(word or "...")                                           -- (a name the game has not loaded yet: the next look has it)
end
function TB.BUILD.trinkets(p, w)
    local S = TB.SQUARES
    w = w + TB.SIDE - 10
    local cw = (w - 20) / 2
    p.cols = {}
    for c, slot in ipairs(NS.TR.SLOTS) do
        local col = CreateFrame("Frame", nil, p)
        col:SetPoint("TOPLEFT", p, "TOPLEFT", (c - 1) * (cw + 20), 0) col:SetSize(cw, 24 + S.rows * S.high)
        col.slot, col.at, col.sq = slot, 0, {}
        text(col, 15, "ink", 24, 0, cw - 24, { how = "LEFT", text = slot == 13 and "Top trinket" or "Bottom trinket" })
        for i = 1, S.rows do
            local q = well(CreateFrame("Frame", nil, col), 7)
            q:SetPoint("TOPLEFT", col, "TOPLEFT", 24, -24 - (i - 1) * S.high) q:SetSize(cw - 24, S.high - 5)
            q.num = text(col, 14, "dim", 0, -24 - (i - 1) * S.high - 9, 18, { how = "CENTER" })
            q.empty = text(q, 13, "dim", 12, -9, cw - 60)
            q:EnableMouse(true)
            q:SetScript("OnReceiveDrag", function() TB.FromBag() end)
            q:SetScript("OnMouseUp", function() TB.FromBag() end)
            local b = tile(q, cw - 24, S.high - 5, TRINKETHAND)
            b:SetPoint("TOPLEFT", q, "TOPLEFT", 0, 0)
            b.word:SetWidth(cw - 24 - S.high - 70)
            b.says = G.Text(b.face, 13, "accent", { how = "RIGHT" }) b.says:SetPoint("RIGHT", b.face, "RIGHT", -10, 0)
            b.slot, q.b = slot, b
            col.sq[i] = q
        end
        col:EnableMouseWheel(true)
        col:SetScript("OnMouseWheel", function(_, d) col.at = col.at - d TB.Squares() end)
        p.cols[c] = col
    end
    p.sets = {}
    for n = 1, NS.TR.SETS do
        local b = TB.Key(p, { word = tostring(n), w = 32, h = 28, fn = function() NS.TR.UseSet(n) end })
        if n == 1 then
            p.setword = text(p, 14, "dim", 0, 0, 30, { how = "LEFT", text = "Set" })
            p.setword:ClearAllPoints() p.setword:SetPoint("LEFT", TB.f.find, "RIGHT", 18, 0)
            b:SetPoint("LEFT", p.setword, "RIGHT", 2, -1)
        else b:SetPoint("LEFT", p.sets[n - 1], "RIGHT", 5, 0) end
        tells(b, function()
            if n == NS.TR.Set() then return "Set " .. n .. ", the one in use. What you change here stays in it." end
            return NS.TR.HasSet(n) and "Put on set " .. n .. ", with its own squares." or "Set " .. n .. " is new: it starts as a copy of this one."
        end)
        p.sets[n] = b
    end
    local d = well(CreateFrame("Frame", nil, p), 10)
    p.drawer = d
    d:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -S.drawer + 22) d:SetSize(w, 28 + S.down * S.high)
    d.title = text(d, 13, "dim", 10, -6, w - 20)
    d.at, d.b = 0, {}
    local tw = (w - 16 - (S.across - 1) * 6) / S.across
    for i = 1, S.across * S.down do
        local b = tile(d, tw, S.high - 5, TRINKETHAND)
        b:SetPoint("TOPLEFT", d, "TOPLEFT", 8 + ((i - 1) % S.across) * (tw + 6), -25 - math.floor((i - 1) / S.across) * S.high)
        b.word:SetWidth(tw - S.high - 8)
        d.b[i] = b
    end
    d:EnableMouse(true) d:EnableMouseWheel(true)
    d:SetScript("OnMouseWheel", function(_, by) d.at = d.at - by TB.Squares() end)
    p:SetScript("OnUpdate", function(self, gone)                       -- cost: once a second, only while this page is open (the times)
        self.t = (self.t or 0) + gone
        if self.t >= 1 and not TB.lifted then self.t = 0 TB.Squares() end
    end)
    p:SetScript("OnHide", function() TB.PutDown() end)
end
function TB.PAINT.trinkets(p)
    local TR, S = NS.TR, TB.SQUARES
    for n, b in ipairs(p.sets) do b:Kind(n == TR.Set() and "fill" or "card", not TR.HasSet(n)) b:Stay(n == TR.Set()) end
    for _, col in ipairs(p.cols) do
        local list, worn = TR.List(col.slot), TR.Worn(col.slot)
        col.at = math.max(0, math.min(col.at, #list + 1 - S.rows))         -- (one empty square is always in reach)
        for i, q in ipairs(col.sq) do
            local place = col.at + i
            local id = list[place]
            q.place = place
            q.num:SetText(tostring(place))
            q.empty:SetText(id and "" or place == #list + 1 and "Empty" or "")
            q.b:SetShown(id and true or false)
            if id then
                dress(q.b, id, TR.Name(id))
                local kind, a, b = TR.Where(id)
                local left = kind and TR.Left(id, kind, a, b)
                local says = not kind and "not with you" or left and left > 0 and TR.RowSays(col.slot, id, left) or id == worn and "on you" or ""
                q.b.says:SetText(says)
                q.b:Kind("card", not kind)
            end
        end
    end
    local d, all, n = p.drawer, TR.Drawer(), S.across * S.down
    local most = math.max(0, math.ceil((#all - n) / S.across))
    d.at = math.max(0, math.min(d.at, most))
    d.title:SetText(#all == 0 and "You carry no trinket." or most > 0 and "In your bags. More of them: roll the wheel here." or "In your bags")
    for i, b in ipairs(d.b) do
        local id = all[d.at * S.across + i]
        b:SetShown(id and true or false)
        if id then 
            dress(b, id, RD.TrinketWord(TR.Name(id), true))
            local has = (TR.InList(13, id) or TR.InList(14, id)) and true or false
            b:Kind("card", has) b.pic:SetAlpha(has and 0.4 or 1)           -- (one that has a square already: quieter)
        end
    end
end
--- Painted again, if it is the page that is open.
function TB.Squares()
    local p = TB.f and TB.f:IsShown() and TB.page == "trinkets" and TB.f.pages.trinkets
    if p then TB.PAINT.trinkets(p) end
    return p and true or false
end
--- Where the mouse is: slot, place | "drawer" | nil. On a column beside its squares, or on an empty one: the next empty place.
function TB.Aim()
    local p = TB.f and TB.f.pages.trinkets
    if not p then return nil end
    for _, col in ipairs(p.cols) do
        if col:IsMouseOver() then
            local n = #NS.TR.List(col.slot)
            for _, q in ipairs(col.sq) do if q:IsMouseOver() and q.place <= n then return col.slot, q.place, q end end
            for _, q in ipairs(col.sq) do if q.place == n + 1 then return col.slot, n + 1, q end end
            return col.slot, n + 1
        end
    end
    return p.drawer:IsMouseOver() and "drawer" or nil
end
local function aimed(q)
    if TB.aimed == q then return end
    if TB.aimed then wear(TB.aimed.well, "well") TB.aimed.b:SetAlpha(1) end
    TB.aimed = q
    if q then wear(q.well, "fill") q.b:SetAlpha(0.6) end
    local l = TB.lifted
    if q and l and l.cast and TB.Joins(l.cast, TB.mod, q.slot) then TB.Say((NS.FM.Split(l.cast)) .. " first, then " .. (NS.FM.Split(select(2, NS.FM.Boost(NS.FM.Get(TB.side .. TB.mod, q.slot))))) .. ".") end
end
--- In the hand: its picture goes with the mouse until it is let go.
local function raise(b, icon, atlas, aim)
    local g = TB.ghost
    if not g then
        g = CreateFrame("Frame", nil, UIParent)
        TB.ghost = g
        g:SetSize(34, 34) g:SetFrameStrata("TOOLTIP")
        g.pic = g:CreateTexture(nil, "ARTWORK") g.pic:SetAllPoints(g) g.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        g:Hide()
        g:SetScript("OnUpdate", function(self)                          -- cost: every frame, only while something is in the hand
            local x, y = GetCursorPosition()
            local s = UIParent:GetEffectiveScale()
            self:ClearAllPoints() self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / s, y / s)
            aimed(self.aim())
        end)
    end
    g.aim = aim
    b:SetAlpha(0.35)
    if GameTooltip then GameTooltip:Hide() end
    if atlas and g.pic.SetAtlas then g.pic:SetTexCoord(0, 1, 0, 1) g.pic:SetAtlas(atlas) else g.pic:SetTexture(icon or 134400) g.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
    g:Show()
    return true
end
--- For a page that stands in a file of its own (SoundPage.lua).
TB.Kit = { text = text, tells = tells, wear = wear, well = well, tile = tile, raise = raise }
function TB.Glass() return G end
function TB.Lift(b)
    if not b.id then return false end
    TB.lifted = { id = b.id, from = b.slot, b = b }
    return raise(b, NS.TR.Icon(b.id), nil, function() local _, _, q = TB.Aim() return q end)
end
--- A spell, out of the drawer or off a click.
function TB.LiftSpell(b)
    if not b.cast then return false end
    if fight() then TB.Say("After the fight.") return false end
    local ping = NS.FM.PingOf(b.cast)
    TB.lifted, TB.got = { cast = b.cast, from = b.slot and { TB.mod, b.slot } or nil, b = b }, nil
    raise(b, TB.Icon(b.cast), ping and NS.FM.PingAtlas(ping), function() local _, q = TB.AimClick() return q end)
    TB.Paint()
    return true
end
function TB.PutDown()
    local l = TB.lifted
    TB.lifted = nil
    aimed(nil)
    if l then l.b:SetAlpha(1) TB.ghost:Hide() end
    return l
end
--- Let go: into the square under the mouse, back into the drawer, or nothing.
function TB.Land()
    local slot, place = TB.Aim()
    local l = TB.PutDown()
    if not l then return false end
    if slot == "drawer" then return l.from and NS.TR.SetIn(l.from, l.id, false) == false or false end
    if not slot then return false end
    return NS.TR.Put(slot, l.id, place, l.from)                     -- (out of the drawer it may stand on both sides; from a side it moves)
end
--- A trinket on the game's own cursor, out of a bag.
function TB.FromBag()
    if not GetCursorInfo then return false end
    local kind, id = GetCursorInfo()
    if kind ~= "item" then return false end
    local slot, place = TB.Aim()
    if not NS.TR.IsTrinket(id) then TB.Say("That is no trinket.") return true end
    if type(slot) == "number" then ClearCursor() NS.TR.Put(slot, id, place) end
    return true
end
-- ------------------------------------------------------------------ the page of your clicks
-- 31 Dec 2026, Arn, after the trinkets' page: "can we do the binds option like the new trinket workflow drag and drop with tab on top for the shift alt above that friendly
-- hostile", "and the drawer at the bottom with our spells", "something that says that you can drag and drop nature swiftness over a healing spell". Seven places, one per button of
-- the mouse, by name; the keys you hold are the tabs; the drawer holds your spells. Without a drag: press a place, then a spell.
TB.CLICKS = { high = 30, across = 4, down = 3, tile = 32, drawer = 288 }
TB.ORDER = { "left", "right", "middle", "wheelup", "wheeldown", "button4", "button5" }
TB.mod = ""                                                       -- the tab: the key you hold
--- How many clicks do something with that key held.
function TB.Count(mod)
    local n = 0
    for _, s in ipairs(NS.FM.SLOTS) do if NS.FM.Get(TB.side .. mod, s.key) then n = n + 1 end end
    return n
end
--- Another tab. What was pressed stays pressed only in its own.
function TB.Tab(mod)
    if TB.mod == mod then return false end
    TB.mod, TB.got = mod, nil
    TB.Paint()
    return true
end
--- A key held down while you look at the page: it turns to it by itself, with a spell in the hand too.
function TB.Held()
    if TB.page ~= "clicks" or not (TB.f and TB.f:IsShown()) or TB.query ~= "" then return false end
    local mod = TB.Mod()
    return mod ~= "" and TB.Tab(mod)
end
--- What a click does, in whole words: "Nature's Swiftness, then Healing Wave". Second answer: what goes off first, if anything.
function TB.CastWords(cast)
    local FM = NS.FM
    if not cast then return nil end
    if FM.MacroOf(cast) then return "Macro: " .. FM.MacroOf(cast) end
    if FM.PingOf(cast) then return "Ping: " .. FM.PingWord(FM.PingOf(cast)) end
    local slots, boost, heal = FM.Front(cast)
    local words = (boost and boost .. ", then " or "") .. (FM.Split(heal or cast))
    return (#slots > 0 and (#slots > 1 and "Trinkets, " or "Trinket, ") .. (boost and "" or "then ") or "") .. words, boost
end
--- Would `cast` go in front of what that click does? (Nature's Swiftness on a heal.)
function TB.Joins(cast, mod, slot)
    local FM, key = NS.FM, TB.side .. mod
    local new = FM.BOOSTERS[(FM.Split(cast))] and FM.Landing(key, slot, cast)
    return new and new ~= cast and new ~= FM.Get(key, slot) or false
end
--- The one of yours that can go in front of a heal, by name; nil = this class has none yet.
function TB.Booster()
    local found
    for _, c in ipairs(TB.side == "" and TB.Choices() or {}) do
        if NS.FM.BOOSTERS[c.name] and (not found or NS.FM.AIMED[found]) then found = c.name end
    end
    return found
end
--- A square's spell away. What goes first comes off first: the heal under it stays for another press.
function TB.Empty(mod, slot)
    local FM, key = NS.FM, TB.side .. mod
    local slots, boost, heal = FM.Front(FM.Get(key, slot))
    if fight() then TB.Say("After the fight.") return false end
    if boost then
        FM.Set(key, slot, FM.Compose(slots, nil, heal))
        after()
        TB.Say(boost .. " is off it. Right-click again and the click is free.")
        return true
    end
    TB.got = { mod, slot }
    local done = TB.Bind(nil)
    TB.got = nil
    TB.Paint()
    return done
end
--- Out of one square into another: onto an empty one it moves, onto a heal it may go in front of that, else the two change places.
function TB.Carry(from, slot, to, mod)
    local FM = NS.FM
    local a, b = TB.side .. from, TB.side .. mod
    if fight() then TB.Say("After the fight.") return false end
    if a == b and slot == to then return false end
    local cast, there = FM.Get(a, slot), FM.Get(b, to)
    if not cast then return false end
    if TB.Joins(cast, mod, to) then FM.Set(b, to, FM.Landing(b, to, cast)) FM.Clear(a, slot)
    else
        FM.Set(b, to, cast)
        if there then FM.Set(a, slot, there) else FM.Clear(a, slot) end
    end
    TB.got = nil
    after()
    TB.Say(TB.Words(mod, to) .. ": " .. TB.CastWords(FM.Get(b, to)) .. ".")
    return true
end
--- The square under the mouse, "drawer", or nil. A tab under it turns the page, so a spell can go to another key.
function TB.AimClick()
    local p = TB.f and TB.f.pages.clicks
    if not p then return nil end
    for _, q in ipairs(p.rows) do if q:IsMouseOver() then return q.slot, q end end
    for _, b in ipairs(p.mods) do if b:IsMouseOver() then TB.Tab(b.mod) return nil end end
    return p.drawer:IsMouseOver() and "drawer" or nil
end
--- Let go over a square, over the drawer (a square's spell goes back), or over nothing.
function TB.LandClick()
    local slot, q = TB.AimClick()
    local l = TB.PutDown()
    if not l then return false end
    TB.Paint()
    if slot == "drawer" then
        if not l.from then return false end
        TB.got = { l.from[1], l.from[2] }
        local done = TB.Bind(nil)
        TB.got = nil
        TB.Paint()
        return done
    end
    if not q then return false end
    if l.from then return TB.Carry(l.from[1], l.from[2], slot, TB.mod) end
    TB.got = { TB.mod, slot }
    local done = TB.Bind(l.cast)
    TB.got = nil
    TB.Paint()
    return done
end
local CLICKHAND = {
    lift = function(b) return TB.LiftSpell(b) end, land = function() TB.LandClick() end,
    take = function(b) return b.slot and TB.Drop(TB.mod, b.slot) or false end,
    click = function(b, button)
        if b.slot and button == "RightButton" then return TB.Empty(TB.mod, b.slot) end
        if button == "RightButton" then return end
        if b.slot then return TB.Press(b.slot, TB.mod) end
        if not TB.got then TB.Say("Drag it onto a click. Or press a click first, then the spell.") return end
        TB.Bind(b.cast) TB.got = nil TB.Paint()
    end,
    tip = function(b)
        local _, boost = TB.CastWords(b.cast)
        if b.slot then return boost and "Right-click takes " .. boost .. " off it." or "Drag it to another click, or right-click to take it off." end
        local first1 = NS.FM.BOOSTERS[(NS.FM.Split(b.cast))] and TB.side == ""
        return first1 and "Onto a heal: this goes off first, then the heal. Onto an empty click: this alone." or "Drag it onto a click."
    end,
}
function TB.BUILD.clicks(p, w)
    local S = TB.CLICKS
    w = w + TB.SIDE - 10
    text(p, 14, "ink", 0, -6, 90, { how = "LEFT", text = "Click on" })
    text(p, 14, "ink", 0, -40, 90, { how = "LEFT", text = "Holding" })
    p.who, p.mods, p.rows = {}, {}, {}
    local wide = (w - 72 - 3 * 6) / 4
    for i, v in ipairs({ { "", "A friend" }, { "harm:", "An enemy" } }) do
        local b = TB.Key(p, { word = v[2], w = wide, h = 28, fn = function() TB.side, TB.got = v[1], nil TB.Paint() end })
        b:SetPoint("TOPLEFT", p, "TOPLEFT", 72 + (i - 1) * (wide + 6), 0)
        b.side = v[1]
        p.who[i] = b
    end
    for i, m in ipairs(NS.FM.MODS) do
        local b = TB.Key(p, { w = wide, h = 28, fn = function() TB.Tab(m.key) end })
        b:SetPoint("TOPLEFT", p, "TOPLEFT", 72 + (i - 1) * (wide + 6), -34)
        tells(b, "Or hold the key down: this turns by itself.")
        b.mod, b.short = m.key, m.key == "" and "No key" or first(m.label)
        p.mods[i] = b
    end
    for i, s in ipairs(TB.ORDER) do
        local y = -72 - (i - 1) * S.high
        local q = well(CreateFrame("Frame", nil, p), 7)
        q:SetPoint("TOPLEFT", p, "TOPLEFT", 98, y) q:SetSize(w - 98, S.high - 4)
        q.label = text(p, 14, "ink", 0, y - 5, 92, { how = "LEFT", text = first(TB.SAYS[s]) })
        q.empty = text(q, 13, "dim", 12, -6, w - 130)
        q:EnableMouse(true)
        q:SetScript("OnReceiveDrag", function() TB.Drop(TB.mod, s) end)
        q:SetScript("OnMouseUp", function() if not TB.Drop(TB.mod, s) then TB.Press(s, TB.mod) end end)
        local b = tile(q, w - 98, S.high - 4, CLICKHAND)
        b:SetPoint("TOPLEFT", q, "TOPLEFT", 0, 0)
        b.pic2 = b.face:CreateTexture(nil, "ARTWORK") b.pic2:SetSize(S.high - 13, S.high - 13) b.pic2:SetPoint("LEFT", b.pic, "RIGHT", 4, 0) b.pic2:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.rank = TB.Key(b, { w = 76, h = 20, size = 12, fn = function() TB.Rank(TB.mod, s) end })
        b.rank:SetPoint("RIGHT", b.face, "RIGHT", -6, 0)
        tells(b.rank, "Press for the next rank you know.")
        b.slot, q.slot, q.b = s, s, b
        for _, z in ipairs(NS.FM.SLOTS) do if z.key == s then q.targets = z.attr end end        -- (an empty button still clicks: the game targets; an empty wheel does nothing)
        p.rows[i] = q
    end
    local d = well(CreateFrame("Frame", nil, p), 10)
    p.drawer = d
    d:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -S.drawer) d:SetSize(w, 26 + S.down * S.tile)
    d.title = text(d, 13, "dim", 10, -6, w - 20)
    d.at, d.b = 0, {}
    local tw = (w - 16 - (S.across - 1) * 6) / S.across
    for i = 1, S.across * S.down do
        local b = tile(d, tw, S.tile - 5, CLICKHAND)
        b:SetPoint("TOPLEFT", d, "TOPLEFT", 8 + ((i - 1) % S.across) * (tw + 6), -24 - math.floor((i - 1) / S.across) * S.tile)
        b.word:SetWidth(tw - S.tile - 4)
        d.b[i] = b
    end
    d:EnableMouse(true) d:EnableMouseWheel(true)
    d:SetScript("OnMouseWheel", function(_, by) d.at = d.at - by TB.PAINT.clicks(p) end)
    -- only while the page is open: which key is held
    p.ear = CreateFrame("Frame", nil, p)
    p.ear:RegisterEvent("MODIFIER_STATE_CHANGED")
    p.ear:SetScript("OnEvent", function() TB.Held() end)
    p:SetScript("OnHide", function() TB.PutDown() end)
end
function TB.PAINT.clicks(p)
    local FM, S, l = NS.FM, TB.CLICKS, TB.lifted
    local mod, got = TB.mod, TB.got
    for _, b in ipairs(p.who) do local on = b.side == TB.side b:Kind(on and "fill" or "card") b:Stay(on) end
    for _, b in ipairs(p.mods) do
        local on, n = b.mod == mod, TB.Count(b.mod)
        b:Say(b.short .. (n > 0 and " (" .. n .. ")" or "")) b:Kind(on and "fill" or "card") b:Stay(on)
    end
    for _, q in ipairs(p.rows) do
        local cast, b = FM.Get(TB.side .. mod, q.slot), q.b
        local on = got and got[1] == mod and got[2] == q.slot or false
        b.cast = cast
        b:SetShown(cast and true or false)
        q.empty:SetText(cast and "" or on and "Now press a spell" or TB.side == "" and q.targets and "Empty: targets them" or "Empty")
        wear(q.well, on and "fill" or "well")
        if cast then
            local words, boost = TB.CastWords(cast)
            local atlas = FM.PingOf(cast) and FM.PingAtlas(FM.PingOf(cast))
            TB.Picture(b.pic, boost or cast, atlas)
            b.pic2:SetShown(boost and true or false)
            if boost then TB.Picture(b.pic2, cast) end
            b.word:ClearAllPoints() b.word:SetPoint("LEFT", b.face, "LEFT", S.high + 2 + (boost and S.high - 9 or 0), 0)
            b.word:SetWidth(b:GetWidth() - 2 * S.high - 90)
            b:Say(words)
            local _, rank = FM.Split(select(3, FM.Front(cast)) or cast)
            b.rank:SetShown(rank and true or false)
            if rank then b.rank:Say(rank) end
            -- a booster in the hand: the heals it can go in front of light up
            b:Kind((on or l and l.cast and TB.Joins(l.cast, mod, q.slot) and not (l.from and l.from[1] == mod and l.from[2] == q.slot)) and "fill" or "card") b:Stay(on)
        end
    end
    local d, all, n, goes = p.drawer, TB.Choices(), S.across * S.down, TB.Booster()
    local most = math.max(0, math.ceil((#all - n) / S.across))
    d.at = math.max(0, math.min(d.at, most))
    d.title:SetText(#all == 0 and "Drag a spell out of your spellbook onto a click." or goes and "Your spells. Drop " .. goes .. " onto a heal: it goes off first, then the heal."
        or "Your spells. Drag one onto a click. Out of your spellbook works too.")
    for i, b in ipairs(d.b) do
        local c = all[d.at * S.across + i]
        b:SetShown(c and true or false)
        b.cast, b.x = c and c.cast, c
        if c then
            TB.Picture(b.pic, c.cast, c.atlas)
            b:Say(c.name)
        end
    end
end
function TB.Picture(t, cast, atlas)
    if atlas and t.SetAtlas then t:SetTexCoord(0, 1, 0, 1) t:SetAtlas(atlas) return end
    t:SetTexture(TB.Icon(cast) or 134400) t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
end
--- That page, for "export" or "import". nil = no window here: the caller has an older one.
function TB.ShareShow(mode)
    if not glass() then return nil end
    if fight() then NS.Print("your settings open after the fight") return false end
    TB.shareMode = mode
    if TB.f and TB.f.pages.share then TB.f.pages.share.mode = nil end
    return TB.Show("share")
end
function TB.Paste(line)
    if fight() then TB.Say("After the fight.") return false end
    local n, why = NS.CU.Import(line)
    TB.Paint()
    TB.Say(n and "Done: yours is set like that now." or "That did not work: " .. tostring(why) .. ".")
    return n ~= nil
end

-- ------------------------------------------------------------------ the pretend party
TB.PEOPLE = { { "Gorrim", "WARRIOR", 62, 1, 45 }, { "You", nil, 100, 0, 74 }, { "Tamsin", "ROGUE", 88, 3, 75 }, { "Quill", "HUNTER", 27, 0, 55, "red" }, { "Maribeth", "PRIEST", 58, 0, 80, "amber" } }
local RED, AMBER, GOLDLINE = { 1, 0.251, 0.220 }, { 1, 0.694, 0.239 }, { 0.180, 0.902, 0.659 }          -- art
local function byHealth(v) return v >= 75 and { 0.18, 0.75, 0.44 } or v >= 35 and { 0.85, 0.70, 0.23 } or { 0.82, 0.28, 0.24 } end     -- art
local function buildParty(side, w)
    local P = { boxes = {} }
    P.ground = side:CreateTexture(nil, "BACKGROUND", nil, 2)
    for i, who in ipairs(TB.PEOPLE) do
        local b = CreateFrame("Frame", nil, side)
        b:EnableMouse(true)
        b.edge = b:CreateTexture(nil, "BACKGROUND", nil, 3) b.edge:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2) b.edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
        b.back = b:CreateTexture(nil, "BACKGROUND", nil, 4) b.back:SetAllPoints(b) b.back:SetColorTexture(TB.BEHIND[1], TB.BEHIND[2], TB.BEHIND[3], 1)
        b.lost, b.hp = b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "BORDER", nil, 1)
        b.light = b:CreateTexture(nil, "BORDER", nil, 2) b.light:SetColorTexture(1, 1, 1, 0.16) b.light:Hide()      -- art
        b.tag = b:CreateTexture(nil, "ARTWORK") b.tag:SetColorTexture(RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], 1)
        b.name, b.num = b:CreateFontString(nil, "OVERLAY"), b:CreateFontString(nil, "OVERLAY")
        b.foot, b.pow = b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "BORDER", nil, 1)
        b.lit, b.word = b:CreateTexture(nil, "ARTWORK"), b:CreateFontString(nil, "OVERLAY")
        b.line = b:CreateTexture(nil, "ARTWORK")
        b.who = who
        b:SetScript("OnEnter", function(self) self.light:SetShown(NS.YO.Get("hover") == true) end)
        b:SetScript("OnLeave", function(self) self.light:Hide() end)
        P.boxes[i] = b
    end
    P.w = w
    return P
end
TB.BEHIND = { 0.025, 0.033, 0.042 }                                                                     -- art
--- The five of them, painted by what is set now. Drawn, never the real frames: your deck stays where it is.
function TB.Party()
    local f = TB.f
    local P = f and f.party
    if not P then return nil end
    local YO, k = NS.YO, 1.12
    local letters = math.max(11, 13 * k * YO.Letters() / 100)
    local bar, gap, row = RD.SwIcons(), 5, 0
    local tag = letters + 4
    local life = math.max(tag, 42 * k * RD.BoxHeight() / 100)
    local foot = bar and 17 or 0
    local h = life + (bar and 4 + foot or 0)
    local half = (P.w - gap) / 2
    local how, num, gold = YO.Get("colour"), YO.Get("num"), YO.Get("ring")
    local kick, cure = RD.Sw("kicks") and FG.KickSpell() ~= nil, RD.Sw("cures") and NS.FA and NS.FA.Cures and #NS.FA.Cures() > 0
    local me = UnitClass and NS.Plain(select(2, NS.UnitClass("player"))) or "SHAMAN"
    local top = 0
    for i, b in ipairs(P.boxes) do
        local who, wide = b.who, i == 1 and P.w or half
        local cls = FG.CLASS_COLOR[who[2] or me] or { 0, 0.44, 0.87 }                                   -- art
        b:ClearAllPoints() b:SetSize(wide, h)
        b:SetPoint("TOPLEFT", f.stage, "TOPLEFT", i > 1 and (i % 2 == 1) and half + gap or 0, -(i > 1 and (math.floor(i / 2)) * (h + gap) or 0))
        local lost = RU.LOST
        b.lost:ClearAllPoints() b.lost:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0) b.lost:SetSize(wide, life) b.lost:SetColorTexture(lost[1], lost[2], lost[3], 1)
        local c = how == "own" and YO.Own() or how == "health" and byHealth(who[3]) or cls
        b.hp:ClearAllPoints() b.hp:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0) b.hp:SetSize(wide * who[3] / 100, life) b.hp:SetColorTexture(c[1], c[2], c[3], 1)
        b.light:SetAllPoints(b.lost)
        b.name:SetFont(RU.FONT, letters, "") b.num:SetFont(RU.FONT, letters, "") b.word:SetFont(RU.FONT, math.min(letters, 14), "")      -- (before any word: the game throws at a label without a font)
        local names = RD.Sw("names")
        b.name:ClearAllPoints() b.name:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -2)
        b.name:SetText(names and who[1] or "")
        local n = gold == "me" and not who[2] or gold == "target" and i == 1
        local ink = n and YO.GOLD or how and YO.Ink(cls) or RU.INK
        b.name:SetTextColor(ink[1], ink[2], ink[3], 1)
        local said = num and who[3] < 100 and (num == "pct" and who[3] .. "%" or ("-%.1fk"):format((100 - who[3]) * 0.042)) or ""
        b.num:ClearAllPoints()
        if names then b.num:SetPoint("LEFT", b.name, "RIGHT", 5, 0) else b.num:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -2) end
        b.num:SetText(said) b.num:SetTextColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], 1)
        b.tag:SetShown(names or said ~= "")
        b.tag:ClearAllPoints() b.tag:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
        b.tag:SetPoint("BOTTOMRIGHT", said ~= "" and b.num or b.name, "BOTTOMRIGHT", 5, -2)
        local lit = kick and i == 1 and "kick" or cure and i == 4 and "cure" or nil
        b.foot:SetShown(bar) b.pow:SetShown(bar and RD.Sw("resbar")) b.lit:SetShown(bar and lit ~= nil)
        b.word:SetText(bar and lit and (lit == "kick" and FG.KickSpell() or "CURE") or "")
        b.line:SetShown(RD.Sw("timeline") and i == 1)
        if bar then
            b.foot:ClearAllPoints() b.foot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0) b.foot:SetSize(wide, foot) b.foot:SetColorTexture(RU.FOOT[1], RU.FOOT[2], RU.FOOT[3], 1)
            local p = RU.POWER[who[4]]
            b.pow:ClearAllPoints() b.pow:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0) b.pow:SetSize(wide * who[5] / 100, foot) b.pow:SetColorTexture(p[1], p[2], p[3], 1)
            -- an interrupt or cures alone fill the row, both share it (RU.Row)
            local share = kick and cure and wide / 2 or wide
            b.lit:ClearAllPoints() b.lit:SetPoint(lit == "cure" and "BOTTOMRIGHT" or "BOTTOMLEFT", b, lit == "cure" and "BOTTOMRIGHT" or "BOTTOMLEFT", 0, 0) b.lit:SetSize(share, foot)
            if lit == "cure" then b.lit:SetColorTexture(0.05, 0.42, 0.16, 1) else b.lit:SetColorTexture(0.55, 0.12, 0.10, 1) end        -- art
            b.word:SetTextColor(1, 1, 1, 1)
            b.word:ClearAllPoints() b.word:SetPoint("CENTER", b.lit, "CENTER", 0, 0)
        end
        b.line:ClearAllPoints() b.line:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -life - 1) b.line:SetSize(wide * 0.6, 2) b.line:SetColorTexture(GOLDLINE[1], GOLDLINE[2], GOLDLINE[3], 1)
        local e = RD.Sw("edges") and who[6]
        b.edge:SetShown(e and true or false)
        if e then local q = e == "red" and RED or AMBER b.edge:SetColorTexture(q[1], q[2], q[3], 1) end
        top = math.max(top, (i > 1 and math.floor(i / 2) or 0) * (h + gap) + h)
    end
    local g = RD.Sw("ground") and NS.TP.GroundOf()
    P.ground:SetShown(g and true or false)
    if g then
        P.ground:ClearAllPoints() P.ground:SetPoint("TOPLEFT", f.stage, "TOPLEFT", -8, 8) P.ground:SetPoint("BOTTOMRIGHT", f.stage, "TOPLEFT", P.w + 8, -top - 8)
        P.ground:SetColorTexture(TB.BEHIND[1], TB.BEHIND[2], TB.BEHIND[3], g.a)
    end
    P.high = top
    if TB.CueShow then TB.CueShow() end
    return P
end

function TB.Build()
    G = glass()
    if TB.f or not G then return TB.f end
    local f = G.Window({ name = "BiSHealingTablet", title = "BiS> Healing", w = TB.W, h = TB.H, place = function(pos) radar().tablet = pos end, close = function() TB.Close() end })
    TB.f = f
    if _G.UISpecialFrames then table.insert(_G.UISpecialFrames, "BiSHealingTablet") end
    f.nav = {}
    for i, page in ipairs(TB.PAGES) do
        local b = TB.Key(f.body, { word = page.word, w = TB.NAV - 16, h = 34, size = 14, left = true, fn = function() TB.Show(page.key) end })
        b:SetPoint("TOPLEFT", f.body, "TOPLEFT", 10, -10 - (i - 1) * 38)
        f.nav[i] = b
    end
    local w = TB.W - TB.NAV - TB.SIDE - 28
    f.pages, f.pageW = {}, w
    f.title2 = G.Text(f.body, 20, "ink", { how = "LEFT" })
    f.title2:SetPoint("TOPLEFT", f.body, "TOPLEFT", TB.NAV + 14, -12)
    f.back = TB.Key(f.body, { word = "Back", w = 52, h = 26, fit = true, fn = function() TB.Show(TB.BEHINDS[TB.page] and TB.BEHINDS[TB.page][2] or TB.before) end })
    f.back:SetPoint("LEFT", f.title2, "RIGHT", 12, 0)
    f.sub = G.Text(f.body, 14, "ink2", { how = "LEFT" })          -- (a name that wants a word more: what the page is for)
    f.sub:SetPoint("BOTTOMLEFT", f.title2, "BOTTOMRIGHT", 14, 1)
    -- the search: what you type is looked for on every page
    local hole = well(CreateFrame("Frame", nil, f.body), 8)
    hole:SetPoint("TOPLEFT", f.body, "TOPLEFT", TB.NAV + 14 + w - 12 - TB.FIND, -10) hole:SetSize(TB.FIND, 28)
    local e = CreateFrame("EditBox", nil, hole)
    f.find = e
    e:SetPoint("TOPLEFT", hole, "TOPLEFT", 0, 0) e:SetPoint("BOTTOMRIGHT", hole, "BOTTOMRIGHT", 0, 0)
    e:SetAutoFocus(false) e:SetMaxLetters(40) e:SetTextInsets(10, 10, 0, 0)
    G.Size(e, 14) G.Wear(e, "ink", "ink")
    e.hint = G.Text(e, 14, "dim", { how = "LEFT", text = "Find a setting" }) e.hint:SetPoint("LEFT", e, "LEFT", 10, 0)
    e:SetScript("OnTextChanged", function(self) TB.Look4(self:GetText()) end)
    e:SetScript("OnEscapePressed", function(self) if TB.query ~= "" then self:SetText("") else self:ClearFocus() end end)
    e:SetScript("OnEnterPressed", function(self)
        local best = TB.query ~= "" and TB.Find(TB.query)[1]
        self:ClearFocus()
        if best then TB.Go(best.e) end
    end)
    f.note = G.Text(f.body, 13, "dim", { how = "LEFT", wrap = true })
    f.note:SetPoint("BOTTOMLEFT", f.body, "BOTTOMLEFT", TB.NAV + 14, 12) f.note:SetWidth(w)
    local side = CreateFrame("Frame", nil, f.body)
    f.side = side
    side:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", -10, -8) side:SetPoint("BOTTOMRIGHT", f.body, "BOTTOMRIGHT", -10, 10) side:SetWidth(TB.SIDE - 10)
    side.pane = CreateFrame("Frame", nil, side) side.pane:SetAllPoints(side)
    side.grass = G.Rounded(side.pane, "BACKGROUND", G.RADIUS.card) side.grass:SetColorTexture(0.27, 0.33, 0.27, 1)      -- art (a bit of the world, so a see-through ground is seen)
    f.stage = CreateFrame("Frame", nil, side)
    f.stage:SetPoint("TOPLEFT", side, "TOPLEFT", 14, -40) f.stage:SetSize(TB.SIDE - 38, 10)
    f.sideWord = G.Text(f.stage, 13, "ink", { how = "LEFT", night = true, text = "Pretend people" })
    f.sideWord:SetPoint("BOTTOMLEFT", f.stage, "TOPLEFT", 0, 14)
    f.party = buildParty(f.stage, TB.SIDE - 38)
    f:HookScript("OnHide", TB.Away)
    G.OnLook(TB.Dress)
    return f
end
--- What stands in the search box: the page of what fits it, and back to where you were when it is empty.
function TB.Look4(typed)
    typed = (typed or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if TB.f then TB.f.find.hint:SetShown(typed == "") end
    if typed == TB.query then return end
    TB.query = typed
    if typed ~= "" then
        if TB.page ~= "find" then TB.before = TB.page end
        if TB.f and TB.f.pages.find then TB.f.pages.find.list.at = 0 end
        TB.Show("find")
    elseif TB.page == "find" then TB.Show(TB.before) end
end
--- Everything on the open page, and the party beside it. `see` = the line that must be in sight.
function TB.Paint(see)
    local f = TB.f
    if not (f and TB.page and f.pages[TB.page]) then return false end
    local home = TB.BEHINDS[TB.page] and TB.BEHINDS[TB.page][2] or TB.page
    for i, page in ipairs(TB.PAGES) do local on = page.key == home f.nav[i]:Kind(on and "fill" or "card") f.nav[i]:Stay(on) end
    local wide = TB.page == "trinkets" or TB.page == "clicks" or TB.page == "sound"       -- (they take the whole width: nobody stands beside them)
    f.stage:SetShown(not wide) f.side.pane:SetShown(not wide)
    f.find:GetParent():SetShown(TB.page ~= "sound")                -- (that page has its own search: one of each)
    f.note:SetWidth(f.pageW + (wide and TB.SIDE or 0))
    f.title2:SetText(TB.PageWord(TB.page))
    f.sub:SetText("")
    for _, p in ipairs(TB.PAGES) do if p.key == TB.page then f.sub:SetText(p.sub or "") end end
    f.back:SetShown(TB.BEHINDS[TB.page] ~= nil)
    if see and f.pages[TB.page].list then f.pages[TB.page].list:See(see) end
    TB.PAINT[TB.page](f.pages[TB.page])
    TB.Party()
    return true
end
function TB.Show(key)
    local f = TB.Build()
    if not f then return false end
    if NS.FI then NS.FI.Close() end                            -- (what you press here counts, not what a question above the deck had in mind)
    key = key or TB.page or "frames"
    if not TB.BUILD[key] then return false end
    if TB.page ~= key then TB.got, TB.open, TB.cue, TB.lit, TB.mod = nil, nil, nil, nil, "" TB.Away() end
    TB.page = key
    if key ~= "find" and TB.query ~= "" then TB.query = "" f.find:SetText("") f.find.hint:Show() f.find:ClearFocus() end
    if key == "buffs" and NS.RI then NS.RI.Look() end                    -- (a buff of yours it does not know yet)
    for k, p in pairs(f.pages) do p:SetShown(k == key) end
    if not f.pages[key] then
        local p = CreateFrame("Frame", nil, f.body)
        p:SetPoint("TOPLEFT", f.body, "TOPLEFT", TB.NAV + 14, -46) p:SetSize(f.pageW, TB.H - G.HEAD - 46 - 50)
        f.pages[key] = p
        TB.BUILD[key](p, f.pageW)
    end
    TB.Say("")
    if not f:IsShown() then f:Place(radar().tablet) f:Show() end
    TB.Paint()
    return true
end
function TB.Close() if TB.f and TB.f:IsShown() then TB.f:Hide() return true end return false end
--- What a page started goes with it: the buffs' try-out, the sound picker.
function TB.Away()
    if TB.f and TB.f.find then TB.f.find:ClearFocus() end
    if NS.RI and NS.RI.try then NS.RI.TryStop() end
    if NS.SA and NS.SA.pick then NS.SA.pick:Hide() end
end
--- Open, or away. A page that is not the open one: it turns to that page.
function TB.Toggle(key)
    if TB.f and TB.f:IsShown() and key and TB.page ~= key then return TB.Show(key) end
    if TB.Close() then return false end
    if fight() then NS.Print("your settings open after the fight") return false end
    if not glass() then return NS.UI and NS.UI.Open and NS.UI.Open() end
    return TB.Show(key)
end
--- THE ONE DOOR (29 Dec 2026): the minimap button, the button on the deck, a right-click on a trinket and every word come through here. Without a page: where you
--- were last. nil = the family's kit is not in the game: the caller opens its old window.
function TB.Door(key, stay)
    if stay and not key and glass() and TB.f and TB.f:IsShown() then return true end    -- (another addon asks: open, never away)
    if not glass() then return nil end
    local d = TB.DOORS[key]
    local page, open = d and d[1] or key, d and d[2]
    if TB.f and TB.f:IsShown() and TB.page == page and (stay or open and not TB.IsOpen(open)) then TB.open = open TB.Reveal() TB.Paint() return true end
    if not TB.Toggle(page) then return false end
    if open then TB.open = open TB.Reveal() TB.Paint() end
    return true
end
-- ------------------------------------------------------------------ for the probe deck: every page, opened and looked at
--- Words the game cut with dots, anywhere in the window.
function TB.Cut(f, out)
    out = out or {}
    if f.IsForbidden and f:IsForbidden() or f.IsShown and not f:IsShown() then return out end
    for _, r in ipairs({ f:GetRegions() }) do
        if r.IsTruncated and r:IsShown() and r:IsTruncated() then out[#out + 1] = tostring(r:GetText()) end
    end
    for _, c in ipairs({ f:GetChildren() }) do TB.Cut(c, out) end
    return out
end
TB.SHOTS = { { "frames" }, { "frames", "more" }, { "frames", "colour" }, { "layout", "more" }, { "controls", "more" }, { "clicks" }, { "clicks", "pick" }, { "bars" }, { "trinkets" },
             { "bars", "more" }, { "buffs", "watch" }, { "buffs", "rip" }, { "buffs", "more" }, { "combat" }, { "combat", "more" }, { "sound" }, { "connected" }, { "general", "more" },
             { "share" }, { "find", "kick" }, { "find", "mana" } }
--- { id, title, wait, Stage, Clear, Say }. It opens pages and lines and picks a click to look at: nothing is set.
function TB.Shots()
    local out, was, more = {}, TB.page, TB.more
    for i, s in ipairs(TB.SHOTS) do
        out[i] = { id = "tab-" .. s[1] .. (s[2] and "-" .. s[2] or ""), title = s[1], wait = 0.6,
            Stage = function()
                if fight() then return nil, "in a fight" end
                TB.more, TB.shareMode = {}, "export"
                if not TB.Show(s[1] == "find" and "frames" or s[1]) then return nil, "no glass in the game" end
                local l = TB.f.pages[TB.page].list
                if s[1] == "find" then TB.f.find:SetText(s[2])
                elseif s[2] == "pick" then TB.got = nil TB.Press("left", "")
                elseif s[2] == "more" then TB.more[s[1]] = true TB.Paint() l.at = 999 TB.Paint()      -- (its foot: the rare ones, as far down as it goes)
                elseif s[2] then
                    TB.open = s[2]
                    if TB.BY[s[2]].look then TB.cue = s[2] end
                    TB.Reveal() TB.Paint()
                end
                return TB.f
            end,
            Say = function()
                local ok, cut = pcall(TB.Cut, TB.f)
                local l = TB.f.pages[TB.page].list
                return ("%d lines, %d on the page; the game's colour wheel %s"):format(l and #l.lines or 0, l and l.n or 0, _G.ColorPickerFrame and _G.ColorPickerFrame.SetupColorPickerAndShow and "is there" or "is not there"),
                    ok and (#cut > 0 and "cut: " .. table.concat(cut, " | ") or "no word cut") or "could not look: " .. tostring(cut)
            end,
            Clear = function() TB.got, TB.cue, TB.more = nil, nil, more TB.Close() TB.page = was end }
    end
    return out
end

TB.events = CreateFrame("Frame")
TB.events:RegisterEvent("PLAYER_REGEN_DISABLED")
TB.events:SetScript("OnEvent", function() TB.Close() end)
