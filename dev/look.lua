-- THE DECK DRAWN OUTSIDE THE GAME (27 Dec 2026): the suite's own pretend client and the real files, laid out for real, written
-- as a page: every frame, bar and letter where the code puts it. From BiSHealing: lua dev/look.lua <out dir> [scene ...]
-- then python dev/look.py <out dir> for the pictures. A look, not a check: dev/tests.lua checks.
local OUT = assert(arg[1], "where to?")
local src = assert(io.open("dev/tests.lua", "rb")):read("*a"):gsub("\r\n", "\n")
local cut1 = assert(src:find("local LOADED = {}", 1, true))
local cut2 = assert(src:find("ok(#LOADED >= 8", 1, true))
local before = [==[
do  -- curves that answer: a colour at a share, as the client folds them
    local function mk()
        local c = { pts = {} }
        function c:SetType() end
        function c:AddPoint(x, col) self.pts[#self.pts + 1] = { x, col } table.sort(self.pts, function(a, b) return a[1] < b[1] end) end
        function c:ClearPoints() self.pts = {} end
        function c:Evaluate(x)
            local p = self.pts
            if #p == 0 then return nil end
            local lo, hi = p[1], p[#p]
            for i = 1, #p do if p[i][1] <= x then lo = p[i] end end
            for i = #p, 1, -1 do if p[i][1] >= x then hi = p[i] end end
            local t = hi[1] > lo[1] and (x - lo[1]) / (hi[1] - lo[1]) or 0
            if type(lo[2]) ~= "table" then return lo[2] + (hi[2] - lo[2]) * t end
            local a, b = { lo[2]:GetRGBA() }, { hi[2]:GetRGBA() }
            return CreateColor(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t)
        end
        return c
    end
    C_CurveUtil = C_CurveUtil or {}
    C_CurveUtil.CreateColorCurve, C_CurveUtil.CreateCurve = mk, mk
    CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a or 1, GetRGBA = function() return r, g, b, a or 1 end, GetRGB = function() return r, g, b end } end
    HP, MP = {}, { player = 62 }
    UnitHealthPercent = function(u, _, c) local v = (HP[u] or 100) / 100 if type(c) == "table" and c.Evaluate then return c:Evaluate(v) end return v * 100 end
    UnitPowerPercent = function(u, _, _, c) local v = (MP[u] or 100) / 100 if type(c) == "table" and c.Evaluate then return c:Evaluate(v) end return v * 100 end
    UnitHealth = function(u) return HP[u] or 100 end UnitHealthMax = function() return 100 end
    UnitPower = function(u) return MP[u] or 100 end UnitPowerMax = function() return 100 end
end
]==]
local world = "STATE, FRAMES, TICKER, SECRET, FIRE_, NSX = STATE, frames, TICK, secretMeta, nil, NS\n"
local f = assert(io.open("dev/lookscenes.lua", "rb"))
local scenes = f:read("*a"):gsub("\r\n", "\n") f:close()
arg = { [0] = "dev/tests.lua", OUT, select(2, unpack(arg)) }
local whole = src:sub(1, cut1 - 1) .. before .. src:sub(cut1, cut2 - 1) .. world .. ";(function(...)\n" .. scenes .. "\nend)(unpack(arg))\n"
assert(loadstring(whole, "=look"))()
