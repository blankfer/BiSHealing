--[[ THE CONSUMES ROW (28 Dec 2026, Arn: "Don't put it above the deck ... it will go under the mini action bars that are already there";
  picked: everything in it, flask and elixirs too; the numbers show; it comes by itself next time). In a dungeon or a raid a line of
  its own under the mini action bars: what your class and spec uses there, one press each.
    WHICH      BiS>OS's raid list where it is installed (BiSToolsAPI.Consumes), else the weights pick from your bags (Weights.lua)
    BRIGHT     a press does something now: the buff is gone or nearly, the potion is there
    DARK       you have it on you, or you ran out (a red 0; it keeps its place until you leave)
    THE NUMBER how many you carry, red when it runs low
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
    if combat() then return nil end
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
    b.top = CreateFrame("Frame", nil, b)                  -- the number: over the sweep
    b.top:SetAllPoints(b)
    b.back = b.top:CreateTexture(nil, "BACKGROUND")
    b.text = b.top:CreateFontString(nil, "OVERLAY")
    b:HookScript("OnEnter", function(self) EA.Tip(self) end)
    b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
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
        b.top:SetFrameLevel(b:GetFrameLevel() + 6)
    end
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
    b.face:SetAlpha(e.lit ~= false and 1 or (RD.Faded and RD.Faded() or 0))
    local n = EA.Count(e.id)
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

--- You used one: dark at once, in a fight too.
function EA.OnCast(id)
    local hit
    for _, b in pairs(EA.btn) do
        local e = b:IsShown() and b.eat
        if e and e.spell and e.spell == id then hit = true if e.kind ~= "bag" then e.lit = false end EA.Paint(b) end
    end
    return hit or false
end

function EA.Tip(b)
    local e = b.eat
    if not (e and GameTooltip) then return end
    GameTooltip:SetOwner(b, "ANCHOR_TOP")
    GameTooltip:AddLine((e.name or ask(C_Item and C_Item.GetItemNameByID, e.id) or "?"))
    local n = EA.Count(e.id)
    if n == 0 then GameTooltip:AddLine("None left.", 1, 1, 1, true)
    elseif e.lit == false then GameTooltip:AddLine("You have it on you.", 1, 1, 1, true)
    else GameTooltip:AddLine("Press to use it.", 1, 1, 1, true) end
    GameTooltip:AddLine(e.need and ("You carry %d, a raid night takes about %d."):format(n, e.need) or ("You carry %d."):format(n), 1, 1, 1, true)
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
        pcall(EA.events.RegisterUnitEvent, EA.events, "UNIT_SPELLCAST_SUCCEEDED", "player")
    else
        pcall(EA.events.UnregisterEvent, EA.events, "UNIT_AURA")
        pcall(EA.events.UnregisterEvent, EA.events, "UNIT_SPELLCAST_SUCCEEDED")
        EA.Forget()
    end
    return on
end
EA.events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }) do pcall(EA.events.RegisterEvent, EA.events, e) end
EA.events:SetScript("OnEvent", function(_, event, _, _, id)
    if event == "PLAYER_ENTERING_WORLD" then EA.Soon(1)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then EA.OnCast(NS.Plain(id))
    elseif event == "BAG_UPDATE_COOLDOWN" then EA.PaintAll()
    elseif event == "UNIT_AURA" and combat() then return
    elseif EA.heard then EA.Soon() end
end)
