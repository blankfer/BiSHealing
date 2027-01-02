--[[ THE BARS ASK YOU (28 Dec 2026, Arn: "We already know your class ... do you want mini action bars ... yes or no? ... It won't have
  to do it every single time"; picked: one question at a time). A line that rolls in above the deck, where the boss lines stand:
  the words, the pictures of what would come, NO and YES. YES switches it on and the buttons roll in right away.
  Out of a fight only; a pull or a ready check takes it away, and it comes back later. An answer is kept per spec and never asked
  again (`/bish ask` asks anew); what you switched yourself is never asked about.
  AS.LIST is the family of questions: { key, sw, open(), words(), icons() }. The first set-up of the deck asks through it too. ]]
local _, NS = ...
local AS, RD, RU, CR, EA = {}, NS.RD, NS.RU, NS.CR, NS.EA
NS.AS = AS

AS.WAIT = 3                                           -- seconds after a fight or a loading screen
AS.ICONS = 10
AS.YES = { 0.180, 0.902, 0.659 }                      -- art

local function combat() return InCombatLockdown and InCombatLockdown() and true or false end
local function spellTex(name)
    local ok, t = pcall(C_Spell and C_Spell.GetSpellTexture or function() end, name)
    return ok and NS.Plain(t) or nil
end
local function radar()
    local d = NS.DB and NS.DB()
    if type(d) ~= "table" then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    return d.radar
end
--- The answers of the spec you are in now.
function AS.Kept()
    local r = radar()
    r.asks = type(r.asks) == "table" and r.asks or {}
    local class, tree = NS.MySpec()
    local k = tostring(class or "?") .. (tree or "")
    r.asks[k] = type(r.asks[k]) == "table" and r.asks[k] or {}
    return r.asks[k]
end
local function untouched(key)                         -- nobody ever switched it, by hand or by an answer
    local sw = radar().sw
    return not RD.Sw(key) and (type(sw) ~= "table" or sw[key] == nil)
end

local function timers()
    local out, L, R = {}, CR.Timers()
    for _, side in ipairs({ L, R }) do for _, t in ipairs(side) do out[#out + 1] = spellTex(t.name) end end
    return out
end
local function buffs()
    local out = {}
    for _, d in ipairs(CR.Buttons()) do out[#out + 1] = d.icon or spellTex(d.fam and d.fam.name or CR.Pick(d.key)) end
    return out
end
local function eats()
    local out = {}
    if not EA.On() then EA.Forget() end
    for _, e in ipairs(EA.Rows()) do
        local ok, t = pcall(C_Item and C_Item.GetItemIconByID or GetItemIcon or function() end, e.id)
        out[#out + 1] = ok and NS.Plain(t) or nil
    end
    return out
end

AS.LIST = {
    { key = "ctimers", words = function() return "Your cooldowns on the mini action bars?" end, icons = timers },
    { key = "cbtns", words = function()
          for _, d in ipairs(CR.Buttons()) do if d.kind ~= "self" then return "Your buffs? One press finds who needs it." end end
          return "Your own buffs on the mini action bars? Red edge when one is gone."
      end, icons = buffs },
    { key = "eats", icons = eats, open = function() return (EA.Inside()) end,
      words = function()
          local _, place = EA.Inside()
          return (place and place .. ". " or "") .. (EA.from == "phone" and "Raid consumes from BiS>OS?" or "Your consumes under the bars?")
      end },
}

--- The next question for you, or nil. Second answer: its pictures.
function AS.Next()
    if combat() or not (RU.On() and RD.Active()) then return nil end
    local FI = NS.FI                                          -- (the set-up goes first: First.lua)
    if FI and FI.Wants() then
        if FI.on or FI.Begin() then return FI.Question(), {} end
        return nil
    end
    local kept = AS.Kept()
    for _, q in ipairs(AS.LIST) do
        if q.free then
            if q.free() then return q, q.icons() end
        elseif kept[q.key] == nil and untouched(q.key) and (not q.open or q.open()) then
            local icons = q.icons()
            if #icons > 0 then return q, icons end
        end
    end
    return nil
end

local function button(f)
    local b = CreateFrame("Button", nil, f)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b:SetScript("OnEnter", function() b:SetAlpha(0.8) end)
    b:SetScript("OnLeave", function() b:SetAlpha(1) end)
    b:SetScript("OnClick", function() if b.fn and not combat() then b.fn() end end)
    return b
end
--- A button's word and look: `def` = { word, what it does, the one to press (green), on = picked now }.
local function dress(b, def)
    local yes, on = def[3], def.on
    local c = yes and AS.YES or RU.SOFT
    b.fn, b.word = def[2], def[1]
    b.bg:SetColorTexture(c[1], c[2], c[3], yes and 1 or on and 0.5 or 0.22)
    local dark = yes and RU.GROUND or RU.INK
    b.text:SetTextColor(dark[1], dark[2], dark[3], 1)
    b.text:SetText(b.word)
end
AS.YESNO = { { "Yes", function() AS.Answer(true) end, true }, { "No", function() AS.Answer(false) end } }
function AS.Build()
    if AS.win then return AS.win end
    local w = CreateFrame("Frame", nil, UIParent)
    w:SetFrameStrata("MEDIUM")
    w:SetClipsChildren(true)
    w:Hide()
    local f = CreateFrame("Frame", nil, w)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints(f)
    RU.Fill(f.bg, RU.GROUND)
    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
    f.pics = {}
    f.tip = f:CreateFontString(nil, "OVERLAY")
    f.tip:SetTextColor(RU.SOFT[1], RU.SOFT[2], RU.SOFT[3], 1)
    f.btn = {}
    w.f = f
    w:SetScript("OnUpdate", function(_, dt) AS.Tick(dt) end)
    AS.win = w
    return w
end

--- Puts the question up: over the deck (under it with no room), on the deck's own pixels.
function AS.Show(q, icons)
    local M = RU.sizes
    if not (M and NS.BT and NS.BT.Place) then return false end
    local w = AS.Build()
    local f, u, line, pad = w.f, M.u, math.max(RU.LEAST, M.name) + 6, 5
    local s = math.max(18, math.floor(RU.BTN * M.k + 0.5))
    NS.BT.Place()                                         -- (the boss lines know where there is room: the same corner)
    local at = NS.BT.win
    w:SetScale(at:GetScale())
    RU.Letters(f.text, M, M.name)
    f.text:SetText(q.text or q.words())
    local function width(fs)
        local ok, long = pcall(fs.GetStringWidth, fs)
        return ok and type(long) == "number" and math.ceil(long / u) or 200
    end
    local long = width(f.text)
    RU.Letters(f.tip, M, M.name)
    f.tip:SetText(#icons == 0 and q.tip or "")
    local btns, bw, all = q.buttons or AS.YESNO, {}, 0
    for i, def in ipairs(btns) do                            -- from the right end leftwards, the green one first
        local b = f.btn[i] or button(f)
        f.btn[i] = b
        RU.Letters(b.text, M, M.name)
        dress(b, def)
        bw[i] = math.max(34, math.floor(36 * M.k + 0.5), width(b.text) + 14)
        all = all + bw[i] + 4
    end
    for i, b in ipairs(f.btn) do b:SetShown(btns[i] ~= nil) end
    f.yes, f.no = f.btn[1], f.btn[2]
    local n = math.min(#icons, AS.ICONS)
    local wide = math.ceil(math.max(long + 2 * pad, math.max(n * (s + 2), #icons == 0 and q.tip and width(f.tip) + 4 or 0) + all + 3 * pad))
    local tall = line + s + 2 * pad
    w:SetSize(wide * u, tall * u)
    f:SetSize(wide * u, tall * u)
    f.text:ClearAllPoints()
    f.text:SetPoint("TOPLEFT", f, "TOPLEFT", pad * u, -pad * u)
    for i = 1, math.max(n, #f.pics) do
        local t = f.pics[i]
        if not t then
            t = f:CreateTexture(nil, "ARTWORK")
            if t.SetTexCoord then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
            f.pics[i] = t
        end
        t:SetShown(i <= n)
        if i <= n then
            t:SetTexture(icons[i])
            t:SetSize(s * u, s * u)
            t:ClearAllPoints()
            t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", (pad + (i - 1) * (s + 2)) * u, pad * u)
        end
    end
    f.tip:ClearAllPoints()
    f.tip:SetPoint("LEFT", f, "BOTTOMLEFT", pad * u, (pad + s / 2) * u)
    local x = pad
    for i = 1, #btns do
        local b = f.btn[i]
        b:SetSize(bw[i] * u, s * u)
        b:SetAlpha(1)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -x * u, pad * u)
        x = x + bw[i] + 4
    end
    w:ClearAllPoints()
    if NS.BT.under then w:SetPoint("TOPLEFT", at, "TOPLEFT", 0, 0) else w:SetPoint("BOTTOMLEFT", at, "BOTTOMLEFT", 0, 0) end
    AS.q, AS.tall, AS.u, AS.t = q, tall, u, 0
    AS.Draw(NS.RO and NS.RO.On() and 0 or 1)
    w:Show()
    return true
end
function AS.Draw(p)
    local f = AS.win.f
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", AS.win, "TOPLEFT", 0, math.floor(AS.tall * (1 - p) + 0.5) * AS.u)
    if p >= 1 then AS.t = nil end
end
function AS.Tick(dt)
    if not AS.t then return end
    AS.t = AS.t + dt
    local p = 1 - math.min(1, AS.t / ((NS.RO and NS.RO.SMALL or 0.13) * 1.5))
    AS.Draw(1 - p * p * p)
end
function AS.Hide()
    if AS.win then AS.win:Hide() end
    AS.q = nil
end

--- Look: is there something to ask? A question that is up stays while it still holds.
function AS.Look()
    local q, icons = AS.Next()
    if not q then AS.Hide() return false end
    if AS.q == q and AS.win:IsShown() then return true end
    return AS.Show(q, icons)
end
function AS.Answer(yes)
    local q = AS.q
    if not q or combat() then return false end
    AS.Hide()
    if q.done then
        if NS.RO then NS.RO.fresh = yes or nil end
        q.done(yes)
        if NS.RO then NS.RO.fresh = nil end
        AS.Look()
        return true
    end
    AS.Kept()[q.key] = yes and "yes" or "no"
    if yes then
        if NS.RO then NS.RO.fresh = true end              -- (what comes now is new: it rolls in)
        RD.SetSw(q.key, true)
        if q.key == "eats" then EA.Listen() EA.PaintAll() end
        if NS.RO then NS.RO.fresh = nil end
    end
    AS.Look()
    return true
end
--- /bish ask: all the questions once more. What is on stays on.
function AS.Again()
    local r = radar()
    r.asks = nil
    for _, q in ipairs(AS.LIST) do
        if type(r.sw) == "table" and r.sw[q.key] == false then r.sw[q.key] = nil end
    end
    return AS.Look()
end

function AS.Soon()
    if AS.armed or not (C_Timer and C_Timer.After) then return false end
    AS.armed = true
    C_Timer.After(AS.WAIT, function() AS.armed = nil AS.Look() end)
    return true
end
AS.events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "READY_CHECK" }) do pcall(AS.events.RegisterEvent, AS.events, e) end
AS.events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" or event == "READY_CHECK" then AS.Hide() else AS.Soon() end
end)
