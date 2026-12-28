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
local function under(o) local p = o while p do if p == RD.frame then return true end p = p.__parent end return false end
local function alphaOf(o) local a, p = 1, o while p do a = a * num(p.__alpha, 1) if p.__ignoreParentAlpha then break end p = p.__parent end return a end
local function strata(o) local p = o while p do if p.__strata then return STR[p.__strata] or 3 end p = p.__parent end return 3 end
local function clipOf(o) local p, c = o, nil while p do if p.__clips then local l, t, r, b = rect(p) if l then c = c and { math.max(c[1], l), math.max(c[2], t), math.min(c[3], r), math.min(c[4], b) } or { l, t, r, b } end end p = p.__parent end return c end
local ICON = {}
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
                for _, g in ipairs(fr.__regions or {}) do
                    if g ~= fr.__fill and g.__shown ~= false and g.__layer ~= "HIGHLIGHT" and not g.__isMask and (g.__color or type(g.__texture) == "string" or type(g.__texture) == "number" or g.__atlas) then
                        local L, T, R, B = rect(g)
                        local ga = a * num(g.__alpha, 1)
                        if L and ga > 0.01 and R > L and B > T then
                            local tex, h = tostring(g.__texture or ""), nil
                            if g.__color then h = "<i style='background:" .. css(g.__color, ga) .. "'></i>"
                            elseif tex:lower():find("white") then h = "<i style='background:" .. css(g.__vertex, ga) .. "'></i>"
                            else h = ("<i title='%s' style='opacity:%.2f;background:%s;filter:%s;box-shadow:inset 0 0 0 1px #0008'></i>"):format(tex:gsub("'", ""), ga, ICON[tex] or "linear-gradient(135deg,#7b93c8,#5b4a86 55%,#c08a4a)", g.__desat and "grayscale(1)" or "none") end
                            put(g, fr, g.__layer, num(g.__sublevel, 0), h, L, T, R, B)
                        end
                    end
                end
                for _, s in ipairs(fr.__fontstrings or {}) do
                    if s.__shown ~= false and type(s.__text) == "string" and s.__text ~= "" then
                        local L, T, R, B = rect(s)
                        local sa = a * num(s.__alpha, 1)
                        if L and sa > 0.01 then
                            local k = fr:GetEffectiveScale() / UIParent:GetEffectiveScale()
                            local t = s.__text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub("|c%x%x(%x%x%x%x%x%x)", "<span style='color:#%1'>"):gsub("|r", "</span>")
                            local ol = (s.__flags or ""):find("OUTLINE") and "text-shadow:1px 0 #000,-1px 0 #000,0 1px #000,0 -1px #000,1px 1px #000,-1px -1px #000;" or "text-shadow:1px 1px 0 #000a;"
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
SC[#SC + 1] = { "raid40", function() raid(40) RD.Arm() end, 2 }
local want = {}
for i = 2, select("#", ...) do want[select(i, ...)] = true end
for _, s in ipairs(SC) do
    if not next(want) or want[s[1]] then
        local ok, err = xpcall(s[2], debug.traceback)
        if not ok then print("BROKE", s[1], err) end
        if RD.frame then RD.frame:Show() RD.Paint() print('  look', NSX.FG.Look(), RD.Deck(), RD.frame.__w, RD.frame.__h, #FRAMES) SHOOT(s[1], s[3]) end
    end
end
