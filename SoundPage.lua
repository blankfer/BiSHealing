--[[
  BiSHealing / Forever :: SoundPage.lua - THE PAGE "SOUND" OF THE ONE WINDOW (2 Jan 2027), over Heard.lua.

  Arn: "drag and drop what we want to shop and then we can drag and drop the sounds on top of them"; "make it look like the trinket menu";
  "search bar so we can look for all buffs and debuffs"; "sound clips have little play button, we put some popular ones and then we can
  open an explorer for all the rest"; "clicking on a buff or debuff is like selecting a new thing". The look: https://claude.ai/artifact/JDSFhRPCKbAgKGdjyPicJP

  Top: a box with what is picked on it, under it all you made | three squares, what is heard first stands first | when, and on whom.
  Under it the drawer: buffs and debuffs, moments, what can be said and played, your bags. Pulled onto the box or a square, or only pressed.
]]
local _, NS = ...
local TB, HR = NS.TB, NS.HR
local K = TB.Kit
local G
local SP = { tab = "buffs", shelf = "Popular", q = "", at = 0 }
NS.SP = SP
TB.BUILD.sound, TB.PAINT.sound = nil, nil
TB.HINT.sound = "Pull a buff onto the box, then a sound onto it. Right-click takes one out."

SP.ACROSS, SP.DOWN, SP.HIGH, SP.TOP = 4, 6, 34, 178
SP.WIDE = { moments = 3, bags = 3 }                             -- (long names: three beside each other)
SP.PICS = { name = "Interface\\Icons\\INV_Misc_GroupLooking", spell = "Interface\\Icons\\INV_Misc_Book_09", clip = "Interface\\Icons\\INV_Misc_Bell_01" }
SP.TABS = { { "buffs", "Buffs and debuffs" }, { "moments", "Moments" }, { "sounds", "Say and play" }, { "bags", "Your bags" } }
--- Shown before anything is typed: known to most, by number (the names are the game's).
SP.FIRST = { 1949, 1022, 10060, 29166, 2825, 974, 16177, 139, 774, 8936, 17, 1044, 12294, 118, 5782, 853, 15487, 1714, 348, 589, 2094, 7386, 17626, 17628 }

local function page() return TB.f and TB.f:IsShown() and TB.page == "sound" and TB.f.pages.sound or nil end
local function iconOf(name)
    local m = HR.MomentOf(name)
    local pic = m and HR.ICONS[m.key]
    if m and type(pic) == "string" then pic = NS.SpellPic and NS.SpellPic(pic) end
    if not m then local e = HR.Get(name) or HR.by and HR.by[name] pic = e and e.id and HR.Icon(e.id) end
    return pic or 134400
end
--- The one on the box.
function SP.Now()
    if SP.sel and HR.Get(SP.sel) then return SP.sel end
    SP.sel = HR.All()[1]
    return SP.sel
end
local function clipWord(file) local c = HR.Clip(file) return c and c[2] or "Sound " .. tostring(file) end

-- ------------------------------------------------------------------ what the drawer holds
--- { { t = "aura" | "moment" | "item" | "name" | "spell" | "clip", v, word, pic, small } }, and the line over it.
function SP.Drawer()
    local out, q = {}, SP.q
    if SP.tab == "buffs" then
        local list, had = {}, {}
        if q ~= "" then list = HR.Find(q, 200)
        else
            for _, e in ipairs(SP.OnNow()) do if not had[e.name] then had[e.name] = true list[#list + 1] = e end end
            for _, id in ipairs(SP.FIRST) do local e = HR.Short(id) if e and not had[e.name] then had[e.name] = true list[#list + 1] = e end end
        end
        for _, e in ipairs(list) do out[#out + 1] = { t = "aura", v = e, word = e.name, pic = HR.Icon(e.id) or 134400, bad = e.kind == "debuff", has = HR.Get(e.name) ~= nil } end
        if q ~= "" then
            return out, #out == 0 and (HR.full and "Nothing by that name. Cast it on yourself and look again." or "Looking...") or #out >= 200 and "The first 200. Type more of it." or #out .. " found."
        end
        return out, "On you and your target now, then some that many want. Type to look through all of them."
    elseif SP.tab == "moments" then
        for _, m in ipairs(HR.Moments()) do
            if q == "" or m.name:lower():find(q:lower(), 1, true) then out[#out + 1] = { t = "moment", v = m, word = m.name, pic = iconOf("#" .. m.key), has = HR.Get("#" .. m.key) ~= nil, tip = m.tip } end
        end
        return out, "Things that are no buff. They go on the box the same way."
    elseif SP.tab == "sounds" then
        if q == "" and SP.shelf == "Popular" then
            out[1] = { t = "name", word = "Name", pic = SP.PICS.name, tip = "Your computer says who has it." }
            out[2] = { t = "spell", word = "Spell", pic = SP.PICS.spell, tip = "Your computer says what it is." }
        end
        for _, c in ipairs(HR.Clips(SP.shelf, q)) do out[#out + 1] = { t = "clip", v = c[3], word = c[2], pic = SP.PICS.clip } end
        return out, q ~= "" and #out .. " found." or nil
    end
    for _, it in ipairs(SP.Bags()) do
        if q == "" or it.word:lower():find(q:lower(), 1, true) then out[#out + 1] = it end
    end
    return out, #out == 0 and "Nothing in your bags gives a buff. You can also pull an item from anywhere onto the box." or "What these give goes on the box."
end
--- What stands on you and your target, when the game says it.
function SP.OnNow()
    local out = {}
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return out end
    for _, z in ipairs({ { "player", "HELPFUL" }, { "player", "HARMFUL" }, { "target", "HELPFUL" }, { "target", "HARMFUL" } }) do
        for i = 1, 20 do
            local ok, a = pcall(get, z[1], i, z[2])
            if not ok or type(a) ~= "table" then break end
            local id = a.spellId
            local e = not (NS.Secret and NS.Secret(id)) and id and HR.Short(id)
            if e then out[#out + 1] = e end
        end
    end
    return out
end
function SP.Bags()
    local out, had = {}, {}
    local function look(id)
        if not id or had[id] then return end
        had[id] = true
        local buff = HR.BuffOfItem(id)
        if not buff then return end
        local ok, n = pcall(C_Item and C_Item.GetItemNameByID or GetItemInfo, id)
        local okP, pic = pcall(C_Item and C_Item.GetItemIconByID or GetItemIcon, id)
        local e = HR.Short(buff)
        out[#out + 1] = { t = "item", v = id, word = ok and type(n) == "string" and n or "...", pic = okP and pic or 134400, tip = e and "Gives " .. e.name .. "." or nil }
    end
    for _, slot in ipairs({ 13, 14 }) do look(GetInventoryItemID and GetInventoryItemID("player", slot)) end
    local C = C_Container
    for bag = 0, 5 do
        for i = 1, C and C.GetContainerNumSlots and C.GetContainerNumSlots(bag) or 0 do look(C.GetContainerItemID(bag, i)) end
    end
    return out
end

-- ------------------------------------------------------------------ putting and taking
local WHEREON = { aura = true, moment = true, item = true }
--- Something let go on the box (`to` nil) or on square `to`, or only pressed.
function SP.Take(t, v, to)
    if t == "item" then
        local e, why = HR.OfItem(v)
        if not e then TB.Say(why) return false end
        t, v = "aura", e
    end
    if WHEREON[t] then
        local e, why = HR.Add(v)
        if not e then TB.Say(why) return false end
        SP.sel = t == "moment" and "#" .. v.key or v.name
        if #HR.Pieces(SP.sel) == 0 then SP.tab, SP.q = "sounds", "" end      -- (nothing to hear yet: that is the next step)
        SP.at = 0
        TB.Paint()
        TB.Say(#HR.Pieces(SP.sel) == 0 and HR.Word(SP.sel) .. " is on the box. Now give it a sound." or SP.Fights())
        return true
    end
    local n = SP.Now()
    if not n then TB.Say("First a buff or debuff, then what it says.") return false end
    local ok, why = HR.Put(n, t, t == "clip" and v or to)
    TB.Paint()
    TB.Say(ok and SP.Fights() or why)
    if ok and t == "clip" then HR.Play(v) end
    return ok and true or false
end
--- What a fight leaves of the one on the box, in words.
SP.FIGHT = { all = "", mine = "In a fight: the sound, and the words when you cast it yourself.", clip = "In a fight: the sound, no words. The game does not tell us who it was.",
             none = "In a fight the game hides this one from us. Give it a sound: the game plays that itself." }
function SP.Fights()
    local n = SP.Now()
    local how = n and HR.Fight(n) or "all"
    if how == "mine" and not HR.Get(n).clip then return "In a fight: the words only when you cast it. Add a sound to hear it every time." end
    return SP.FIGHT[how]
end
--- What the mouse holds on the game's own cursor: an item, a spell out of your book.
function SP.FromCursor()
    if not GetCursorInfo or not GetCursorInfo() then return false end
    local e, why = HR.OfCursor()
    if not e then if why then TB.Say(why) end return why ~= nil end
    if ClearCursor then ClearCursor() end
    SP.Take("aura", e)
    return true
end
--- Where the mouse is: "box", a square's number, "drawer", nil. Second answer: what lights up.
function SP.Aim()
    local p = page()
    if not p then return nil end
    for i, q in ipairs(p.sq) do if q:IsMouseOver() then return i, q end end
    if p.box:IsMouseOver() or p.mid:IsMouseOver() then return "box", p.box end
    if p.drawer:IsMouseOver() then return "drawer" end
end
function SP.Lift(b)
    if not b.it then return false end
    TB.lifted = { it = b.it, b = b }
    return K.raise(b, b.it.pic, nil, function() local _, q = SP.Aim() return q end)
end
function SP.Land()
    local at = SP.Aim()
    local l = TB.PutDown()
    if not (l and l.it) or not at then return false end
    local it, n = l.it, SP.Now()
    if it.placed then
        if at == "drawer" then HR.Out(n, it.t) TB.Paint() return true end
        if it.t == "clip" or type(at) ~= "number" then return false end      -- (a clip is always first: it is the one the game plays)
        return SP.Take(it.t, nil, at)
    end
    if at == "drawer" then return false end
    return SP.Take(it.t, it.v, type(at) == "number" and at or nil)
end
local HAND = { lift = function(b) return SP.Lift(b) end, land = function() SP.Land() end, take = function() return SP.FromCursor() end,
    click = function(b, button)
        local it = b.it
        if not it then return end
        if it.placed then
            if button == "RightButton" then HR.Out(SP.Now(), it.t) TB.Paint()
            elseif it.t == "clip" then HR.Play(it.v)
            else TB.Say("Pull it to another square, or right-click to take it out.") end
        elseif button ~= "RightButton" then SP.Take(it.t, it.v) end
    end,
    tip = function(b) return b.it and (b.it.tip or b.it.word) or "" end }

-- ------------------------------------------------------------------ the page
local function dress(b, it)
    b.it = it
    b.pic:SetTexture(it.pic)
    b:Say(it.word)
    b:Kind("card", it.has)
    b.pic:SetAlpha(it.has and 0.4 or 1)
    if b.play then b.play:SetShown(it.t == "clip") end
end
--- The little key that plays a clip, on its tile: nothing is picked by it.
local function playKey(b)
    local k = TB.Key(b, { w = 24, h = b:GetHeight() - 8, fn = function() if b.it and b.it.t == "clip" then HR.Play(b.it.v) end end })
    k:SetPoint("RIGHT", b, "RIGHT", -5, 0)
    if k.SetFrameLevel and b.GetFrameLevel then k:SetFrameLevel((b:GetFrameLevel() or 1) + 4) end
    k.lines = {}
    for i, t in ipairs({ { -3, 5, 5, 0 }, { 5, 0, -3, -5 }, { -3, -5, -3, 5 } }) do
        local l = k.face:CreateLine(nil, "OVERLAY")
        l:SetTexture(G.WHITE) l:SetThickness(1.5) l:SetStartPoint("CENTER", k.face, t[1], t[2]) l:SetEndPoint("CENTER", k.face, t[3], t[4])
        G.Wear(l, "tint", "ink")
        k.lines[i] = l
    end
    K.tells(k, "Play it once.")
    b.play = k
end
function TB.BUILD.sound(p, w)
    G = TB.Glass()
    local text, well, tile = K.text, K.well, K.tile
    w = w + TB.SIDE - 10
    local a, m = 196, 196
    local r = w - a - m - 28
    -- the box
    local box = well(CreateFrame("Frame", nil, p), 9)
    p.box = box
    box:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0) box:SetSize(a, 66)
    box.b = CreateFrame("Frame", nil, box) box.b:SetAllPoints(box)
    box.hp = box.b:CreateTexture(nil, "BORDER") box.hp:SetPoint("TOPLEFT", box.b, "TOPLEFT", 4, -4) box.hp:SetSize((a - 8) * 0.62, 58)
    box.hp:SetColorTexture(0.53, 0.53, 0.93, 1)                                                                                      -- art (a warlock's colour)
    box.ground = box.b:CreateTexture(nil, "ARTWORK") box.ground:SetColorTexture(0.07, 0.094, 0.106, 1)                              -- art (RU.GROUND)
    box.pic = box.b:CreateTexture(nil, "OVERLAY") box.pic:SetSize(26, 26) box.pic:SetPoint("BOTTOMLEFT", box.b, "BOTTOMLEFT", 9, 9) box.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    box.name = text(box.b, 13, "ink", 10, -8, a - 20, { how = "LEFT", night = true })
    box.what = G.Text(box.b, 13, "ink", { how = "LEFT", night = true }) box.what:SetPoint("LEFT", box.pic, "RIGHT", 6, 0) box.what:SetWidth(a - 52)
    box:EnableMouse(true)
    box:SetScript("OnReceiveDrag", function() SP.FromCursor() end) box:SetScript("OnMouseUp", function() SP.FromCursor() end)
    K.tells(box, function() local n = SP.Now() return n and HR.Word(n) .. " is on the box." or "Pull a buff or debuff here." end)
    -- all you made
    p.mineword = text(p, 13, "dim", 0, -72, a, { how = "LEFT" })
    p.mine = {}
    for i = 1, HR.MOST do
        local b = TB.Key(p, { w = 23, h = 23, fn = function(self) SP.sel = self.n or SP.sel TB.Paint() TB.Say(SP.Fights()) end })
        b.pic = b.face:CreateTexture(nil, "ARTWORK") b.pic:SetPoint("TOPLEFT", b.face, "TOPLEFT", 3, -3) b.pic:SetPoint("BOTTOMRIGHT", b.face, "BOTTOMRIGHT", -3, 3) b.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b:SetPoint("TOPLEFT", p, "TOPLEFT", ((i - 1) % 8) * 25, -91 - math.floor((i - 1) / 8) * 26)
        K.tells(b, function(self) return self.n and HR.Word(self.n) or "" end)
        p.mine[i] = b
    end
    -- the three squares
    local mid = CreateFrame("Frame", nil, p)
    p.mid, p.sq = mid, {}
    mid:SetPoint("TOPLEFT", p, "TOPLEFT", a + 14, 0) mid:SetSize(m, 24 + 3 * 38)
    p.hears = text(mid, 15, "ink", 24, 0, m - 24, { how = "LEFT", text = "You hear" })
    for i = 1, 3 do
        local q = well(CreateFrame("Frame", nil, mid), 7)
        q:SetPoint("TOPLEFT", mid, "TOPLEFT", 24, -24 - (i - 1) * 38) q:SetSize(m - 24, 33)
        q.num = text(mid, 14, "dim", 0, -24 - (i - 1) * 38 - 9, 18, { how = "CENTER", text = tostring(i) })
        q.empty = text(q, 13, "dim", 12, -9, m - 50)
        q:EnableMouse(true)
        local b = tile(q, m - 24, 33, HAND)
        b:SetPoint("TOPLEFT", q, "TOPLEFT", 0, 0) b.word:SetWidth(m - 24 - 33 - 34)
        playKey(b)
        q.b, q.place = b, i
        p.sq[i] = q
    end
    p.hear = TB.Key(mid, { word = "Hear it", w = m - 24, h = 30, kind = "fill", fn = function() local n = SP.Now() if n then HR.Hear(n) end end })
    p.hear:SetPoint("TOPLEFT", mid, "TOPLEFT", 24, -24 - 3 * 38)
    K.tells(p.hear, "All of it, as if it came on somebody called Halvard.")
    -- when, on whom
    local x = a + m + 28
    p.title = text(p, 15, "ink", x, 0, r, { how = "LEFT" })
    local function row(list, y, get, set)
        local keys, n = {}, #list
        for i, o in ipairs(list) do
            local b = TB.Key(p, { word = o[2], w = (r - (n - 1) * 5) / n, h = 28, fn = function() local now = SP.Now() if now then set(now, o[1]) TB.Paint() end end })
            b:SetPoint("TOPLEFT", p, "TOPLEFT", x + (i - 1) * ((r - (n - 1) * 5) / n + 5), y)
            b.v = o[1]
            keys[i] = b
        end
        keys.get = get
        return keys
    end
    p.when = row({ { "on", "It comes" }, { "off", "It is gone" } }, -24, function(e) return e.when end, HR.SetWhen)
    p.who = row({ { "all", "Everybody" }, { "me", "Only me" }, { "tank", "Tanks" } }, -58, function(e) return e.who end, HR.SetWho)
    p.fight = text(p, 13, "dim", x, -94, r, { how = "LEFT", wrap = true })
    p.off = TB.Key(p, { word = "Take it off", w = 100, h = 30, fn = function() local n = SP.Now() if n then HR.Drop(n) SP.sel = nil TB.Paint() end end })
    p.off:SetPoint("TOPLEFT", p, "TOPLEFT", x + r - 100, -24 - 3 * 38)
    -- the drawer
    local d = well(CreateFrame("Frame", nil, p), 10)
    p.drawer = d
    d:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -SP.TOP) d:SetSize(w, 64 + SP.DOWN * SP.HIGH)
    d.tabs = {}
    local at = 8
    for i, t in ipairs(SP.TABS) do
        local b = TB.Key(d, { word = t[2], w = ({ 126, 80, 98, 84 })[i], h = 27, fn = function() SP.tab, SP.at = t[1], 0 if SP.q ~= "" then d.find:SetText("") end TB.Paint() end })
        b:SetPoint("TOPLEFT", d, "TOPLEFT", at, -7)
        at = at + ({ 126, 80, 98, 84 })[i] + 5
        d.tabs[i] = b
    end
    local hole = CreateFrame("Frame", nil, d)
    hole:SetPoint("TOPLEFT", d, "TOPLEFT", at + 3, -7) hole:SetSize(w - at - 11, 27)
    hole.ground = K.wear(G.Rounded(hole, "BACKGROUND", 7), "cap") hole.ground:SetAllPoints(hole)
    local e = CreateFrame("EditBox", nil, hole)
    d.find = e
    e:SetAllPoints(hole) e:SetAutoFocus(false) e:SetMaxLetters(40) e:SetTextInsets(10, 10, 0, 0)
    G.Size(e, 14) G.Wear(e, "ink", "ink")
    e.hint = G.Text(e, 14, "dim", { how = "LEFT" }) e.hint:SetPoint("LEFT", e, "LEFT", 10, 0)
    e:SetScript("OnTextChanged", function(self) SP.Type(self:GetText()) end)
    e:SetScript("OnEscapePressed", function(self) if SP.q ~= "" then self:SetText("") else self:ClearFocus() end end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    d.says = text(d, 13, "dim", 10, -41, w - 20)
    d.shelves = {}
    local names = HR.Shelves()
    local sw = (w - 16 - (#names - 1) * 4) / #names
    for i, s in ipairs(names) do
        local b = TB.Key(d, { word = s, w = sw, h = 22, size = 12, fn = function() SP.shelf, SP.at = s, 0 TB.Paint() end })
        b:SetPoint("TOPLEFT", d, "TOPLEFT", 8 + (i - 1) * (sw + 4), -37)
        b.v = s
        d.shelves[i] = b
    end
    d.b = {}
    d.w = w
    for i = 1, SP.ACROSS * SP.DOWN do
        local b = tile(d, 100, SP.HIGH - 5, HAND)
        playKey(b)
        d.b[i] = b
    end
    d:EnableMouse(true) d:EnableMouseWheel(true)
    d:SetScript("OnMouseWheel", function(_, by) SP.at = math.max(0, SP.at - by) TB.PAINT.sound(p) end)
    p:SetScript("OnUpdate", function()                               -- cost: a slice of the names a frame, until they are all there, only while the page is open
        if HR.full then return end
        HR.Fill()
        if SP.q ~= "" and SP.tab == "buffs" and (HR.full or #(HR.list or {}) % 1200 < HR.SLICE) then TB.PAINT.sound(p) end
    end)
    p:SetScript("OnHide", function() TB.PutDown() d.find:ClearFocus() end)
end
function SP.Type(s)
    s = (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local p = page()
    if p then p.drawer.find.hint:SetShown(s == "") end
    if s == SP.q then return end
    SP.q, SP.at = s, 0
    if p then TB.PAINT.sound(p) end
end
function TB.PAINT.sound(p)
    local n = SP.Now()
    local m = HR.MomentOf(n)
    local e = n and HR.Get(n) or nil
    local all = HR.All()
    -- the box
    local b = p.box
    b.name:SetText(m and m.you and (UnitName and NS.Plain(UnitName("player")) or "You") or "Halvard")
    b.pic:SetShown(n ~= nil) b.ground:SetShown(n ~= nil)
    if n then b.pic:SetTexture(iconOf(n)) b.ground:ClearAllPoints() b.ground:SetPoint("TOPLEFT", b.pic, "TOPLEFT", -2, 2) b.ground:SetPoint("BOTTOMRIGHT", b.pic, "BOTTOMRIGHT", 2, -2) end
    b.what:SetText(n and not m and (e.kind == "debuff" and "Debuff" or e.kind == "buff" and "Buff") or "")
    p.mineword:SetText(#all == 0 and "Pull a buff or debuff onto the box." or "Yours. Press one to change it.")
    for i, k in ipairs(p.mine) do
        k.n = all[i]
        k:SetShown(all[i] ~= nil)
        if all[i] then k.pic:SetTexture(iconOf(all[i])) k:Kind(all[i] == n and "fill" or "card") k:Stay(all[i] == n) end
    end
    -- the squares
    local got = n and HR.Pieces(n) or {}
    for i, q in ipairs(p.sq) do
        local d = got[i]
        q.b:SetShown(d ~= nil)
        q.empty:SetText(not d and n and i == #got + 1 and (i == 1 and "Pull a sound here" or "Empty") or "")
        if d then dress(q.b, { t = d[1], v = d[2], placed = true, pic = SP.PICS[d[1]], word = d[1] == "clip" and clipWord(d[2]) or d[1] == "name" and "Name" or "Spell",
            tip = d[1] == "clip" and "Press to hear it. Always first: in a fight the game plays it." or d[1] == "name" and "Says who has it." or "Says what it is." }) end
    end
    p.hear:SetShown(#got > 0) p.off:SetShown(n ~= nil)
    p.title:SetText(n and HR.Word(n) or "")
    for _, row in ipairs({ p.when, p.who }) do
        for _, k in ipairs(row) do
            k:SetShown(e ~= nil and not (m and (m.you or row == p.when)))
            if e then local on = row.get(e) == k.v k:Kind(on and "fill" or "card") k:Stay(on) end
        end
    end
    p.fight:SetText(n and (m and (m.you or m.mute) and m.tip or SP.Fights()) or "")
    -- the drawer
    local d = p.drawer
    local list, says = SP.Drawer()
    local across = SP.WIDE[SP.tab] or SP.ACROSS
    local room = across * SP.DOWN
    if d.across ~= across then
        d.across = across
        local tw = (d.w - 16 - (across - 1) * 6) / across
        for i, k in ipairs(d.b) do
            k:ClearAllPoints() k:SetPoint("TOPLEFT", d, "TOPLEFT", 8 + ((i - 1) % across) * (tw + 6), -63 - math.floor((i - 1) / across) * SP.HIGH)
            k:SetWidth(tw) k.wide = tw - SP.HIGH - 8
        end
    end
    SP.at = math.max(0, math.min(SP.at, math.ceil((#list - room) / across)))
    for i, k in ipairs(d.tabs) do local on = SP.TABS[i][1] == SP.tab k:Kind(on and "fill" or "card") k:Stay(on) end
    d.find.hint:SetText(SP.tab == "sounds" and "Find a sound" or SP.tab == "buffs" and "Find any buff" or "Find")
    d.find.hint:SetShown(SP.q == "")
    local shelves = SP.tab == "sounds" and SP.q == ""
    for _, k in ipairs(d.shelves) do k:SetShown(shelves) local on = k.v == SP.shelf k:Kind(on and "fill" or "card") k:Stay(on) end
    d.says:SetText(shelves and "" or says or "")
    for i, k in ipairs(d.b) do
        local it = i <= room and list[SP.at * across + i] or nil
        k:SetShown(it ~= nil)
        if it then k.word:SetWidth(k.wide - (it.t == "clip" and 26 or 0)) dress(k, it) end
    end
    SP.more = #list > SP.at * across + room
end
