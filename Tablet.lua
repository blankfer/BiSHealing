--[[ THE TABLET (28 Dec 2026): ONE WINDOW FOR EVERYTHING IN HEALING. Arn: "people are sticklers about their frames so we make a whole thing where they can customize
  colors and all that stuff when we make a new options window and a new binds window"; his picks of https://claude.ai/artifact/Fyq7SKp9QZZEg8z7NG6PGu: words at the
  side, a click is set by pressing it on a box. Mine where he left it open: the pretend party stands in the window, a few good looks come first.
    Nine pages (29 Dec 2026, sorted the way the game sorts its own options), a search on top, what is rare under "More". WHAT stands on them is one list: Pages.lua.
    Your clicks     a page behind Controls: press the box the way you want to click, then pick what it does (Mouse.lua's binds)
    Share           a page behind General: the line that carries how yours is set
  It keeps nothing of its own but its place: every press goes through the setters the old windows use. They stay until this one was seen working.
  Look, keys and letters are the family's (Libs\BiSKit\Glass.lua). NOTHING SECURE IN HERE. Never in a fight: it goes when one starts and does not open in one.
  `/bish tablet`. TB.Lines(page) = what a list holds; TB.Act(line) = what a press on one does: the suite presses the same. ]]
local _, NS = ...
local TB, RD, RU, FG = {}, NS.RD, NS.RU, NS.FG
NS.TB = TB

TB.W, TB.H, TB.NAV, TB.SIDE = 800, 560, 146, 252                 -- 1.43 to 1
TB.FIND = 150                                                     -- the search box
TB.ROW, TB.ROWS = 28, 15                                          -- a line of a list; how many stand on a page
TB.PAGES = { { key = "frames", word = "Frames" }, { key = "layout", word = "Layout" }, { key = "controls", word = "Controls" }, { key = "bars", word = "Action bars" },
             { key = "buffs", word = "Buffs and debuffs" }, { key = "combat", word = "Combat" }, { key = "sound", word = "Sound" }, { key = "connected", word = "Connected" },
             { key = "general", word = "General" } }
--- Pages behind one of them: the word on top, and whose key at the side stays lit.
TB.BEHINDS = { clicks = { "Your clicks", "controls" }, share = { "Share", "general" }, find = { "Search" } }
--- What the older words open: the page, and what stands open on it.
TB.DOORS = { trinkets = { "bars", "trinket13" }, cues = { "buffs" }, buffs = { "buffs", "watch" } }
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
--- You pressed the box that way.
function TB.Press(slot, mod)
    if not TB.SAYS[slot or ""] then return nil end
    TB.got = { mod or TB.Mod(), slot }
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
    if not g then TB.Say("First click the box the way you want to click.") return false end
    if fight() then TB.Say("After the fight.") return false end
    local key = TB.side .. g[1]
    if cast then FM.Set(key, g[2], FM.Landing(key, g[2], cast)) else FM.Clear(key, g[2]) end
    after()
    TB.Say(TB.Words(g[1], g[2]) .. (cast and ": " .. FM.CallWords(FM.Get(key, g[2]), { attr = true }) or " is free again") .. ".")
    return true
end
--- What the cursor carries (a spell or a macro out of the book), onto a click.
function TB.Drop(mod, slot)
    local spell = NS.FM.CursorSpell()
    if not spell then return false end
    if mod then TB.got = { mod, slot } end
    local done = TB.Bind(spell)
    if done and ClearCursor then ClearCursor() end
    return done
end
function TB.Rank()
    local g = TB.got
    if not g or fight() then return nil end
    local new = NS.FM.CycleRank(TB.side .. g[1], g[2])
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
    local was = TB.open
    TB.lit = nil
    if l.kind == "bind" then
        if not TB.Drop(l.mod, l.slot) then TB.got = { l.mod, l.slot } end
    elseif fight() then TB.Say("After the fight.") return false
    elseif l.kind == "switch" and not l.act then return TB.Flip(l)
    elseif l.kind == "order" then RU.MoveTotem(l.words[i or 1].slot)
    elseif l.kind == "step" then
        if i ~= 3 and i ~= 4 then return false end
        why = quiet(l.by, i == 3 and -1 or 1)
    elseif l.act then why = quiet(l.act, row)
    else return false end
    if TB.open ~= was then TB.Reveal() end
    TB.Paint()
    if type(why) == "string" then TB.Say(why) end
    return true
end

-- ------------------------------------------------------------------ the window
local G
function TB.Say(text)
    local f = TB.f
    if f then f.note:SetText(text and text ~= "" and text or "") end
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
--- A row of keys, one of them on: { { value, word }, ... }.
local function seg(p, y, title, list, get, set)
    local s = { keys = {} }
    s.title = text(p, 13, "dim", 0, y, nil, { how = "LEFT", text = title })
    local x = 0
    for i, v in ipairs(list) do
        local b = G.Key(p, { word = v[2], h = 26, w = 56, fit = true, fn = function() set(v[1]) TB.Paint() end })
        if i == 1 then b:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y - 18) else b:SetPoint("LEFT", s.keys[i - 1], "RIGHT", 6, 0) end
        s.keys[i] = b
    end
    function s:Paint() for i, v in ipairs(list) do self.keys[i]:Kind(get() == v[1] and "fill" or "card") end end
    return s
end
TB.BUILD = {}
TB.PAINT = {}

--- A list that rolls with the wheel: `rows` lines of TB.Lines(page), the rest under them.
local function list(p, page, y, rows, w)
    local L = CreateFrame("Frame", nil, p)
    L:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y) L:SetSize(w, rows * TB.ROW)
    L.at, L.rows, L.n, L.page = 0, {}, rows, page
    L:EnableMouseWheel(true)
    L:SetScript("OnMouseWheel", function(self, d) self.at = self.at - d * 3 self:Paint() end)
    L.thumb = G.Wear(L:CreateTexture(nil, "OVERLAY"), "ground", "dim", 0.6)
    L.thumb:SetWidth(3)
    local function row(i)
        local b = CreateFrame("Button", nil, L)
        b:SetPoint("TOPLEFT", L, "TOPLEFT", 0, -(i - 1) * TB.ROW) b:SetSize(w - 12, TB.ROW)
        b.wash = G.Wear(G.Rounded(b, "BACKGROUND", 8), "ground", "ink", 0.10) b.wash:Hide()
        b.icon = b:CreateTexture(nil, "ARTWORK") b.icon:SetSize(20, 20) b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
        b.name = G.Text(b, 14, "ink", { how = "LEFT" })
        b.says = G.Text(b, 14, "accent", { how = "RIGHT" }) b.says:SetPoint("RIGHT", b, "RIGHT", -8, 0)
        b.hold = CreateFrame("Button", nil, b) b.hold:SetSize(32, 16) b.hold:SetPoint("RIGHT", b, "RIGHT", -8, 0)
        b.hold:SetScript("OnClick", function() if b.line then TB.Flip(b.line) end end)
        b.track = G.Rounded(b.hold, "ARTWORK", 8)
        b.knobAt = CreateFrame("Frame", nil, b.hold) b.knobAt:SetSize(12, 12)
        b.knob = G.Rounded(b.knobAt, "OVERLAY", 6)
        b.chips = {}
        for k = 1, 4 do
            b.chips[k] = b:CreateTexture(nil, "OVERLAY")
            b.chips[k]:SetSize(12, 12) b.chips[k]:SetPoint("RIGHT", b, "RIGHT", -36 - (4 - k) * 14, 0)
        end
        b.keys = {}
        for k = 1, 4 do
            local q = G.Key(b, { word = "", w = 52, h = 22, size = 13, fn = function() TB.Act(b.line, k) end })
            q:SetPoint("RIGHT", b, "RIGHT", -8 - (4 - k) * 56, 0)
            tells(q, function() return b.line and b.line.tip end)
            b.keys[k] = q
        end
        b.up = G.Key(b, { word = "Up", w = 36, h = 22, size = 13, fn = function()
            if fight() then TB.Say("After the fight.") return end
            local why = b.line and b.line.up and b.line.up()
            TB.Paint()
            if type(why) == "string" then TB.Say(why) end
        end })
        b.up:SetPoint("RIGHT", b.hold, "LEFT", -8, 0)
        b:SetScript("OnClick", function(self) if self.line and self.line.kind ~= "order" then TB.Act(self.line, nil, self) end end)
        b:SetScript("OnReceiveDrag", function(self) if self.line and self.line.kind == "bind" then TB.Drop(self.line.mod, self.line.slot) end end)
        local function over(on)
            local l = b.line
            if not on or not l or l.kind == "head" or l.kind == "note" then b.wash:SetShown(l and l.lit or false) TB.Say("") if GameTooltip then GameTooltip:Hide() end return end
            b.wash:Fit() b.wash:Show() TB.Say(l.tip)
            if l.item and GameTooltip and GameTooltip.SetHyperlink then
                GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
                if pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. l.item) then GameTooltip:Show() end
            end
        end
        for _, q in ipairs({ b, b.hold }) do q:SetScript("OnEnter", function() over(true) end) q:SetScript("OnLeave", function() over(false) end) end
        L.rows[i] = b
        return b
    end
    function L:Dress(b, l)
        local kind = l.kind
        b.line = l
        local low, sw, at = kind == "head", kind == "switch", 8
        local chips = l.chips
        local tex = l.icon or kind == "bind" and TB.Icon(l.cast)
        if tex then at = 34 elseif kind == "option" then at = l.sub and 60 or 44 elseif l.sub then at = 24 end
        b.name:ClearAllPoints()
        b.name:SetPoint(low and "BOTTOMLEFT" or "LEFT", b, low and "BOTTOMLEFT" or "LEFT", at, low and 4 or 0)
        G.Wear(b.name, "ink", (low or kind == "note" or l.item and not TB.IsOn(l)) and "dim" or (l.open or kind == "more" or kind == "option" and l.on) and "accent" or "ink")
        G.Size(b.name, low and 12 or 14)
        b.name:SetText(l.name)
        b.icon:SetShown(tex and true or false)
        if tex then b.icon:SetTexture(tex) b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
        -- the right side: the knob (and Up), the word, or a number between its keys. The name has the rest
        local wide = self:GetWidth() - 12
        local right = sw and 48 + (l.up and 44 or 0) or kind == "order" and 232 or kind == "step" and 120 or 8
        local says = kind == "option" and (l.on and "on" or "") or l.says or ""
        b.says:ClearAllPoints() b.says:SetPoint("RIGHT", b, "RIGHT", -right, 0)
        b.says:SetWidth(0)
        b.says:SetText(says)
        local most = kind == "bind" and wide - 178 or 190                                    -- (the word takes what it needs, the name has the rest)
        local room = says == "" and 0 or math.min(most, math.ceil(b.says:GetStringWidth()) + 2)
        b.says:SetWidth(math.max(1, room))
        if chips then right = right + 84 end
        for k, t in ipairs(b.chips) do
            local c = chips and chips[k - 4 + #chips]
            t:SetShown(c and true or false)
            if c then t:SetColorTexture(c[1], c[2], c[3], 1) end
        end
        b.name:SetWidth(math.max(40, wide - at - right - room - (room > 0 and 8 or 0)))
        b.hold:SetShown(sw)
        b.up:SetShown(sw and l.up ~= nil)
        if sw then
            local on = TB.IsOn(l)
            b.on = on
            -- (off = a quarter of the letters' colour: "line2" is white in some colours, and the white knob was gone in it, live 29 Dec 2026)
            G.Wear(b.track, "ground", on and "fill" or "ink", on and 1 or 0.25)
            G.Wear(b.knob, "ground", on and "onFill" or "ink")
            b.knobAt:ClearAllPoints() b.knobAt:SetPoint("LEFT", b.hold, "LEFT", on and 18 or 2, 0)
        end
        for k, q in ipairs(b.keys) do
            q:SetShown(kind == "order" or kind == "step" and k > 2)
            if kind == "order" then q:Say(l.words[k].word) elseif kind == "step" and k > 2 then q:Say(k == 3 and "-" or "+") end
        end
        if l.lit then b.wash:Fit() b.wash:Show() else b.wash:Hide() end
    end
    --- That line in sight. `under` = with what is open under it.
    function L:See(key, under)
        for i, l in ipairs(TB.Lines(self.page)) do
            if l.key == key then
                if i <= self.at + 1 or i > self.at + self.n - (under and 7 or 1) then self.at = math.max(0, i - (under and 3 or 4)) end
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
        for i = 1, math.max(self.n, #self.rows) do
            local l = i <= self.n and lines[self.at + i] or nil
            if l and i == self.n and l.kind == "head" and self.at < most then l = nil end          -- (a heading with nothing under it yet)
            local b = self.rows[i] or l and row(i)
            if b then b:SetShown(l and true or false) if l then self:Dress(b, l) end end
        end
        self.thumb:SetShown(most > 0)
        if most > 0 then
            local h = self.n * TB.ROW
            local t = math.max(24, h * self.n / #lines)
            self.thumb:SetHeight(t) self.thumb:ClearAllPoints()
            self.thumb:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -(h - t) * self.at / most)
        end
    end
    return L
end

function TB.BUILD.clicks(p, w)
    p.who = seg(p, 18, "", { { "", "A friend" }, { "harm:", "An enemy" } }, function() return TB.side end, function(v) TB.side, TB.got, p.list.at = v, nil, 0 end)
    local b = CreateFrame("Button", nil, p)
    p.box = b
    b:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -36) b:SetSize(w, 78)
    b.lost = b:CreateTexture(nil, "BACKGROUND") b.lost:SetAllPoints(b)
    b.bar = b:CreateTexture(nil, "BORDER") b.bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0) b.bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0) b.bar:SetWidth(w * 0.72)
    b.tag = b:CreateTexture(nil, "ARTWORK") b.tag:SetColorTexture(RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], 1)
    b.word = G.Text(b, 15, "ink", { how = "CENTER", night = true })
    b.word:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.tag:SetPoint("TOPLEFT", b.word, "TOPLEFT", -10, 7) b.tag:SetPoint("BOTTOMRIGHT", b.word, "BOTTOMRIGHT", 10, -7)
    b:SetScript("OnMouseDown", function(_, button) if not (GetCursorInfo and GetCursorInfo()) then TB.Press(NS.FM.PRESS[button]) end end)
    b:SetScript("OnReceiveDrag", function() TB.Drop() end)
    b:SetScript("OnMouseUp", function() if GetCursorInfo and GetCursorInfo() then TB.Drop() end end)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel", function(_, d) TB.Press(d > 0 and "wheelup" or "wheeldown") end)
    p.ask = text(p, 15, "ink", 0, -124, w)
    p.pics = {}
    p.off = G.Key(p, { word = "Take it off", w = 90, h = 26, fn = function() TB.Bind(nil) end })
    p.rank = G.Key(p, { word = "Rank", w = 76, h = 26, fit = true, fn = function() TB.Rank() end })
    tells(p.rank, "Press for the next rank you know.")
    p.head = text(p, 12, "dim", 8, -252, w)
    p.list = list(p, "clicks", 0, 5, w)
end
function TB.PAINT.clicks(p)
    p.who:Paint()
    local FM, g, b = NS.FM, TB.got, p.box
    local c = TB.side == "" and { 0.00, 0.44, 0.87 } or { 0.63, 0.17, 0.14 }                    -- art
    b.lost:SetColorTexture(RU.LOST[1], RU.LOST[2], RU.LOST[3], 1) b.bar:SetColorTexture(c[1], c[2], c[3], 1)
    b.word:SetText(g and "Or click another way" or "Click here the way you want to click")
    local cast = g and FM.Get(TB.side .. g[1], g[2])
    p.ask:SetText(g and TB.Words(g[1], g[2]) .. (cast and ": " .. FM.CallWords(cast, { attr = true }) or " does what?") or "With Shift, Ctrl, Alt or the wheel, too.")
    local all = g and TB.Choices() or {}
    for i = 1, math.max(#all, #p.pics) do
        local q, x = p.pics[i], all[i]
        if x and not q then
            q = CreateFrame("Button", nil, p)
            q:SetSize(34, 34)
            q:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) % 9 * 40, -148 - math.floor((i - 1) / 9) * 38)
            q.pic = q:CreateTexture(nil, "ARTWORK") q.pic:SetAllPoints(q)
            q.hl = q:CreateTexture(nil, "HIGHLIGHT") q.hl:SetAllPoints(q) q.hl:SetColorTexture(1, 1, 1, 0.22)      -- art
            q:SetScript("OnClick", function(self) TB.Bind(self.x.cast) end)
            q:SetScript("OnEnter", function(self) TB.Say(self.x.name) end)
            q:SetScript("OnLeave", function() TB.Say("") end)
            p.pics[i] = q
        end
        if q then
            q.x = x
            q:SetShown(x and true or false)
            if x and x.atlas and q.pic.SetAtlas then q.pic:SetAtlas(x.atlas) elseif x then q.pic:SetTexture(x.icon) q.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
        end
    end
    local y = -148 - math.ceil(#all / 9) * 38
    p.off:ClearAllPoints() p.off:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y)
    p.off:SetShown(cast and true or false)
    local _, _, heal = FM.Front(cast)
    local name, rank = FM.Split(heal or cast)
    local ranks = cast and name and FM.Ranks(name) or {}
    p.rank:ClearAllPoints() p.rank:SetPoint("LEFT", p.off, "RIGHT", 8, 0)
    p.rank:SetShown(#ranks > 1)
    if #ranks > 1 then p.rank:Say(rank or "Highest rank") end
    -- the list has the rest of the page
    y = g and y - (cast and 36 or 8) or -156
    p.head:ClearAllPoints() p.head:SetPoint("TOPLEFT", p, "TOPLEFT", 8, y)
    p.list:ClearAllPoints() p.list:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y - 18)
    p.list.n = math.max(3, math.floor((TB.H - G.HEAD - 96 + y - 18) / TB.ROW))
    p.list:SetHeight(p.list.n * TB.ROW)
    p.list:Paint()
    local n = FM.SpecGroups and FM.SpecGroups() or 1
    p.head:SetText(FM.CliqueOn and FM.CliqueOn() and "Clique has your clicks. This waits until it is off." or #p.list.lines == 0 and "Nothing is set yet."
        or "Your clicks now" .. (n > 1 and FM.SpecGroup() and " (talents " .. FM.SpecGroup() .. ")" or "") .. ". Drag a spell or a macro onto one.")
end
local function lists(key)
    TB.BUILD[key] = function(p, w) p.list = list(p, key, 0, TB.ROWS, w) end
    TB.PAINT[key] = function(p) p.list:Paint() end
end
for _, page in ipairs(TB.PAGES) do lists(page.key) end
lists("find")
--- What was opened comes into sight with what is under it.
function TB.Reveal()
    local p = TB.f and TB.f.pages[TB.page or ""]
    local key = TB.open and TB.open:match("[^/]*$")
    if p and p.list and key then p.list:See(key, true) end
end

-- the line that carries how yours is set: "export" shows it, "import" takes one
function TB.BUILD.share(p, w)
    p.words = text(p, 14, "ink", 0, 0, w, { how = "LEFT", wrap = true })
    local box = CreateFrame("Frame", nil, p)
    p.well = box
    box:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -64) box:SetSize(w, 220)
    G.Wear(G.Rounded(box, "BACKGROUND", 10), "ground", "sunken")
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
    p.go = G.Key(p, { word = "Use it", w = 110, h = 32, kind = "fill", fn = function() TB.Paste(e:GetText()) end })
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
        local b = G.Key(f.body, { word = page.word, w = TB.NAV - 16, h = 34, size = 14, kind = "quiet", fn = function() TB.Show(page.key) end })
        b:SetPoint("TOPLEFT", f.body, "TOPLEFT", 10, -10 - (i - 1) * 38)
        b.word:ClearAllPoints() b.word:SetPoint("LEFT", b, "LEFT", 10, 0) b.word:SetJustifyH("LEFT")
        f.nav[i] = b
    end
    local w = TB.W - TB.NAV - TB.SIDE - 28
    f.pages, f.pageW = {}, w
    f.title2 = G.Text(f.body, 20, "ink", { how = "LEFT" })
    f.title2:SetPoint("TOPLEFT", f.body, "TOPLEFT", TB.NAV + 14, -12)
    f.back = G.Key(f.body, { word = "Back", w = 52, h = 26, fit = true, fn = function() TB.Show(TB.BEHINDS[TB.page] and TB.BEHINDS[TB.page][2] or TB.before) end })
    f.back:SetPoint("LEFT", f.title2, "RIGHT", 12, 0)
    -- the search: what you type is looked for on every page
    local well = CreateFrame("Frame", nil, f.body)
    well:SetPoint("TOPLEFT", f.body, "TOPLEFT", TB.NAV + 14 + w - 12 - TB.FIND, -10) well:SetSize(TB.FIND, 28)
    G.Wear(G.Rounded(well, "BACKGROUND", 8), "ground", "sunken")
    local e = CreateFrame("EditBox", nil, well)
    f.find = e
    e:SetPoint("TOPLEFT", well, "TOPLEFT", 0, 0) e:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", 0, 0)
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
    for i, page in ipairs(TB.PAGES) do f.nav[i]:Kind(page.key == home and "card" or "quiet") end
    f.title2:SetText(TB.PageWord(TB.page))
    f.back:SetShown(TB.BEHINDS[TB.page] ~= nil)
    if see and f.pages[TB.page].list then f.pages[TB.page].list:See(see) end
    TB.PAINT[TB.page](f.pages[TB.page])
    TB.Party()
    return true
end
function TB.Show(key)
    local f = TB.Build()
    if not f then return false end
    key = key or TB.page or "frames"
    if not TB.BUILD[key] then return false end
    if TB.page ~= key then TB.got, TB.open, TB.cue, TB.lit = nil, nil, nil, nil TB.Away() end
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
TB.SHOTS = { { "frames" }, { "frames", "more" }, { "frames", "colour" }, { "layout", "more" }, { "controls", "more" }, { "clicks" }, { "clicks", "pick" }, { "bars" }, { "bars", "trinket13" },
             { "bars", "more" }, { "buffs", "watch" }, { "buffs", "rip" }, { "buffs", "more" }, { "combat" }, { "combat", "more" }, { "sound", "cuesound" }, { "connected" }, { "general", "more" },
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
                elseif s[2] == "pick" then TB.Press("left", "")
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
