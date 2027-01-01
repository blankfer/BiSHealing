--[[ BiSHealing / ResList.lua (NS.RL) - EVERYONE DEAD, AND WHO IS ALREADY RESSING THEM, under the deck's RES button (14 Dec 2026).

  Arn, 14 Dec: "the rez function no good, when i click shift on the rez button i want a pop out window" ... "a priolist pop out
  people that can res on top everyone else at the bottom people with no mana at the bottom bottom, but i want it to show that the
  person is being rez so i dont waste time" ... "the most important thing is that it shows that someone is already being ressed by
  someone" ... "if it shows the name of the person that is ressing even better so i know its working". His pick: A of
  https://claude.ai/artifact/YTkziPbWmyJPEiYP8vD8So (a list under the button, as the CALL peek).

  Shift held over RES: a panel under it, one row a dead person in FN.ResList's order (healers, then who can res, then the other
  mana users, no mana last), their name in class colour and a word on the right:
    REZ: <name>    a res is being cast on them right now (a BiS healer's claim, or the game's "res coming" + who casts it)
    REZ'D: <name>  it landed - they have not accepted yet
    RANGE / LOS    too far / the last res on them failed on line of sight
    NEXT           the one the RES button itself casts on
  A busy row (someone on it) is dimmed - you still may click it. A click on a row resses that person: each row is a secure button
  whose spell and unit are written when the panel opens and refreshed while it shows - only ever out of a fight. A res is out of a
  fight only, so the panel is too: it never opens in one, and goes at PLAYER_REGEN_DISABLED (before the lockdown starts).
  It goes when the mouse leaves both RES and the panel, and when Shift goes up over RES itself.
  Lean: nothing runs until it shows; then one look at the mouse every RL.LOOK s and a repaint every RL.EVERY s. ]]
local _, NS = ...
local RD, FN = NS.RD, NS.FN
if not (RD and FN) then return end
local RL = {}
NS.RL = RL

RL.ROW, RL.W, RL.PAD, RL.HEAD, RL.MAX = 18, 230, 4, 16, 12
RL.FONT = "Fonts\\ARIALN.TTF"
RL.LOOK = 0.1               -- seconds between two looks at the mouse while it shows
RL.EVERY = 0.5              -- seconds between two repaints while it shows (who is ressing whom changes as you watch)
RL.BUSY_ALPHA = 0.45

for i, s in ipairs(RD.SW) do
    if s.key == "rez" then
        table.insert(RD.SW, i + 1, { key = "reslist", group = "DEAD", name = "Res list on Shift",
            tip = "Hold Shift over RES: everyone dead, best first (healers, then who can res, then mana users, no mana last), and who is already ressing each one. Click a name to res them. Out of a fight only." })
        break
    end
end
if RD.SW_PRESETS and RD.SW_PRESETS.full then RD.SW_PRESETS.full.reslist = true end

local function plain(v) if NS.Plain then return NS.Plain(v) end return v end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if ok then return plain(a) end
end
local function combat() return InCombatLockdown and InCombatLockdown() and true or false end
local function colour(name)
    local T = _G.BiSTheme
    if T and T.rgb then return T.rgb(name) end
    return 1, 1, 1
end
local function classColour(class)
    local c = NS.FG and NS.FG.CLASS_COLOR and NS.FG.CLASS_COLOR[class or ""]
    if c then return c[1], c[2], c[3] end
    return colour("ink")
end
local function over(f) return f and f:IsVisible() and f.IsMouseOver and ask(f.IsMouseOver, f) == true or false end

--- The word on a row's right and its colour name: who is ressing them first (Arn: "the most important thing"), then why the
--- RES button goes past them, then NEXT.
function RL.Word(e)
    if e.by then
        local who = e.by == true and "" or (": " .. e.by)
        return (e.how == "pending" and "REZ'D" or "REZ") .. who, "gold"
    end
    if e.los then return "LOS", "warn" end
    if e.far then return "RANGE", "warn" end
    if e.next then return "NEXT", "good" end
    return "", "ink"
end

function RL.On() return not RD.Sw or RD.Sw("reslist") ~= false end

function RL.Build()
    if RL.frame then return RL.frame end
    local f = CreateFrame("Frame", "BiSHealingResList", UIParent)
    RL.frame = f
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:Hide()
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    local r, g, b = colour("sunken")
    bg:SetColorTexture(r * 0.5, g * 0.5, b * 0.5, 0.96)
    local top = f:CreateTexture(nil, "BORDER")
    top:SetPoint("TOPLEFT") top:SetPoint("TOPRIGHT") top:SetHeight(1)
    top:SetColorTexture(colour("accent"))
    f.head = f:CreateFontString(nil, "ARTWORK")
    f.head:SetFont(RL.FONT, 10, "")
    f.head:SetPoint("TOPLEFT", f, "TOPLEFT", RL.PAD + 2, -RL.PAD)
    f.head:SetTextColor(colour("accent"))
    f.more = f:CreateFontString(nil, "ARTWORK")
    f.more:SetFont(RL.FONT, 10, "")
    f.more:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", RL.PAD + 2, RL.PAD)
    f.more:SetTextColor(colour("muted"))
    f.code = f:CreateFontString(nil, "ARTWORK")
    f.code:SetFont(RL.FONT, 8, "")
    f.code:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 2)
    f.code:SetAlpha(0.45)
    f.rows = {}
    f:SetScript("OnUpdate", function(self, dt)
        self.t = (self.t or 0) + (dt or 0)
        self.p = (self.p or 0) + (dt or 0)
        if self.t < RL.LOOK then return end
        self.t = 0
        if combat() or not RL.Over() then RL.Hide() return end
        if self.p >= RL.EVERY then self.p = 0 RL.Paint() end
    end)
    return f
end

--- Row i: a secure button (a click resses its person), made out of a fight only.
function RL.Row(i)
    local f = RL.frame
    local b = f.rows[i]
    if b or combat() then return b end
    b = CreateFrame("Button", "BiSHealingResRow" .. i, f, "SecureActionButtonTemplate")
    f.rows[i] = b
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -RL.PAD - RL.HEAD - (i - 1) * RL.ROW)
    b:SetSize(RL.W - 4, RL.ROW)
    b:RegisterForClicks("AnyDown")              -- as the grid's cells: a bare LeftButtonDown no-ops on a secure button
    local r, g, bl = colour("accent")
    b.wash = b:CreateTexture(nil, "HIGHLIGHT")  -- the row pops on hover: a wash and a bar on its left (the family rule)
    b.wash:SetAllPoints(b)
    b.wash:SetColorTexture(r, g, bl, 0.22)
    b.bar = b:CreateTexture(nil, "HIGHLIGHT")
    b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT") b.bar:SetWidth(2)
    b.bar:SetColorTexture(colour("magenta"))
    b.dot = b:CreateTexture(nil, "ARTWORK")
    b.dot:SetSize(10, 10)
    b.dot:SetPoint("LEFT", b, "LEFT", 6, 0)
    b.name = b:CreateFontString(nil, "ARTWORK")
    b.name:SetFont(RL.FONT, 12, "")
    b.name:SetJustifyH("LEFT")
    b.name:SetPoint("LEFT", b.dot, "RIGHT", 6, 0)
    b.name:SetWidth(96)
    b.word = b:CreateFontString(nil, "ARTWORK")
    b.word:SetFont(RL.FONT, 11, "")
    b.word:SetJustifyH("RIGHT")
    b.word:SetPoint("RIGHT", b, "RIGHT", -6, 0)
    b.word:SetWidth(RL.W - 4 - 6 - 10 - 6 - 96 - 6)
    b:SetScript("OnEnter", function(self) RL.overUnit = self.unit end)
    b:SetScript("OnLeave", function(self) if RL.overUnit == self.unit then RL.overUnit = nil end end)
    return b
end

--- Fill the rows from FN.ResList. Secure writes only out of a fight (the panel never shows in one).
function RL.Paint()
    local f = RL.frame
    if not f or combat() then return false end
    local list, res = FN.ResList()
    local n = math.min(#list, RL.MAX)
    local busy = 0
    for _, e in ipairs(list) do if e.by then busy = busy + 1 end end
    f.head:SetText(("DEAD %d%s  -  CLICK TO RES"):format(#list, busy > 0 and ("  (" .. busy .. " being ressed)") or ""))
    f.more:SetText(#list > n and ("+%d more"):format(#list - n) or "")
    f.code:SetText((NS.VERSION or "?") .. " res " .. #list)
    f:SetSize(RL.W, RL.PAD * 2 + RL.HEAD + math.max(n, 1) * RL.ROW + (#list > n and 12 or 4))
    for i = 1, math.max(n, #f.rows) do
        local e = list[i]
        local b = i <= n and RL.Row(i) or f.rows[i]
        if b then
            if e and i <= n then
                if b.unit ~= e.unit or b.spell ~= res then
                    b:SetAttribute("*type1", "spell")
                    b:SetAttribute("*spell1", res)
                    b:SetAttribute("unit", e.unit)
                    b.unit, b.spell = e.unit, res
                end
                b.dot:SetColorTexture(classColour(e.class))
                b.name:SetText(e.name)
                b.name:SetTextColor(classColour(e.class))
                local w, c = RL.Word(e)
                b.word:SetText(w)
                b.word:SetTextColor(colour(c))
                b:SetAlpha(e.by and RL.BUSY_ALPHA or 1)
                b:Show()
            else
                b:Hide()
                b.unit = nil
            end
        end
    end
    return #list
end

--- Is the mouse where it should be: on RES with Shift down, or on the panel?
function RL.Over()
    if over(RD.res) and ask(IsShiftKeyDown) then return true end
    return over(RL.frame)
end

function RL.Show()
    if combat() or RD.inFight or not (RL.On() and RD.res and RD.res:IsVisible()) then return false end
    if not (over(RD.res) and ask(IsShiftKeyDown)) then return false end
    if #FN.ResList() == 0 then return false end
    local f = RL.Build()
    local k = RD.res:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local left, bottom = RD.res:GetLeft(), RD.res:GetBottom()
    if not (type(left) == "number" and type(bottom) == "number") then return false end
    f:SetScale(k)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + (RD.res:GetWidth() or 0) / 2 - RL.W / 2, bottom - 1)
    RL.Paint()
    f.t, f.p = 0, 0
    f:Show()
    if GameTooltip then GameTooltip:Hide() end
    return true
end

--- Gone. Never in a fight (its rows are secure): PLAYER_REGEN_DISABLED, which comes before the lockdown, puts it away.
function RL.Hide()
    if RL.frame and RL.frame:IsShown() and not combat() then RL.frame:Hide() end
    RL.overUnit = nil
end

--- RES itself: it takes the mouse while ANYONE lies dead, even when everyone is being ressed (no pick, no click) - so Shift
--- can still show who is on whom. And its words say Shift.
local arm = RD.ArmRes
function RD.ArmRes(...)
    local unit = arm(...)
    local b = RD.res
    if not b or combat() or RD.inFight or not RL.On() then return unit end
    if unit then
        if b.tip and not b.tip[2]:find("Shift", 1, true) then b.tip[2] = b.tip[2] .. "  Hold Shift: everyone dead and who is ressing them." end
    elseif #FN.ResList() > 0 then
        b:EnableMouse(true)
        b.tip = { "RES: nobody left", "Everyone dead is already being ressed, or waiting to accept.  Hold Shift: who is on whom." }
    end
    if not RL.hooked and b.HookScript then
        RL.hooked = true
        b:HookScript("OnEnter", function() pcall(RL.Show) end)
    end
    return unit
end

--- A res from a row that fails on line of sight: that person is gone past for a while (FN.NoteLOS), the row says LOS.
local heard = RD.HeardError
function RD.HeardError(msg, ...)
    if RL.overUnit and RL.frame and RL.frame:IsShown() and type(msg) == "string" and not (NS.Secret and NS.Secret(msg)) then
        local word = RD.ClickWords and RD.ClickWords()[msg]
        if word == "LOS" then
            FN.NoteLOS(RL.overUnit)
            RD.resDirty = true
            RL.Paint()
            return word
        end
    end
    return heard(msg, ...)
end

-- THE RES KEY: ONE PRESS, THE BEST ONE NOW (14 Dec 2026, Arn: "we wipe and i want ultimate quickness to get the raid back up ...
-- i want to be able to hold down the button or a keybind and it smartly goes down the list"). The pick is made AT THE PRESS
-- (PreClick, out of a fight - a secure button's attributes may be written then): whoever FN.ResTarget names right now - not
-- someone a res is coming to or landed on (yours included, so a press mid-cast aims at the next one and the game just says
-- you are busy), not out of reach, not a line-of-sight fail - so pressing again and again walks the list with no wait.
-- Two doors: the deck's RES button, and BiSHealingResNext - a hidden button for a key in BiS>Keybinds (Bindings.xml) that
-- works in either look, the deck shown or not. HOLDING the key: whether the game repeats a held CLICK binding on Forever is
-- UNVERIFIED (its "hold to keep casting" is an action-bar thing) - pressing again always works.
RL.BINDING = "Res the next one"
RL.KEYS = { { key = RL.BINDING, old = "CLICK BiSHealingResNext:LeftButton", click = "BiSHealingResNext" },
    { key = "Your target is a VIP (up with the tanks)", old = "BISHEALING_VIP" } }     -- (the names before 1 Jan 2027)
_G.BINDING_HEADER_BISHEALING = _G.BINDING_HEADER_BISHEALING or "BiS> Healing"

--- Aim a res button at the best one now. Out of a fight only. Answers the unit, or nil (then the press does nothing).
function RL.Aim(b)
    if not b or combat() then return nil end
    local res = NS.FM and NS.FM.ResSpell and NS.FM.ResSpell() or nil
    local unit = res and FN.ResTarget() or nil
    b:SetAttribute("*type1", unit and "spell" or nil)
    b:SetAttribute("*spell1", unit and res or nil)
    b:SetAttribute("unit", unit)
    b.aimed = unit
    return unit
end

function RL.MakeKey()
    if RL.key or combat() then return RL.key end
    local b = CreateFrame("Button", "BiSHealingResNext", UIParent, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyDown")              -- as BiS Tools' quest-mob key, seen working: a key binding clicks on the way down
    b:SetSize(1, 1)
    b:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
    b:SetScript("PreClick", function(self) RL.Aim(self) end)
    RL.key = b
    return b
end
RL.MakeKey()
function RL.TellKeys() if BiSTheme and BiSTheme.Keys then BiSTheme.Keys("BiSHealing", RL.KEYS) return true end end
RL.TellKeys()

-- the deck's RES button picks again at the press too (its tick re-aims every 2 s; a press cannot wait for it)
local function hookRes()
    local b = RD.res
    if not b or RL.preHooked or not b.HookScript then return end
    RL.preHooked = true
    b:HookScript("PreClick", function(self)
        if combat() or RD.inFight then return end
        local unit = RL.Aim(self)
        self.macro = unit and ("/cast [@" .. unit .. "] " .. tostring(self.spell)) or nil   -- (ArmRes's words, kept in step)
        self.unit = unit
    end)
end
local armRes = RD.ArmRes
function RD.ArmRes(...)
    hookRes()
    return armRes(...)
end

local ev = CreateFrame("Frame")
RL.events = ev
for _, e in ipairs({ "MODIFIER_STATE_CHANGED", "PLAYER_REGEN_DISABLED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, e, key, down)
    if e == "MODIFIER_STATE_CHANGED" then
        if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
        local shown = RL.frame and RL.frame:IsShown()
        if down == 1 and not shown then pcall(RL.Show)
        elseif down == 0 and shown and not RL.Over() then pcall(RL.Hide) end
    elseif RL.frame and RL.frame:IsShown() then
        RL.frame:Hide()                       -- PLAYER_REGEN_DISABLED: before the lockdown, so a secure child may still go
        RL.overUnit = nil
    end
end)
