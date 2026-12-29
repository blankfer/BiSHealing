--[[ THE CONSUMES ROW (28 Dec 2026, Arn: "Don't put it above the deck ... it will go under the mini action bars that are already there";
  picked: everything in it, flask and elixirs too; the numbers show; it comes by itself next time). In a dungeon or a raid a line of
  its own under the mini action bars: what your class and spec uses there, one press each.
    WHICH      BiS>OS's raid list where it is installed (BiSToolsAPI.Consumes), else the weights pick from your bags (Weights.lua)
    BRIGHT     a press does something now: the buff is gone or nearly, the potion is there
    DARK       you have it on you, or you ran out (a red 0; it keeps its place until you leave)
    THE NUMBER how many times you can use it, red when it runs low (three oils of five charges = 15; Arn, 29 Dec: "it said I had
               three and the number was red the whole time ... but they have five charges")
    FILLING UP green from left to right = it is being put on right now: an oil takes its three seconds (29 Dec: "it doesn't show
               any indicator that I am applying it, so I kept trying to click it")
  What another button of the bars already holds (the mana potion, the drink, the food) is left out: nothing stands twice.
  In a fight your own buffs are hidden, so a button keeps the last plain answer, and your own press darkens it. ]]
local _, NS = ...
local EA, RD, RU, WT = {}, NS.RD, NS.RU, NS.WT
NS.EA = EA

EA.LOW = 300                                          -- under five minutes left counts as nearly gone
EA.FEW = 5                                            -- fewer than this many (or than a night takes): a red number
EA.MAX = 14
EA.SKIP = { ammo = true }                             -- (arrows are worn, not pressed)
EA.RED = { 1, 0.251, 0.220 }                          -- art
EA.GO = { 0.180, 0.902, 0.659 }                       -- art: being put on now
EA.SURE = 2                                           -- seconds your own finished press is believed before the game is asked again
EA.btn, EA.words, EA.list = {}, {}, {}

table.insert(RD.SW, #RD.SW + 1, { key = "eats", group = "LAYOUT", name = "Consumes row", off = true, layout = true,
    tip = "In a dungeon or a raid: your potions, runes, oil, food, elixirs and flask in a line under the mini action bars, with how many you carry. Bright = use it now. It leaves when you walk out." })
RD.SW_OFF.eats = true
local forMe = RD.SwForMe
function RD.SwForMe(s)
    if s and s.key == "eats" then return RU.On() end
    return forMe(s)
end

local function combat() return InCombatLockdown and InCombatLockdown() and true or false end
local function ask(f, ...)
    if type(f) ~= "function" then return nil end
    local function clean(ok, ...)
        if not ok then return nil end
        local t = { ... }
        for i = 1, select("#", ...) do t[i] = NS.Plain(t[i]) end
        return unpack(t, 1, select("#", ...))
    end
    return clean(pcall(f, ...))
end
local function now() return GetTime and GetTime() or 0 end

--- In a dungeon or a raid? Second answer: its name.
function EA.Inside()
    local inside, kind = ask(IsInInstance)
    if inside ~= true or (kind ~= "party" and kind ~= "raid") then return false end
    return true, (ask(GetInstanceInfo))
end
function EA.On() return RU.On() and RD.Sw("eats") and EA.Inside() and true or false end

function EA.Count(id) return ask(C_Item and C_Item.GetItemCount or GetItemCount, id) or 0 end
--- How many times you can still use it: the charges of all you carry; no charges = how many you carry.
function EA.Uses(id)
    local n = EA.Count(id)
    if n == 0 then return 0 end
    local uses = ask(C_Item and C_Item.GetItemCount or GetItemCount, id, false, true)
    return type(uses) == "number" and uses > n and uses or n
end
local function spellOf(id)
    local _, sid = ask(C_Item and C_Item.GetItemSpell or GetItemSpell, id)
    return type(sid) == "number" and sid or nil
end

--- What is in your bags, with the game's own words: { { id, class, sub, words }, ... }; the ones you are too low for left out.
function EA.Bag()
    local C, out, seen = C_Container, {}, {}
    if not C or combat() then return out end
    local lvl = ask(UnitLevel, "player") or 60
    for bag = 0, 4 do
        for slot = 1, ask(C.GetContainerNumSlots, bag) or 0 do
            local id = ask(C.GetContainerItemID, bag, slot)
            if type(id) == "number" and not seen[id] then
                seen[id] = true
                local w = EA.words[id]
                if w == nil then
                    local sid = spellOf(id)
                    local text = sid and ask(C_Spell and C_Spell.GetSpellDescription, sid)
                    local _, _, _, _, _, class, sub = ask(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant, id)
                    local _, _, _, _, need = ask(C_Item and C_Item.GetItemInfo or GetItemInfo, id)
                    if type(text) == "string" and text ~= "" and class then
                        w = { id = id, class = class, sub = sub, words = text, need = need or 0 }
                        if need then EA.words[id] = w end
                    elseif sid and C_Spell and C_Spell.RequestLoadSpellData then
                        ask(C_Spell.RequestLoadSpellData, sid)                    -- (the client loads it: the next look has it)
                    end
                end
                if w and w.need <= lvl then out[#out + 1] = w end
            end
        end
    end
    return out
end

--- What your group gives you already, where the two do not add up: a mage's intellect.
function EA.Given()
    for _, u in ipairs(NS.FU and NS.FU.People and NS.FU.People() or {}) do
        local _, class = ask(UnitClass, u)
        if class == "MAGE" then return { int = true } end
    end
    return nil
end

--- The row: { { key, kind, ids, need, name }, ... }. Second answer: who says so, "phone" or "weights".
function EA.Read()
    local api = rawget(_G, "BiSToolsAPI")
    local out = {}
    if type(api) == "table" and api.Consumes then
        local ok, rows = pcall(api.Consumes)
        if ok and type(rows) == "table" and not rows.guess and #rows > 0 then
            for _, r in ipairs(rows) do
                if not EA.SKIP[r.group] then out[#out + 1] = { key = "p" .. r.ids[1], kind = r.kind, ids = r.ids, need = r.need, name = r.name } end
            end
            return out, "phone"
        end
    end
    local class, tree = NS.MySpec()
    for _, p in ipairs(WT.Pick(EA.Bag(), WT.Likes(class, tree), EA.Given())) do
        local kind = p.kind == "food" and "fed" or p.kind == "weapon" and "weapon" or (p.kind == "elixir" or p.kind == "flask") and "buff" or "bag"
        out[#out + 1] = { key = "w" .. p.id, kind = kind, ids = { p.id }, need = p.kind == "flask" and 1 or nil, rank = p.rank }
    end
    return out, "weights"
end

--- The rows with something to press: what you carry, best first, and what you ran out of since the row came up.
function EA.Rows()
    if combat() then return EA.list, EA.from end
    local held = {}
    if RD.Sw("tools") then for _, k in ipairs({ "potion", "fuel", "rations" }) do if RD[k] and RD[k].item then held[RD[k].item] = true end end end
    local rows, from = EA.Read()
    local out, had, met = {}, {}, {}
    for _, e in ipairs(EA.list) do had[e.key] = e end
    local function add(e)
        if #out >= EA.MAX or met[e.key] then return end
        local was = had[e.key]
        local last, lit = was and was.id, was and was.lit       -- (e may be the very row it was)
        e.id = nil
        local taken
        for _, id in ipairs(e.ids) do
            if held[id] then taken = true end
            if not e.id and EA.Count(id) > 0 then e.id = id end
        end
        if taken then return end
        e.id = e.id or last
        if not e.id then return end
        if last == e.id then e.lit = lit else e.lit = nil end
        met[e.key] = true
        out[#out + 1] = e
    end
    for _, e in ipairs(rows) do add(e) end
    if from == "weights" then
        for _, e in ipairs(EA.list) do if e.rank then add(e) end end           -- (the bag no longer tells of what you used up)
        table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.key < b.key end)
    end
    EA.list, EA.from = out, from
    return out, from
end
--- You walked out: nothing is remembered.
function EA.Forget()
    EA.list = {}
    for _, b in pairs(EA.btn) do if NS.RO then NS.RO.seen[b] = nil end end
end

--- Is a press worth it now? true / false; nil = the game does not say (a fight).
function EA.Asks(e)
    if EA.Count(e.id) == 0 then return false end
    if e.kind == "bag" then return true end
    if combat() or (e.sure and now() < e.sure) then return nil end
    if e.kind == "fed" then
        local fed = RD.WellFed()
        if fed == nil then return nil end
        return not fed or (RD.BuffLeft("Well Fed") or 1) < 0.1
    elseif e.kind == "weapon" or e.kind == "offhand" then
        if not GetWeaponEnchantInfo then return nil end
        local has, ms, _, _, off, offMs = ask(GetWeaponEnchantInfo)
        if e.kind == "offhand" then has, ms = off, offMs end
        return has ~= true or (type(ms) == "number" and ms / 1000 < EA.LOW)
    end
    local get, sid = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID, e.spell or spellOf(e.id)
    if not (get and sid) then return nil end
    local ok, a = pcall(get, sid)
    if not ok then return nil end
    if a == nil then return true end
    local ends = type(a) == "table" and NS.Plain(a.expirationTime)
    if type(ends) ~= "number" then return nil end
    return ends > 0 and ends - now() < EA.LOW
end

--- One button per thing, not per place: something new in the row leaves the others as they are.
function EA.Button(key)
    local b = EA.btn[key]
    if b then return b end
    EA.made = (EA.made or 0) + 1
    b = CreateFrame("Button", "BiSHealingEat" .. EA.made, RD.conLayer, "SecureActionButtonTemplate")
    if b.RegisterForClicks then b:RegisterForClicks("AnyDown") end
    b.face = CreateFrame("Frame", nil, b)
    b.face:SetAllPoints(b)
    b.pic = b.face:CreateTexture(nil, "ARTWORK")
    if b.pic.SetTexCoord then b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    local ok, cd = pcall(CreateFrame, "Cooldown", nil, b, "CooldownFrameTemplate")
    if ok and cd then
        cd:SetAllPoints(b)
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetDrawBling then cd:SetDrawBling(false) end
        if cd.EnableMouse then cd:EnableMouse(false) end
        b.cd = cd
    end
    b.go = CreateFrame("StatusBar", nil, b)               -- being put on now: it fills up, with an edge round it
    b.go:SetAllPoints(b)
    b.go:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    b.go:SetStatusBarColor(EA.GO[1], EA.GO[2], EA.GO[3], 0.6)
    if b.go.EnableMouse then b.go:EnableMouse(false) end
    b.go.rim = {}
    for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = b.go:CreateTexture(nil, "OVERLAY")
        t:SetPoint(p[1], b.go, p[1], 0, 0)
        t:SetPoint(p[2], b.go, p[2], 0, 0)
        RU.Fill(t, EA.GO)
        b.go.rim[i] = t
    end
    b.go:Hide()
    b.top = CreateFrame("Frame", nil, b)                  -- the number: over the sweep
    b.top:SetAllPoints(b)
    b.back = b.top:CreateTexture(nil, "BACKGROUND")
    b.text = b.top:CreateFontString(nil, "OVERLAY")
    b:HookScript("OnEnter", function(self) EA.Tip(self) end)
    b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:HookScript("PostClick", function(self) EA.pressed, EA.pressedAt = self, now() end)
    b:Hide()
    EA.btn[key] = b
    return b
end

--- The buttons of the row now, each with what it uses (b.eat). {} = no row here.
function EA.Buttons()
    if not EA.On() then return {} end
    local out = {}
    for i, e in ipairs(EA.Rows()) do
        local b = EA.Button(e.key)
        b.eat = e
        out[i] = b
    end
    return out
end
function EA.Macro(e)
    return "/use item:" .. e.id .. (e.kind == "weapon" and "\n/use 16" or e.kind == "offhand" and "\n/use 17" or "")
end

--- One button's press, picture, number (out of a fight; Bars.lua places it).
function EA.Dress(b, M)
    local e = b.eat
    e.spell = spellOf(e.id)
    local m = EA.Macro(e)
    if m ~= b.m1 then
        b:SetAttribute("*type1", "macro")
        b:SetAttribute("*macrotext1", m)
        b.m1 = m
    end
    b.picTex = ask(C_Item and C_Item.GetItemIconByID or GetItemIcon, e.id)
    b.pic:SetTexture(b.picTex)
    if b.cd then RU.Seconds(b.cd, M, true) end
    if b.GetFrameLevel then
        if b.cd then b.cd:SetFrameLevel(b:GetFrameLevel() + 4) end
        b.go:SetFrameLevel(b:GetFrameLevel() + 5)
        b.top:SetFrameLevel(b:GetFrameLevel() + 6)
    end
    for i, t in ipairs(b.go.rim) do if i < 3 then t:SetHeight(2 * M.u) else t:SetWidth(2 * M.u) end end
    RU.Letters(b.text, M, RU.LEAST)
    RU.Fill(b.back, RU.GROUND)
    b.text:ClearAllPoints()
    b.text:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -M.u, 0)
    b.back:ClearAllPoints()
    b.back:SetPoint("TOPLEFT", b.text, "TOPLEFT", -M.u, 0)
    b.back:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    EA.Paint(b)
end

--- Its light, its number, its wait. In a fight too: pictures only.
function EA.Paint(b)
    local e = b.eat
    local asks = EA.Asks(e)
    if asks ~= nil then e.lit = asks end
    b.face:SetAlpha((e.lit ~= false or EA.going == b) and 1 or (RD.Faded and RD.Faded() or 0))
    local n = EA.Uses(e.id)
    if n ~= b.n then b.n = n b.text:SetText(n) end
    local c = n < math.min(EA.FEW, e.need or EA.FEW) and EA.RED or RU.INK
    b.text:SetTextColor(c[1], c[2], c[3], 1)
    local get = C_Container and C_Container.GetItemCooldown
    if b.cd and get then
        local ok, s, d = pcall(get, e.id)
        if ok and s ~= nil and d ~= nil then pcall(b.cd.SetCooldown, b.cd, s, d) end      -- (handed on, never read)
    end
end
function EA.PaintAll()
    local any
    for _, b in pairs(EA.btn) do if b:IsShown() and b.eat then any = true EA.Paint(b) end end
    EA.live = any or false
    return EA.live
end

--- YOUR PRESS TAKES TIME (an oil, a stone, a poison: up to three seconds): the button fills up until it is on. The game's own clock
--- where it hands one over (a fight too), else the plain start and end.
function EA.Going(b, start, stop)
    if EA.going and EA.going ~= b then EA.Gone() end
    EA.going = b
    local g, timed = b.go, false
    local ok, obj = false, nil
    if UnitCastingDuration then ok, obj = pcall(UnitCastingDuration, "player") end
    g:SetScript("OnUpdate", nil)
    if ok and obj ~= nil and g.SetTimerDuration and Enum and Enum.StatusBarTimerDirection then
        local I = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
        timed = pcall(g.SetTimerDuration, g, obj, I, Enum.StatusBarTimerDirection.ElapsedTime)
    end
    if not timed then
        g:SetMinMaxValues(0, 1)
        if type(start) == "number" and type(stop) == "number" and stop > start then
            g:SetValue(math.max(0, math.min(1, (now() - start) / (stop - start))))
            g:SetScript("OnUpdate", function(self) self:SetValue(math.max(0, math.min(1, (now() - start) / (stop - start)))) end)  -- cost: only the seconds an oil goes on
        else g:SetValue(1) end                             -- (nothing to count: lit whole until it is done)
    end
    g:Show()
    b.face:SetAlpha(1)
end
function EA.Gone()
    local b = EA.going
    if not b then return false end
    EA.going, EA.went, EA.wentAt = nil, b, now()
    b.go:SetScript("OnUpdate", nil)
    b.go:Hide()
    EA.Paint(b)
    return true
end
function EA.Slow(e) return e ~= nil and (e.kind == "weapon" or e.kind == "offhand") end      -- (what goes on a weapon takes its time)
--- A cast of yours began: is it one of the row's? By its spell; where the game hides that, by the press just made.
function EA.OnStart(id)
    local b
    if id ~= nil then
        for _, x in pairs(EA.btn) do if x:IsShown() and x.eat and x.eat.spell == id then b = x break end end
    elseif EA.pressed and EA.pressed:IsShown() and EA.Slow(EA.pressed.eat) and now() - (EA.pressedAt or 0) < 1 then b = EA.pressed end
    if not b then return false end
    local _, _, _, s, e = ask(UnitCastingInfo, "player")
    s, e = tonumber(s), tonumber(e)
    if s and e then EA.Going(b, s / 1000, e / 1000) else EA.Going(b) end
    return true
end

--- You used one: dark at once, in a fight too.
function EA.OnCast(id)
    local hit
    id = NS.Plain(id)
    if id == nil then                                       -- (hidden: what was filling up, now or a moment ago, is what is on)
        local b = EA.going or (now() - (EA.wentAt or -9) < 0.2 and EA.went)
        id = b and b.eat and b.eat.spell or nil
    end
    if id == nil then return false end
    for _, b in pairs(EA.btn) do
        local e = b:IsShown() and b.eat
        if e and e.spell and e.spell == id then hit = true if e.kind ~= "bag" then e.lit, e.sure = false, now() + EA.SURE end EA.Paint(b) end
    end
    return hit or false
end

function EA.Tip(b)
    local e = b.eat
    if not (e and GameTooltip) then return end
    GameTooltip:SetOwner(b, "ANCHOR_TOP")
    GameTooltip:AddLine((e.name or ask(C_Item and C_Item.GetItemNameByID, e.id) or "?"))
    local n = EA.Count(e.id)
    local uses = EA.Uses(e.id)
    if n == 0 then GameTooltip:AddLine("None left.", 1, 1, 1, true)
    elseif EA.going == b then GameTooltip:AddLine("It is going on now: stand still.", 1, 1, 1, true)
    elseif e.lit == false then GameTooltip:AddLine("You have it on you.", 1, 1, 1, true)
    else GameTooltip:AddLine("Press to use it.", 1, 1, 1, true) end
    GameTooltip:AddLine(e.need and ("You carry %d, a raid night takes about %d."):format(n, e.need) or ("You carry %d."):format(n), 1, 1, 1, true)
    if uses > n then GameTooltip:AddLine(("Good for %d uses."):format(uses), 1, 1, 1, true) end
    GameTooltip:Show()
end

--- Something changed: one look, half a second later, however many events came.
function EA.Soon(wait)
    if EA.armed or not (C_Timer and C_Timer.After) then return false end
    EA.armed = true
    C_Timer.After(wait or 0.5, function()
        EA.armed = nil
        if not combat() and (EA.live or EA.On()) and RU.BarsCheck then RU.BarsCheck() end
        EA.Listen()
        EA.PaintAll()
    end)
    return true
end
EA.CASTS = { "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP" }     -- (a second press while one runs = FAILED: not heard, it still goes on)
--- The events that only matter while the row stands.
function EA.Listen()
    local on = EA.On()
    if on == EA.heard then return on end
    EA.heard = on
    local f = on and "RegisterEvent" or "UnregisterEvent"
    pcall(EA.events[f], EA.events, "BAG_UPDATE_COOLDOWN")
    pcall(EA.events[f], EA.events, "BAG_UPDATE_DELAYED")
    if on then
        pcall(EA.events.RegisterUnitEvent, EA.events, "UNIT_AURA", "player")
        for _, e in ipairs(EA.CASTS) do pcall(EA.events.RegisterUnitEvent, EA.events, e, "player") end
    else
        pcall(EA.events.UnregisterEvent, EA.events, "UNIT_AURA")
        for _, e in ipairs(EA.CASTS) do pcall(EA.events.UnregisterEvent, EA.events, e) end
        EA.Gone()
        EA.Forget()
    end
    return on
end
EA.events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }) do pcall(EA.events.RegisterEvent, EA.events, e) end
EA.events:SetScript("OnEvent", function(_, event, _, _, id)
    if event == "PLAYER_ENTERING_WORLD" then EA.Soon(1)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then EA.OnCast(NS.Plain(id))
    elseif event == "UNIT_SPELLCAST_START" then EA.OnStart(NS.Plain(id))
    elseif event == "UNIT_SPELLCAST_STOP" then EA.Gone()
    elseif event == "BAG_UPDATE_COOLDOWN" then EA.PaintAll()
    elseif event == "UNIT_AURA" and combat() then return
    elseif EA.heard then EA.Soon() end
end)
