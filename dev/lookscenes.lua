-- the scenes dev/look.lua draws, and the pen (read inside the suite's own world)
local OUT = ...
local RD, EN, d
-- ------------------------------------------------------------------ the pen
local rects = {}
local function parentOf(o) return o.__parent end
local rect
local function edgesOf(o, k)
    local pts = o.points or {}
    local all = o.__allpoints
    if all then return rect(all == true and parentOf(o) or all) end
    if #pts == 0 then return nil end
    local L, T, R, B, X, Y
    for _, p in ipairs(pts) do
        local me, a, b, c, dd = p[1], p[2], p[3], p[4], p[5]
        local rel, rp, x, y = parentOf(o), me, 0, 0
        if type(a) == "number" then x, y = a, b or 0
        elseif type(a) == "table" then rel, rp, x, y = a, type(b) == "string" and b or me, c or 0, dd or 0
            if type(b) == "number" then rp, x, y = me, b, c or 0 end
        elseif type(a) == "string" and _G[a] then rel, rp, x, y = _G[a], b or me, c or 0, dd or 0 end
        local l, t, r, bb = rect(rel)
        if l then
            local px = rp:find("LEFT") and l or rp:find("RIGHT") and r or (l + r) / 2
            local py = rp:find("TOP") and t or rp:find("BOTTOM") and bb or (t + bb) / 2
            px, py = px + x * k, py - y * k
            if me:find("LEFT") then L = px elseif me:find("RIGHT") then R = px else X = px end
            if me:find("TOP") then T = py elseif me:find("BOTTOM") then B = py else Y = py end
        end
    end
    return L, T, R, B, X, Y
end
local function wide(o) local n = 0 for ch in tostring(o.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gmatch(".") do
    n = n + (ch:find("[il.,:'| ]") and 0.27 or ch:find("[mwMW]") and 0.86 or ch:find("[%u%d%%]") and 0.62 or 0.51) end return n * (o.__size or 12) * 0.86 end
_G.__RULER = wide
function rect(o)
    if not o then return nil end
    if o == RD.frame then return 0, 0, (o.__w or 0) * (o.__scale or 1), (o.__h or 0) * (o.__scale or 1) end
    if o == UIParent then local w = (RD.frame.__w or 0) * (RD.frame.__scale or 1) / 2 return w - 900, -560, w + 900, 440 end      -- (the screen: the deck a bit under its middle)
    if rects[o] then return unpack(rects[o]) end
    rects[o] = {}
    local own = o.__kind and o or parentOf(o)
    local k = own and own.GetEffectiveScale and own:GetEffectiveScale() / (UIParent:GetEffectiveScale()) or 1
    local L, T, R, B, X, Y = edgesOf(o, k)
    if not (L or R or X) then return nil end
    local w = ((type(o.__w) == 'number' and o.__w) or (o.__size and wide(o)) or 0) * k
    local h = ((type(o.__h) == 'number' and o.__h) or (o.__size and o.__size * 1.15) or 0) * k
    if not (L and R) then if L then R = L + w elseif R then L = R - w else X = X or 0 L, R = X - w / 2, X + w / 2 end end
    if not (T and B) then if T then B = T + h elseif B then T = B - h else Y = Y or 0 T, B = Y - h / 2, Y + h / 2 end end
    rects[o] = { L, T, R, B }
    return L, T, R, B
end
local function num(v, or_) return type(v) == "number" and getmetatable(v) ~= SECRET and v or or_ end
local STR = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local LAY = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 9 }
local function css(c, a) c = c or { 1, 1, 1, 1 } return ("rgba(%d,%d,%d,%.3f)"):format((num(c[1], 1)) * 255, (num(c[2], 1)) * 255, (num(c[3], 1)) * 255, num(c[4], 1) * a) end
local function seen(o) local p = o while p do if p.__shown == false then return false end p = p.__parent end return true end
local ONLY                                   -- (one window drawn alone)
local function under(o) local p = o while p do if ONLY then if p == ONLY then return true end elseif p == RD.frame or (NSX.TR and p == NSX.TR.col) or (NSX.AS and p == NSX.AS.win) or (NSX.RI and p == NSX.RI.host) or (p.__pic) then return true end p = p.__parent end return false end
local function alphaOf(o) local a, p = 1, o while p do a = a * num(p.__alpha, 1) if p.__ignoreParentAlpha then break end p = p.__parent end return a end
local function strata(o) local p = o while p do if p.__strata then return STR[p.__strata] or 3 end p = p.__parent end return 3 end
local function clipOf(o) local p, c = o, nil while p do if p.__clips then local l, t, r, b = rect(p) if l then c = c and { math.max(c[1], l), math.max(c[2], t), math.min(c[3], r), math.min(c[4], b) } or { l, t, r, b } end end p = p.__parent end return c end
local ICON = setmetatable({}, { __index = function(_, tex)
    if not tex:find("^pic:") then return nil end
    local h = 0
    for i = 1, #tex do h = (h * 31 + tex:byte(i)) % 360 end
    return ("linear-gradient(135deg,hsl(%d 70%% 62%%),hsl(%d 55%% 34%%) 60%%,hsl(%d 80%% 55%%))"):format(h, (h + 40) % 360, (h + 90) % 360)
end })
local COOL = {}                                    -- a cooldown frame -> the seconds the game would write on it
function SHOOT(name, zoom, note)
    rects = {}
    local out, x0, y0, x1, y1 = {}, 0, 0, 0, 0
    local function put(o, fr, layer, sub, html, L, T, R, B)
        local c = clipOf(fr)
        if c then if R <= c[1] or L >= c[3] or B <= c[2] or T >= c[4] then return end end
        x0, y0, x1, y1 = math.min(x0, L), math.min(y0, T), math.max(x1, R), math.max(y1, B)
        out[#out + 1] = { strata(fr), fr:GetFrameLevel(), LAY[layer or "ARTWORK"] or 3, sub or 0, #out, L, T, R, B, html, c }
    end
    for _, fr in ipairs(FRAMES) do
        if under(fr) and seen(fr) then
            local a = alphaOf(fr)
            if a > 0.01 then
                if fr.__kind == "StatusBar" and fr.__value ~= nil then
                    local L, T, R, B = rect(fr)
                    if L then
                        local v, lo, hi = num(fr.__value, nil), num(fr.__min, 0), num(fr.__max, nil)
                        local share = v and hi and hi > lo and math.max(0, math.min(1, (v - lo) / (hi - lo))) or (v and v <= 1 and v) or 0.7
                        local r2 = fr.__orient == "VERTICAL" and R or L + (R - L) * share
                        local l2 = L
                        if fr.__reverse then l2, r2 = R - (R - L) * share, R end
                        if share > 0 then put(fr, fr, "BORDER", 0, "<i style='background:" .. css(fr.__color, a) .. "'></i>", l2, T, r2, B) end
                    end
                end
                if COOL[fr] then
                    local L, T, R, B = rect(fr)
                    if L then
                        put(fr, fr, "ARTWORK", 0, "<i style='background:rgba(18,24,27,.6)'></i>", L, T, R, B)
                        put(fr, fr, "OVERLAY", 0, ("<b style='font:%.1fpx/%.1fpx Arial Narrow,Arial;color:#ffd27a;text-align:center'>%s</b>"):format(
                            NSX.RU.sizes.name, B - T, COOL[fr]), L, T, R, B)
                    end
                end
                for _, g in ipairs(fr.__regions or {}) do
                    if g ~= fr.__fill and g.__shown ~= false and g.__layer ~= "HIGHLIGHT" and not g.__isMask and (g.__color or type(g.__texture) == "string" or type(g.__texture) == "number" or g.__atlas) then
                        local L, T, R, B = rect(g)
                        local ga = a * num(g.__alpha, 1)
                        if L and ga > 0.01 and R > L and B > T then
                            local tex, h = tostring(g.__texture or ""), nil
                            if g.__color then h = "<i style='background:" .. css(g.__color, ga) .. "'></i>"
                            elseif tex:find("TempPortraitAlphaMask") then                       -- (a quarter of a disc: the round corner it is)
                                local c = g.points and g.points[1] and g.points[1][1]
                                local at = ({ TOPLEFT = "top-left", TOPRIGHT = "top-right", BOTTOMLEFT = "bottom-left", BOTTOMRIGHT = "bottom-right" })[c]
                                h = "<i style='background:" .. css(g.__vertex, ga) .. (at and ";border-" .. at .. "-radius:100%" or "") .. "'></i>"
                            elseif tex:lower():find("white") then h = "<i style='background:" .. css(g.__vertex, ga) .. "'></i>"
                            else h = ("<i title='%s' style='opacity:%.2f;background:%s;filter:%s;box-shadow:inset 0 0 0 1px #0008'></i>"):format(tex:gsub("'", ""), ga, ICON[tex] or "linear-gradient(135deg,#7b93c8,#5b4a86 55%,#c08a4a)", (g.__desat and "grayscale(1) " or "") .. ("brightness(%.2f)"):format(g.__vertex and num(g.__vertex[1], 1) or 1)) end
                            put(g, fr, g.__layer, num(g.__sublevel, 0), h, L, T, R, B)
                        end
                    end
                end
                for _, l in ipairs(fr.__lines or {}) do
                    if l.__shown ~= false and l.from and l.fromAt and type(l.fromAt[2]) == "table" then
                        local L, T, R, B = rect(l.fromAt[2])
                        if L then
                            local k, p = fr:GetEffectiveScale() / UIParent:GetEffectiveScale(), l.fromAt[1]
                            local x = p:find("LEFT") and L or p:find("RIGHT") and R or (L + R) / 2
                            local y = p:find("TOP") and T or p:find("BOTTOM") and B or (T + B) / 2
                            local c = css(l.color, a * num(l.__alpha, 1))
                            put(l, fr, "OVERLAY", 6, ("<svg width=40 height=40 style='position:absolute;left:0;top:0'><line x1=%.2f y1=%.2f x2=%.2f y2=%.2f stroke='%s' stroke-width=%.2f stroke-linecap=round /></svg>"):format(
                                20 + l.from[1] * k, 20 - l.from[2] * k, 20 + l.to[1] * k, 20 - l.to[2] * k, c, (l.thick or 1) * k), x - 20, y - 20, x + 20, y + 20)
                        end
                    end
                end
                for _, s in ipairs(fr.__fontstrings or {}) do
                    if type(s.__text) == "number" then s.__text = tostring(s.__text) end
                    if s.__shown ~= false and type(s.__text) == "string" and s.__text ~= "" then
                        local L, T, R, B = rect(s)
                        local sa = a * num(s.__alpha, 1)
                        if L and sa > 0.01 then
                            local k = fr:GetEffectiveScale() / UIParent:GetEffectiveScale()
                            local t = s.__text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub("|c%x%x(%x%x%x%x%x%x)", "<span style='color:#%1'>"):gsub("|r", "</span>")
                            local ol = (s.__flags or ""):find("OUTLINE") and "text-shadow:1px 0 #000,-1px 0 #000,0 1px #000,0 -1px #000,1px 1px #000,-1px -1px #000;" or ""
                            local j = s.__justify or ((#(s.points or {}) > 0 and tostring(s.points[1][1]):find("LEFT")) and "LEFT" or tostring(s.points and s.points[1] and s.points[1][1]):find("RIGHT") and "RIGHT" or "CENTER")
                            put(s, fr, "OVERLAY", 5, ("<b style='font:%.2fpx/%.2fpx Arial Narrow,Arial;color:%s;text-align:%s;%s%s'>%s</b>"):format(s.__size * k, B - T, css(s.__color, sa), j:lower(), ol, s.__w and "overflow:hidden;" or "", t), L, T, R, B)
                        end
                    end
                end
            end
        end
    end
    table.sort(out, function(x, y) for i = 1, 5 do if x[i] ~= y[i] then return x[i] < y[i] end end return false end)
    zoom = zoom or 2
    local pad = 14
    local W, H = math.ceil((x1 - x0 + 2 * pad) * zoom), math.ceil((y1 - y0 + 2 * pad) * zoom)
    local fh = assert(io.open(OUT .. "/" .. name .. ".html", "w"))
    fh:write("<meta charset=utf-8><style>body{margin:0;background:linear-gradient(160deg,#7d8f6a,#8a7a5a 45%,#5c6f7e);overflow:hidden}#z{position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(", zoom, ")}.c{position:absolute;overflow:visible}i{position:absolute;inset:0}b{position:absolute;inset:0;font-weight:400;white-space:nowrap}</style><div id=z>")
    for _, o in ipairs(out) do
        local L, T, R, B, c = o[6] - x0 + pad, o[7] - y0 + pad, o[8] - x0 + pad, o[9] - y0 + pad, o[11]
        local clip = c and (";clip-path:inset(%.2fpx %.2fpx %.2fpx %.2fpx)"):format(math.max(0, c[2] - o[7]), math.max(0, o[8] - c[3]), math.max(0, o[9] - c[4]), math.max(0, c[1] - o[6])) or ""
        fh:write(("<div class=c style='left:%.2fpx;top:%.2fpx;width:%.2fpx;height:%.2fpx%s'>%s</div>\n"):format(L, T, R - L, B - T, clip, o[10]))
    end
    fh:close()
    print("SHOT", name, W, H, note or "")
end
-- ------------------------------------------------------------------ the scenes
RD, EN = NSX.RD, NSX.EN
d = NSX.DB()
d.look, d.alpha, d.radar = "radar", true, d.radar or {}
RD.shownFor = true
NSX.DetectHealer = NSX.DetectHealer
local NAMES = { "Quillan", "Maribeth Stonefield", "Orlo", "Tessaly", "Brannoc", "Wrenna Duskwater", "Halvard", "Ysolde", "Pim", "Corvane", "Drusilla", "Fenwick", "Garrow", "Isaura",
                "Jorund", "Kestrel", "Lunet", "Marrok", "Nessa", "Odran" }
local CLS = { "SHAMAN", "WARRIOR", "PRIEST", "MAGE", "ROGUE", "HUNTER", "DRUID", "WARLOCK", "PALADIN" }
local nameOf = {}
GetUnitName = function(u) return nameOf[u] or u end
UnitName = GetUnitName
local function party()
    IsInRaid = function() return false end
    GetNumGroupMembers = function() return 5 end
    STATE.units = { player = true, party1 = true, party2 = true, party3 = true, party4 = true, target = true, targettarget = true }
    STATE.classes = { player = "SHAMAN", party1 = "WARRIOR", party2 = "PRIEST", party3 = "MAGE", party4 = "ROGUE" }
    STATE.roles = { party1 = "TANK" }
    for i, u in ipairs({ "player", "party1", "party2", "party3", "party4" }) do nameOf[u] = NAMES[i] end
    nameOf.target, nameOf.targettarget = "Darkmaster", "Maribeth"
    HP.player, HP.party1, HP.party2, HP.party3, HP.party4, HP.target = 88, 46, 72, 100, 23, 64
    MP.party1, MP.party2, MP.party3, MP.party4 = 40, 71, 55, 90
end
local function raid(n)
    IsInRaid = function() return true end
    GetNumGroupMembers = function() return n end
    GetRaidRosterInfo = function(i) if i <= n then return NAMES[(i - 1) % 20 + 1], 0, math.ceil(i / 5) end end
    UnitIsUnit = function(a, b) return a == b or (a == "raid1" and b == "player") or (b == "raid1" and a == "player") end
    STATE.units, STATE.classes = { player = true, target = true, targettarget = true }, { player = "SHAMAN" }
    for i = 1, n do local u = "raid" .. i STATE.units[u] = true STATE.classes[u] = CLS[(i * 4) % 9 + 1] nameOf[u] = NAMES[(i - 1) % 20 + 1] HP[u] = 100 - (i * 37) % 83 MP[u] = 100 - (i * 23) % 90 end
    STATE.roles = { raid2 = "TANK", raid9 = "TANK" }
end
LOOKWORLD = { party = party, raid = raid, names = nameOf }
STATE.classes = STATE.classes or {}
local SC = {}
SC[#SC + 1] = { "party", function() party() RD.Arm() end, 3 }
SC[#SC + 1] = { "raid20", function() raid(20) RD.Arm() end, 2 }
local function reorder(t)
    raid(20)
    local swap = {}
    UnitGUID = function(u) return "Player-1-" .. tostring(swap[u] or u) end
    RD.Arm()
    RD.frame:Show()
    NSX.RO.Stop()
    local was = NSX.RO.Before()
    for i = 3, 8 do swap["raid" .. i] = "raid" .. (i == 3 and 8 or i - 1) end
    for k, l in pairs(was) do if type(l) == "table" and l.key then l.name = "Before" end end
    NSX.RO.Roll(was)
    NSX.RO.Tick(t)
end
SC[#SC + 1] = { "roll", function() reorder(0.05) end, 3 }
SC[#SC + 1] = { "rollsaid", function() reorder(0.4) end, 3 }
SC[#SC + 1] = { "raid40", function() raid(40) RD.Arm() end, 2 }
-- the mini action bars: a shaman who knows everything
local function shaman()
    party()
    _G.C_Spell.GetSpellTexture = function(s) return "pic:" .. tostring(s) end
    C_Item.GetItemIconByID = function(id) return "pic:item" .. id end
    GetInventoryItemTexture = function(_, s) return "pic:trinket" .. s end
    local ITEM = { [6149] = { "Restore Mana", 2023, 31 }, [1205] = { "Drink", 1135, 15 }, [9] = { "Food", 9, 1 } }
    C_Container = { GetContainerNumSlots = function(b) return b == 0 and 3 or 0 end, GetContainerItemID = function(b, s) return b == 0 and ({ 6149, 1205, 9 })[s] or nil end,
                    GetItemCooldown = function() return 0, 0, 1 end }
    C_Item.GetItemSpell = function(id) local i = ITEM[id] if i then return i[1], i[2] end return "Use", 1 end
    C_Item.GetItemInfo = function(id) local i = ITEM[id] if i then return "item" .. id, "link", 1, 1, i[3] end end
    C_Spell.GetSpellDescription = function(s) return ({ [2023] = "Restores 700 to 900 mana.", [1135] = "Restores 835 mana over 24 sec.", [9] = "you will become well fed",
        ["Mana Tide Totem"] = "restores 170 mana every 3 seconds for 12 sec" })[s] end
    STATE.learnTotems(true)
    for i, n in ipairs({ "Mana Tide Totem", "Grounding Totem", "Call of the Elements", "Totemic Call", "Totemic Recall", "Water Shield", "Ancestral Spirit" }) do BOOK[60 + i] = { name = n, rank = "" } end
    NSX.FM.BookChanged()
    STATE.powerMax = 5000
    NSX.DB().radar.totemSlots = { "Searing Totem", "Strength of Earth Totem", "Mana Spring Totem", "Windfury Totem" }
    for _, k in ipairs({ "tools", "totems", "timers", "trinkfill" }) do RD.SetSw(k, true) end
    RD.SetSw("bb", false)
end
SC[#SC + 1] = { "bars", function() shaman() RD.Arm() end, 3 }
-- the trinkets with their first word, one cooling (28 Dec)
-- the hint's picture on two people, one key pressed, one under the mouse, the interrupt's line and blind
SC[#SC + 1] = { "keys", function()
    shaman()
    NSX.CU.SetOn("rip", true)
    RD.Arm()
    local K = function(u) return RD.RipKey(u) end
    RD.rips = { [K("party1")] = GetTime() + 12, [K("party3")] = GetTime() + 7 }
    RD.RipMarks()
    local set, n = NSX.RU.Buttons(), 0
    for _, g in ipairs(set) do for _, it in ipairs(g.items) do
        n = n + 1
        if n == 2 then NSX.RU.KeyPress(it.b, true) elseif n == 4 then it.b.__scripts.OnEnter(it.b) end
    end end
end, 4 }
SC[#SC + 1] = { "barstrink", function()
    shaman()
    STATE.worn = { [13] = 501, [14] = 503 }
    C_Item.GetItemNameByID = function(id) return ({ [501] = "Talisman of Ephemeral Power", [503] = "Zandalarian Hero Charm" })[id] end
    local use = C_Item.GetItemSpell
    C_Item.GetItemSpell = function(id) if id == 501 or id == 503 then return "Use it", 24658 end return use(id) end
    RD.Arm()
end, 3 }
-- the same under a raid of forty (29 Dec)
SC[#SC + 1] = { "barsraid", function()
    for _, z in ipairs(SC) do if z[1] == "barstrink" then z[2]() end end
    raid(40)
    for _, k in ipairs({ "tools", "totems", "timers" }) do RD.SetSw(k, true) end
    RD.Arm()
end, 3 }
-- as long as their name, each in a thin box (29 Dec: the other choice)
SC[#SC + 1] = { "barsbox", function()
    for _, z in ipairs(SC) do if z[1] == "barstrink" then z[2]() end end
    RD.SetSw("trinkfill", false)
    RD.Arm()
end, 3 }
-- one of the two has no Use: as wide, quieter (28 Dec)
SC[#SC + 1] = { "barspassive", function()
    shaman()
    STATE.worn = { [13] = 501, [14] = 503 }
    C_Item.GetItemNameByID = function(id) return ({ [501] = "Serenity Stone", [503] = "Dormant Heart of the Mountain" })[id] end
    C_Item.GetItemSpell = function(id) if id == 501 then return "Use it", 24658 end return nil end
    RD.Arm()
end, 3 }
-- the totems with their names, two of them standing: their time runs out in the name's place (28 Dec)
SC[#SC + 1] = { "totems", function()
    shaman()
    _G.GetTotemInfo = function(slot) return slot >= 3, "", 0, 0, nil end
    _G.GetTotemDuration = function(slot) return { slot } end
    _G.Enum = _G.Enum or {}
    _G.Enum.StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 }
    RD.Arm()
    for i, t in ipairs(RD.timers) do t.line.SetTimerDuration = function(self) self:SetMinMaxValues(0, 1) self:SetValue(i == 1 and 0.7 or 0.25) end if i < 3 then COOL[t.cd] = i == 1 and "3:31" or "1:14" end end
    local RU = NSX.RU
    RU.PaintTotems()
end, 3 }
-- what is new rolls in: half way, and a moment later with its number; an interrupt half way in its row
SC[#SC + 1] = { "rollbars", function()
    shaman()
    RD.Arm()
    RD.frame:Show()
    local RO = NSX.RO
    RO.Pic(RD.potion, "pic:lesser", "pic:item6149", 1, false)
    RO.PicDraw(RD.potion.roll, 0.5)
    RO.Pic(RD.fuel, "pic:item1205", "pic:item1205", 40, false)
    RO.PicDraw(RD.fuel.roll, 1)
    RO.Pic(RD.trink1, "pic:old", "pic:trinket13", nil, false)
    RO.PicDraw(RD.trink1.roll, 0.5)
end, 6 }
-- the consumes row under the bars, and the question above the deck (28 Dec)
local function eats(ask)
    shaman()
    local EA, AS = NSX.EA, NSX.AS
    local HAVE = { [20520] = 6, [20747] = 3, [249870] = 20, [250341] = 7, [250333] = 0, [250338] = 4, [13511] = 1 }
    local keepN, keepI = C_Item.GetItemCount, C_Item.GetItemIconByID
    C_Item.GetItemCount = function(id, _, uses) return (HAVE[id] or keepN and keepN(id) or 0) * (uses and id == 20747 and 5 or 1) end
    C_Item.GetItemIconByID = function(id) return "pic:item" .. id end
    STATE.instance = "raid"
    GetInstanceInfo = function() return "Molten Core" end
    EA.list = {}
    BiSToolsAPI = { Consumes = function()
        local o = { spec = "Resto" }
        for i, id in ipairs({ 20520, 20747, 249870, 250341, 250333, 250338, 13511 }) do o[i] = { group = "x", kind = "bag", ids = { id }, need = id == 13511 and 1 or 10 } end
        return o
    end }
    EA.list = { { key = "p250333", id = 250333 } }
    RD.SetSw("eats", not ask)
    RD.Arm()
    for _ = 1, 4 do NSX.RO.SmallTick(1) end
    for _, b in pairs(EA.btn) do if b.eat and b.eat.id == 250341 then b.face:SetAlpha(RD.Faded()) end end
    for _, b in pairs(EA.btn) do if b.eat and b.eat.id == 20747 then EA.Going(b, (GetTime() or 0) - 1.8, (GetTime() or 0) + 1.2) end end
    if ask then
        local r = NSX.DB().radar
        r.asks, r.sw.eats, r.sw.cbtns, r.sw.ctimers = nil, nil, false, false
        RD.Active = function() return true end
        AS.Look()
        if AS.win then AS.Draw(1) end
    end
end
-- the first-time set-up (First.lua): `yes` = how many steps were answered yes
local function setup(at, yes)
    shaman()
    IsInGroup = function() return false end
    local r = NSX.DB().radar
    r.sw, r.setup, r.yours, r.asks = { bb = false }, "open", nil, nil
    RD.Active = function() return true end
    local FI, AS = NSX.FI, NSX.AS
    if FI.on then FI.Pause() end
    FI.trial, FI.step, FI.asked, FI.waits = nil, nil, {}, nil
    NSX.FG.KickSpell = function() return "Earth Shock" end
    NSX.FG.KickCast = NSX.FG.KickSpell
    FI.Timed = function() return "Riptide" end
    RD.Arm()
    AS.Look()
    local function press(word) for _, b in ipairs(AS.win.f.btn) do if b:IsShown() and b.word == word then b.fn() return true end end print("NO BUTTON", word) end
    if at then
        press("Show me more")
        for _ = 1, 9 do
            local s = FI.STEPS[FI.step]
            if not s or s.key == at then break end
            press(s.key == "arr" and "Keep" or yes and "Yes" or "No")
        end
        if yes == "try" then press("Try it") end
    end
    for _ = 1, 4 do NSX.RO.SmallTick(1) end
    AS.Draw(1)
end
--- What lights fills its piece of the row: `cures` = the names, `kick` false = a class without an interrupt.
local function lit(cures, kick, n)
    shaman()
    if n then raid(n) end
    local types = { ["Cure Poison"] = "Poison", ["Cure Disease"] = "Disease", Cleanse = "Magic" }
    NSX.FA.Cures = function()
        local out = {}
        for _, name in ipairs(cures) do out[#out + 1] = { name = name, types = { [types[name]] = true } } end
        return out
    end
    NSX.FG.KickSpell = function() return kick ~= false and "Earth Shock" or nil end
    NSX.FG.KickCast = NSX.FG.KickSpell
    RD.Arm()
    RD.Look = function() end
    for i, sp in ipairs(RD.spokes) do
        if sp.ru and sp.heal:IsShown() then
            if kick ~= false and sp.kickPx and sp.bogey:IsShown() and i % 3 ~= 2 then
                RD.BogeyAlpha(sp.bogey, 1, RD.COL.bogey)
                sp.castStrip:SetMinMaxValues(0, 1) sp.castStrip:SetValue(0.6)
                sp.castStrip:SetStatusBarColor(RD.CAST_COL[1], RD.CAST_COL[2], RD.CAST_COL[3]) sp.castStrip:SetAlpha(1)
                sp.castStrip:Show() sp.bogey.face:SetAlpha(1) sp.bogey:SetAlpha(1) sp.bogey.beat:Show()
            end
            for m, q in ipairs(sp.cures) do
                if q.placed and q.want and (i + m) % 3 ~= 0 then
                    local fr = CreateFrame("Frame", nil, sp.heal)
                    fr:SetFrameLevel(sp.heal:GetFrameLevel() + RD.ROW_UP + 3)
                    NSX.RU.CureLike(fr, q)
                end
            end
        end
    end
end
-- a warlock whose armor is gone, and the same with it on (ClassRow.lua, your own buffs)
local function own(left)
    shaman()
    local FU, e = NSX.FU, { key = "armor", word = "Armor", any = NSX.RI.FAM.WARLOCK[1].any }
    NSX.CR.Self = function() return { { kind = "self", key = "self_armor", entry = e, list = { "Demon Armor", "Demon Skin" }, fam = { key = "self_armor", word = "Armor", who = "self", ids = {}, learn = {}, name = "Demon Armor" } } } end
    FU.Left = function() return left, 1800 end
    RD.SetSw("cbtns", true)
    RD.Arm()
    NSX.CR.Aim()
end
SC[#SC + 1] = { "ownbuff-gone", function() own(0) end, 3 }
SC[#SC + 1] = { "ownbuff-on", function() own(1500) end, 3 }
-- the probe deck's scenes (Studio.lua ST.PROBES), as the game is asked for them
for _, z in ipairs(NSX.Studio.PROBES) do
    SC[#SC + 1] = { "p-" .. z.id, function() shaman() NSX.FG.anchor = NSX.FG.anchor or CreateFrame("Frame") print(z.Stage()) NSX.RO.Tick(z.id:find("^roll") and 0 or 1) if z.id:find("^roll") then NSX.RO.Tick(z.id == "roll-half" and 1.5 or 0.4) end end, 2 }
end
SC[#SC + 1] = { "lithalf", function() lit({ "Cleanse" }) end, 3 }
SC[#SC + 1] = { "littwo", function() lit({ "Cure Poison", "Cure Disease" }) end, 3 }
SC[#SC + 1] = { "litkick", function() lit({}) end, 3 }
SC[#SC + 1] = { "litraid", function() lit({ "Cure Poison", "Cure Disease" }, true, 20) end, 3 }
SC[#SC + 1] = { "first", function() setup() end, 4 }
SC[#SC + 1] = { "firstkick", function() setup("kick", "try") end, 4 }
SC[#SC + 1] = { "firsttime", function() setup("time", "try") end, 4 }
SC[#SC + 1] = { "firstarr", function() setup("arr", true) NSX.AS.win.f.btn[2].fn() NSX.AS.Draw(1) end, 3 }
SC[#SC + 1] = { "firstend", function() setup("end", true) end, 4 }
local function yours(set, n)
    if n then raid(n) else party() end
    RD.SetSw("bb", false)
    local d = NSX.DB()
    d.radar.yours = set
    NSX.FG.PaintPercent = function(fs, u) fs:SetText(({ "64%", "82%", "100%", "31%", "9%" })[(#u + (tonumber(u:match("%d+")) or 0)) % 5 + 1]) return true end
    NSX.FG.PaintByHealth = function(f) local v = tonumber(f.__value) or 1 local h = v / (tonumber(f.__max) or 1) local c = h > .7 and { .2, .75, .35 } or h > .35 and { 1, .69, .24 } or { 1, .25, .22 } f:SetStatusBarColor(c[1], c[2], c[3]) return true end
    RD.Arm()
    NSX.YO.Again()
    for _, sp in ipairs(RD.spokes) do if sp.unit == "party2" or sp.unit == "raid4" then sp.deckTag.text:SetTextColor(1, .82, .29, 1) end end
end
SC[#SC + 1] = { "yours", function() yours({ num = "pct", colour = "health", ring = "target" }) end, 4 }
SC[#SC + 1] = { "yours40", function() yours({ num = "pct" }, 40) end, 3 }
SC[#SC + 1] = { "eats", function() eats(false) end, 6 }
SC[#SC + 1] = { "eatswords", function() eats(false) RD.SetSw("barwords", true) RD.Arm() end, 3 }
SC[#SC + 1] = { "ask", function() eats(true) end, 6 }
SC[#SC + 1] = { "barsfight", function()
    shaman()
    RD.Arm()
    RD.inFight, STATE.inCombat = true, true
    NSX.RU.BarFight(true)
    RD.PaintQuiet()
    RD.slotUp = { true, false, true, true }
    RD.totemsUntil = GetTime() + 200
    for k, t in ipairs(RD.timers) do
        t.icon:SetTexture(k ~= 3 and "pic:" .. tostring(t.totem) or nil)
        t.icon:SetShown(k ~= 3)
    end
    NSX.RU.PaintTotems()
    for k, t in ipairs(RD.timers) do if t.line then t.line:SetMinMaxValues(0, 1) t.line:SetValue(({ .7, .45, 0, .9 })[k]) t.line:SetShown(k ~= 3) end end
    COOL[RD.tide.cd], COOL[RD.trink2.cd] = "2m", "41"
    if RD.tcall.cd then COOL[RD.tcall.cd] = "12" end
end, 3 }
SC[#SC + 1] = { "narrow", function() STATE.inCombat, RD.inFight = false, false COOL = {} shaman() RD.SetDeckWidth(230) RD.Arm() end, 3 }
-- everything a box may say at once: dead, away, a cue, Mana Tide's seconds, MVP, notes, a line
local function busy()
    RD.Arm()
    local by = {}
    for _, sp in ipairs(RD.spokes) do if sp.unit and sp.deckPlate and sp.deckPlate:IsShown() then by[#by + 1] = sp end end
    local function say(sp, w, r) if sp then sp.pretend = { w, r } EN.PaintStatus(sp) end end
    local SG = NSX.SG
    local i = 0
    local jobs = {
        function(sp) RD.CueMark(sp).text = "Chain Heal" RD.CueShow(sp, true) end,
        function(sp) say(sp, "DEAD") end,
        function(sp) say(sp, "DEAD", true) end,
        function(sp) RD.TideTag(sp, 9) end,
        function(sp) say(sp, "OFFLINE") end,
        function(sp) sp.pretend = nil NSX.MV.Tag(sp, "healer") end,
        function(sp) pcall(SG.Sample, sp, "cure") end,
        function(sp) pcall(SG.Sample, sp, "nocure") end,
        function(sp) pcall(SG.Sample, sp, "noheal") end,
        function(sp) say(sp, "AFK") end,
    }
    for _, sp in ipairs(by) do
        if sp.unit ~= "target" and sp.unit ~= "targettarget" then i = i + 1 if jobs[i] then jobs[i](sp) end end
    end
end
SC[#SC + 1] = { "busy", function() party() RD.SetSw("bb", false) busy() end, 3 }
SC[#SC + 1] = { "busyraid", function() raid(20) RD.SetSw("bb", false) RD.SetSw("gtag", true) busy() end, 3 }
-- a missing buff of yours rolls in (28 Dec): the three looks, both plans, standing, half way, and the page
local function gone(look, many, part)
    shaman()
    BOOK[80], BOOK[81] = { name = "Lightning Shield", rank = "" }, { name = "Windfury Weapon", rank = "" }
    NSX.FM.BookChanged()
    RD.SetSw("rollin", true)
    RD.Arm()
    RD.frame:Show()
    local RI = NSX.RI
    d.radar.rollin = { look = look, many = many, when = "always", list = { "water", "lightning", "imbue" } }
    RI.host = nil
    local cf = CreateFrame
    CreateFrame = function(k, ...) if k == "AuraContainer" then return cf("Frame", nil, UIParent) end return cf(k, ...) end
    if not RI.Build() then print("BROKE rollin", RI.failed) end
    CreateFrame = cf
    local h = RI.host
    for i, row in ipairs(h.rows) do                       -- (drawn where the game puts them with all three gone)
        row:ClearAllPoints()
        row:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, many == "all" and (i - 1) * h.h or 0)
        row:SetShown(many == "all" or i == 1)
        if part then for j, w in ipairs(row.wheels) do
            local p = math.max(0, math.min(1, part))
            local up = row.__h * RI.SLIDE * (1 - p)
            w.a:SetAlpha(p) w.a:ClearAllPoints() w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 0, up) w.a:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, up)
        end end
    end
end
SC[#SC + 1] = { "gonetile", function() gone("tile", "first") end, 3 }
SC[#SC + 1] = { "gonepart", function() gone("tile", "first", 0.5) end, 3 }
SC[#SC + 1] = { "goneall", function() gone("tile", "all") end, 3 }
SC[#SC + 1] = { "gonewords", function() gone("words", "first") end, 2 }
SC[#SC + 1] = { "gonepic", function() gone("pic", "first") end, 2 }
SC[#SC + 1] = { "gonepage", function() gone("tile", "first") NSX.CU.Open("buffs") NSX.CU.card.__pic = true end, 2 }
-- your charges on top (28 Dec): gone, up, the last charge
local function charges(state, big, many)
    shaman()
    if many then raid(many) end
    if big then RD.SetSw("toptall", true) end
    local TP, cf, add, made = NSX.TP, CreateFrame, NSX.FA.AddSlot, {}
    CreateFrame = function(k, ...) if k == "AuraContainer" then return cf("Frame", nil, (select(2, ...))) end return cf(k, ...) end
    if TP.b then TP.b.sig, TP.b.kept = nil, nil end
    NSX.FA.AddSlot = function(c, _, _, o)
        local b = cf("Frame", nil, c)
        for _, m in ipairs({ "SetDurationText", "SetDurationBar", "SetApplicationCount" }) do b[m] = function() end end
        o.initializeFrame(b)
        made[#made + 1] = b
        return b
    end
    local fmt = TP.Format
    TP.Format = function() return {} end
    RD.Arm()
    CreateFrame, NSX.FA.AddSlot, TP.Format = cf, add, fmt
    local up, last, word = made[#made - 2], made[#made - 1], made[#made]        -- (the last build is the one that stands)
    if not word then print("BROKE no top row", TP.Report()) return end
    up:SetShown(state ~= "gone") last:SetShown(state == "last") word:SetShown(state == "last")
    up.tp.time:SetText("8 m") up.tp.count:SetText("3  \194\183")
    up.tp.bar:SetMinMaxValues(0, 100) up.tp.bar:SetValue(78)
    local t = last.tp.text:GetParent():CreateTexture(nil, "ARTWORK") t:SetAllPoints(last) t:SetColorTexture(TP.AMBER[1], TP.AMBER[2], TP.AMBER[3], 1)
    word.tp.text:SetText("1 charge")
    TP.See(state == "gone")
end
SC[#SC + 1] = { "topgone", function() charges("gone") end, 2 }
SC[#SC + 1] = { "topup", function() charges("up") end, 2 }
SC[#SC + 1] = { "toplast", function() charges("last") end, 2 }
SC[#SC + 1] = { "top20", function() charges("gone", nil, 20) end, 2 }
SC[#SC + 1] = { "top40", function() charges("last", nil, 40) end, 2 }
SC[#SC + 1] = { "groundthin", function() charges("up") NSX.TP.SetGround("thin") end, 2 }
SC[#SC + 1] = { "groundboxes", function() charges("up") NSX.TP.SetGround("boxes") end, 2 }
SC[#SC + 1] = { "toptall", function() charges("up", true) end, 2 }
-- the tablet (28 Dec): a page of it, what was pressed, what is set
local function tablet(page, first)
    shaman()
    for _, n in ipairs({ "Letters", "DeckLook", "Glass" }) do assert(loadfile("Libs/BiSKit/" .. n .. ".lua"))("BiSHealing", {}) end
    NSX.DB().radar.yours, NSX.DB().look = nil, "radar"
    if first then first(NSX.TB) end
    NSX.TB.page = nil
    NSX.TB.Show(page)
    ONLY = NSX.TB.f
end
local function opened(page, key, more)
    return function()
        NSX.TB.more = more and { [page] = true } or {}
        tablet(page)
        if key then
            NSX.TB.open = key
            if NSX.TB.BY[key].look then NSX.TB.cue = key end
            NSX.TB.Reveal() NSX.TB.Paint()
        elseif more then NSX.TB.more = {} NSX.TB.Paint() local ls = NSX.TB.Lines(page) NSX.TB.Act(ls[#ls]) end
    end
end
for _, z in ipairs({ { "frames" }, { "frames", "colour" }, { "frames", "colours", true }, { "layout" }, { "controls" }, { "bars" }, { "bars", nil, true }, { "bars", "trinknames" }, { "buffs" }, { "buffs", "watch" }, { "buffs", "rip" }, { "buffs", nil, true },
                     { "combat" }, { "combat", nil, true }, { "sound" }, { "connected" }, { "general" }, { "general", "reset" } }) do
    SC[#SC + 1] = { "tab-" .. z[1] .. (z[2] and "-" .. z[2] or "") .. (z[3] and "-more" or ""), opened(z[1], z[2], z[3]), 2 }
end
-- the page of sounds (2 Jan): something on the box, each drawer
for _, z in ipairs({ { "sounds", "sounds" }, { "sounds-more", "sounds", "Creatures" }, { "sounds-buffs", "buffs" }, { "sounds-typed", "buffs", nil, "re" }, { "sounds-moments", "moments" }, { "sounds-bags", "bags" } }) do
    SC[#SC + 1] = { z[1], function()
        local N = { [1949] = "Hellfire", [139] = "Renew", [774] = "Rejuvenation", [8936] = "Regrowth", [12294] = "Mortal Strike", [118] = "Polymorph", [17] = "Power Word: Shield", [1022] = "Blessing of Protection", [10060] = "Power Infusion",
            [29166] = "Innervate", [2825] = "Bloodlust", [974] = "Earth Shield", [16177] = "Ancestral Fortitude", [1044] = "Blessing of Freedom", [5782] = "Fear", [853] = "Hammer of Justice", [15487] = "Silence", [1714] = "Curse of Tongues",
            [348] = "Immolate", [589] = "Shadow Word: Pain", [2094] = "Blind", [7386] = "Sunder Armor", [17626] = "Flask of the Titans", [17628] = "Supreme Power" }
        C_Spell = setmetatable({ GetSpellName = function(id) return N[id] end, GetSpellTexture = function() return 134400 end }, { __index = C_Spell })
        NSX.HR.BuffOfItem = function(id) return id > 0 and 17628 or nil end
        NSX.SP.Bags = function() return { { t = "item", v = 1, word = "Flask of Supreme Power", pic = 134400 }, { t = "item", v = 2, word = "Talisman of Ephemeral Power", pic = 134400 } } end
        tablet("sound", function() NSX.DB().radar.heard = { v = 1, folded = 1 } end)
        local HR, SP = NSX.HR, NSX.SP
        for _, id in ipairs({ 1949, 139, 12294 }) do HR.Add(HR.Spell(id)) end
        HR.Add(HR.MOMENT.gone) HR.Add(HR.MOMENT.next)
        HR.Put("Renew", "clip", 569222) HR.Put("Renew", "name") HR.Put("Renew", "spell")
        SP.sel, SP.tab, SP.shelf, SP.q = "Renew", z[2], z[3] or "Popular", z[4] or ""
        NSX.TB.Paint()
    end, 2 }
end
SC[#SC + 1] = { "tab-find", function() tablet("frames") NSX.TB.f.find:SetText("mana") NSX.TB.Look4("mana") end, 2 }
SC[#SC + 1] = { "tab-share", function() tablet("frames") NSX.TB.ShareShow("export") end, 2 }
SC[#SC + 1] = { "tab-classic", function() tablet("frames", function() NSX.DB().look = "classic" end) end, 2 }
local function binds()
    local FM = NSX.FM
    for _, b in ipairs({ { "", "left", "Healing Wave" }, { "", "right", "Chain Heal" }, { "shift-", "left", "Lesser Healing Wave" }, { "ctrl-", "wheelup", "Cure Poison" } }) do FM.Set(b[1], b[2], b[3]) end
end
SC[#SC + 1] = { "tabclicks0", function() tablet("clicks", binds) end, 2 }
SC[#SC + 1] = { "tabclicks", function() tablet("clicks", binds) NSX.TB.Press("left", "shift-") end, 2 }
SC[#SC + 1] = { "tabclicksns", function()
    tablet("clicks", function() binds() NSX.FM.Set("", "middle", "Nature's Swiftness+Healing Wave(Rank 10)") NSX.FM.Set("", "wheelup", "Lesser Healing Wave(Rank 6)") end)
    local TB = NSX.TB
    local kP = NSX.FM.Palette
    NSX.FM.Palette = function() return { { name = "Healing Wave", rank = "Rank 10" }, { name = "Lesser Healing Wave", rank = "Rank 6" }, { name = "Chain Heal", rank = "Rank 3" }, { name = "Riptide" },
        { name = "Nature's Swiftness" }, { name = "Cure Poison" }, { name = "Cure Disease" }, { name = "Ancestral Spirit", rank = "Rank 5" } } end
    TB.Paint()
    for _, b in ipairs(TB.f.pages.clicks.drawer.b) do if b.x and b.x.name == "Nature's Swiftness" then TB.LiftSpell(b) TB.ghost:SetScript("OnUpdate", nil) TB.ghost:Hide() end end
    NSX.FM.Palette = kP
    TB.Say("Nature's Swiftness first, then Healing Wave.")
end, 2 }
-- the trinket menu under its button (30 Dec 2026): eleven carried, three on the list, one cooling, one waiting for the fight's end
SC[#SC + 1] = { "trinkmenu", function()
    for _, z in ipairs(SC) do if z[1] == "barstrink" then z[2]() end end
    local TR = NSX.TR
    local names = { "Hand of Justice", "Zandalarian Hero Charm", "Second Wind", "Briarwood Reed", "Talisman of Ephemeral Power", "Darkmoon Card: Blue Dragon", "Mindtap Talisman",
        "Royal Seal of Eldre'Thalas", "Burst of Knowledge", "Draconic Infused Emblem", "Eye of the Beast", "Scarab Brooch", "Shard of the Scale" }
    local bags = {}
    for i = 1, #names do bags[i] = i end
    TR.Owned = function() return bags end
    TR.Name = function(id) return names[id] end
    TR.Icon = function(id) return "pic:trinket" .. (id % 2 == 0 and 13 or 14) end
    TR.Worn = function(slot) return slot == 13 and 3 or 4 end
    TR.List = function(slot) return slot == 13 and { 3, 2, 5, 9 } or { 4 } end
    TR.Places = function() local t = {} for _, id in ipairs(bags) do t[id] = { 0, id } end return t end
    TR.Left = function(id) return ({ [5] = 72, [9] = 24 })[id] or 0 end
    if TR.queue then TR.queue[13] = 7 end
    TR.col = nil
    TR.OpenFly(NSX.RD.trink1)
    print("  menu", TR.flyWhy, TR.col and TR.col.named)
end, 3 }
for _, z in ipairs({ { "trinkmenu2", 14, function() RD.SetSw("trinknames", false) RD.Arm() end }, { "trinkmenu40", 13, function() raid(40) for _, k in ipairs({ "tools", "totems", "timers" }) do RD.SetSw(k, true) end RD.Arm() end } }) do
    SC[#SC + 1] = { z[1], function()
        for _, q in ipairs(SC) do if q[1] == "trinkmenu" then q[2]() end end
        z[3]()
        NSX.TR.OpenFly(z[2] == 13 and RD.trink1 or RD.trink2)
    end, 3 }
end
SC[#SC + 1] = { "tabtrinkets", function()
    local TR = NSX.TR
    local names = { "Hand of Justice", "Zandalarian Hero Charm", "Second Wind", "Briarwood Reed", "Talisman of Ephemeral Power", "Burst of Knowledge", "Carrot on a Stick", "Darkmoon Card: Blue Dragon", "Eye of the Beast", "Mark of the Chosen",
        "Rune of the Guard Captain", "Dormant Heart of the Mountain", "Chained Essence of Eranikus" }
    local all = {} for i = 1, #names do all[i] = i end
    TR.Owned = function() return all end
    TR.Name = function(id) return names[id] end
    TR.Icon = function() return 134400 end
    TR.Where = function(id) return "bag", 0, id end
    TR.Left = function(id) return id == 3 and 72 or 0 end
    TR.Worn = function(slot) return slot == 13 and 2 or 4 end
    TR.List = function(slot) return slot == 13 and { 2, 3, 12 } or { 4, 5 } end
    tablet("trinkets")
end, 2 }
-- every class as the probe's own stage makes it (29 Dec): cls-druid, cls-druid-lines ... (Studio.lua, ST.Classes)
for _, z in ipairs(NSX.Studio.Classes()) do
    if z.id ~= "sorted" then
        SC[#SC + 1] = { "cls-" .. z.id, function()
            AuraContainerSortMethod = { ExpirationOnly = 5 }
            AnchorUtil = { FlowDirection = { Right = 1, Up = 2 } }
            NSX.FG.anchor = NSX.FG.anchor or CreateFrame("Frame")
            NSX.DH.rules = {}                                    -- (the game's writer of seconds: ST.Row writes them itself)
            local f, why = z.Stage()
            print("  " .. tostring(f and z.Say() or why), z.Wrong() and "WRONG " .. table.concat(z.Wrong(), "; ") or "")
        end, 2 }
    end
end
-- the page's pictures (StudioGallery.lua): g-01-party ... What stands in front of the painting, without it
for _, z in ipairs(NSX.Studio.GALLERY or {}) do
    SC[#SC + 1] = { "g-" .. z[1], function()
        shaman()
        for _, n in ipairs({ "Letters", "DeckLook", "Glass" }) do assert(loadfile("Libs/BiSKit/" .. n .. ".lua"))("BiSHealing", {}) end
        NSX.FG.anchor = NSX.FG.anchor or CreateFrame("Frame")
        AuraContainerSortMethod = { ExpirationOnly = 5 }
        AnchorUtil = { FlowDirection = { Right = 1, Up = 2 } }
        NSX.DH.rules = {}
        local f, why = z[6].stage()
        print("  " .. z[1], f and "stands" or why)
        NSX.RO.Tick(1)                                            -- (the roll into it is over)
        if f and z[6].hold() ~= RD.frame then ONLY = f end
    end, 2 }
end
local want = {}
for i = 2, select("#", ...) do want[select(i, ...)] = true end
for _, s in ipairs(SC) do
    if not next(want) or want[s[1]] then
        local ok, err = xpcall(s[2], debug.traceback)
        if not ok then print("BROKE", s[1], err) end
        if RD.frame then RD.frame:Show() RD.Paint() print('  look', NSX.FG.Look(), RD.Deck(), RD.frame.__w, RD.frame.__h, #FRAMES) SHOOT(s[1], s[3]) end
    end
end
