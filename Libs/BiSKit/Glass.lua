--[[
  BiSTheme / Glass.lua  --  THE PHONE'S LOOK FOR EVERY OTHER WINDOW (25 Dec 2026, BiS Shell as the laptop).

  Arn: "lets start on bis shells redoing everything like the new ui" - "we are redoing all the windows and all the game bars all the cards all that".
  What the phone wears (DeckLook.lua) drawn by any addon's own windows: the colours, the round corners, a key, a window with its top line. Built ONCE
  here; an addon says WHAT a thing is ("card", "sunken", "ink"), never a colour.

    G.rgb(name, night)            a colour of the look that is on. The phone's own look while BiS>OS is here, else Glass by the PC's clock
                                  night = its dark half always: a console over a game's picture, a terminal
    G.Rounded(owner, layer, r)    a round ground that answers like a texture
    G.Wear(thing, how, name, a)   colours it now and again whenever the look changes; how = "ground" | "ink" | "tint"
    G.Picture(owner, layer, r)    a picture with round corners over its whole owner: p:Cover(file, w/h of what is painted, fx, fy, { l, r, t, b } = where it sits in its file) = cut to fit, never stretched (minor 2; the last one 4)
    G.Text(parent, size, name)    words
    G.Key(parent, o)              a key: { word, fn, kind = "fill" | "card" | "quiet", tip = { a, b }, w, h, size }
    G.Line(parent, size, o)       A LINE THAT SAYS WHAT IS GOING ON and rolls to the next thing (minor 10): l:Say("3 to go") or l:Say({ "last call, ", { "5", "gold" } });
                                  only the piece that is different rolls. You anchor it LEFT and RIGHT, it cuts at its right edge. o = { night, name = colour, cursor }
    G.Window(o)                   `says = true` = its top line is such a line after a gold BiS>: f.line (anchor its RIGHT to your leftmost key), f:Say(words)
                                  { name, title, w, h, min = {w, h}, place = fn(pos) -> pos, max = fn(on), size = fn(w, h), close = fn, night }
                                  f:Into(host, at) = it stands INSIDE another window from now on (a laptop's desktop; minor 2), f:Into(nil) = on the screen again;
                                  f:Front() = before its neighbours
    G.OnLook(fn)                  told after a change
    G.PowerSlide(over, o)         "slide to power off" over a phone or a laptop: it logs this character out (o = { r, level, up, done, gone = fn }); G.SlideAway()

  Sizes are the phone's: 1.25 dots of the screen a unit at 1440 high, whatever the game's UI scale is (G.Base).
  No event, no OnUpdate (the slide has both, only while it is up): the phone tells of a change (Deck.lua's D.Skin), a window looks at the clock when it is shown.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local MINOR = 10                                           -- 7 (26 Dec): slide to power off (G.PowerSlide), the power sign
                                                           -- 6 (26 Dec): a UI scale set after the login (G.Scaled)
                                                           -- 5 (26 Dec): words in the letters the player picked (Letters.lua)
if (T.GLASS_MINOR or 0) >= MINOR or not T.Letters then return end
T.GLASS_MINOR = MINOR

local G = T.Glass or {}                                    -- (the same table: what already wears a colour from an older one keeps asking)
T.Glass = G
G.DISC = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
G.WHITE = "Interface\\Buttons\\WHITE8X8"
G.FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
G.ART = G.ART or {}                                            -- { disc = { [radius in dots] = file } }: the addon's own round pictures (else the phone's, else the game's)
G.RADIUS = { window = 14, card = 14, box = 10, key = 10, chip = 8, piece = 8, bar = 16 }
G.DOTS = { per = 1.25 / 1440, least = 1.1 }
G.STEP = 100                                               -- between two windows of one host: room for all a window holds
G.HEAD = 32                                                -- a window's top line

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a, b end
end

-- THE LOOK ----------------------------------------------------------------------------------------------------------------
--- What is on now: DeckLook's table for it. A look from before (no light half) stays what it is.
function G.Look(night)
  local K, D = T.DeckLook, T.Deck
  local key, day, strong = "glass", nil, false
  if D and D.Theme and D.Store and D.HOST then              -- (the phone is here: an addon that only carries the file has no host)
    key, day, strong = D.Store().theme or "dark", D.IsDay(), D.IsClear()
  else
    day = K.Day(tonumber(date and date("%H")))
  end
  if night then
    day = false
    for _, t in ipairs(K.THEMES) do if t.key == key and t.day then key = "dark" end end
  end
  return K.Resolve(key, day, strong)
end
G.ALIAS = { muted = "dim", bg = "ground", surface = "card" }
function G.Hex(name, night)
  local hex, A = G.Look(night).hex, T.DeckLook.ALIAS
  name = G.ALIAS[name] or name
  if name == "onFill" and not hex.onFill then name = "ground" end      -- (a look from before: its key is gold, and white on gold cannot be read)
  return hex[name] or hex[A[name]] or T.hex and (T.hex[name] or T.hex[A[name]]) or hex.ink or T.hex and T.hex.ink or "ffffff"
end
local readable = {}
function G.rgb(name, night)
  local cc = type(name) == "string" and name:match("^%u+$") and RAID_CLASS_COLORS and RAID_CLASS_COLORS[name]
  if type(cc) == "table" and type(cc.r) == "number" then       -- (minor 9: a class is a colour here too, made readable on the ground it stands on)
    local on, K = G.Hex("sunken", night), T.DeckLook
    local x = readable[name]
    if not x or x.on ~= on then
      local r, g, b = tonumber(on:sub(1, 2), 16) / 255, tonumber(on:sub(3, 4), 16) / 255, tonumber(on:sub(5, 6), 16) / 255
      x = K.Readable and { K.Readable(cc.r, cc.g, cc.b, on, r + g + b < 1.5) } or { cc.r, cc.g, cc.b }
      x.on = on readable[name] = x
    end
    return x[1], x[2], x[3]
  end
  local h = G.Hex(name, night)
  return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end

G.worn, G.ears = G.worn or setmetatable({}, { __mode = "k" }), G.ears or {}
local worn, ears = G.worn, G.ears
local HOW = {
  ground = function(o, r, g, b, a) o:SetColorTexture(r, g, b, a) end,
  tint = function(o, r, g, b, a) o:SetVertexColor(r, g, b, a) end,
  ink = function(o, r, g, b, a) o:SetTextColor(r, g, b, a) end,
}
function G.Wear(o, how, name, a, night)
  local w = worn[o]
  if w and w.how == how and w.name == name and w.a == a and w.night == night and w.look == G.look then return o end
  if not w then w = {} worn[o] = w end
  w.how, w.name, w.a, w.night, w.look = how, name, a, night, G.look
  local r, g, b = G.rgb(name, night)
  HOW[how](o, r, g, b, a or 1)
  return o
end
function G.OnLook(fn) ears[#ears + 1] = fn end
--- The look changed (or may have): everything that wears a colour asks again. Answers whether it did.
function G.Repaint()
  local now = tostring(G.Look()) .. tostring(G.Look(true))
  if now == G.look then return false end
  G.look = now
  for o, w in pairs(worn) do
    w.look = now
    local r, g, b = G.rgb(w.name, w.night)
    local dim = o.GetAlpha and o:GetAlpha()                -- (the client keeps one alpha for a colour and for SetAlpha: what was hidden or faint stays it)
    HOW[w.how](o, r, g, b, w.a or 1)
    if type(dim) == "number" and dim ~= (w.a or 1) then o:SetAlpha(dim) end
  end
  for _, fn in ipairs(ears) do pcall(fn) end
  return true
end

-- SIZES -------------------------------------------------------------------------------------------------------------------
--- What a window of ours is scaled by, so that it is as big on everybody's screen (24 Dec 2026: he builds at UI scale 0.53, others play at 0.64 to 1).
function G.Base()
  local _, high = ask(rawget(_G, "GetPhysicalScreenSize"))
  local ui = UIParent and ask(UIParent.GetEffectiveScale, UIParent)
  if type(high) ~= "number" or high < 400 or type(ui) ~= "number" or ui <= 0 then return 1 end
  return math.max(G.DOTS.least, G.DOTS.per * high) * 768 / high / ui
end
-- THE UI SCALE MAY COME LATE (26 Dec 2026, Arn's two pictures of one window: "how come they are differnet size?"): a window that stands open from the login on took the scale of
-- that moment, then another addon set the game's own. So whatever stands on the screen at G.Base() says so here once, and is looked at again when the scale changes.
G.scaled = G.scaled or {}
--- `want()` = the scale it should have now, nil = leave it alone (default G.Base); `done()` after a change.
function G.Scaled(f, want, done) G.scaled[f] = { want = want or G.Base, done = done } end
function G.ScaleLook()
  local n = 0
  for f, o in pairs(G.scaled) do
    local s, want = ask(f.GetScale, f), o.want()
    if want and f:IsShown() and type(s) == "number" and math.abs(s - want) > 0.002 and not (InCombatLockdown and InCombatLockdown() and f.IsProtected and f:IsProtected()) then
      f:SetScale(want)
      n = n + 1
      if o.done then o.done() end
    end
  end
  if n > 0 then G.Repaint() end
  return n
end
function G.ScaleSoon(s)
  if not (C_Timer and C_Timer.After) then return end
  s = s or 0.05
  if G.lookAt and G.lookAt[s] then return end
  G.lookAt = G.lookAt or {}
  G.lookAt[s] = true
  C_Timer.After(s, function() G.lookAt[s] = nil G.ScaleLook() end)
end
if not G.scaleEv then
  G.scaleEv = CreateFrame("Frame")
  for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "PLAYER_REGEN_ENABLED" }) do pcall(G.scaleEv.RegisterEvent, G.scaleEv, e) end
  if hooksecurefunc and UIParent and UIParent.SetScale then pcall(hooksecurefunc, UIParent, "SetScale", function() G.ScaleSoon() end) end      -- (an addon that sets it tells nobody)
end
G.scaleEv:SetScript("OnEvent", function(_, e)
  G.ScaleSoon()
  if e == "PLAYER_ENTERING_WORLD" then G.ScaleSoon(3) end
end)
--- Dots of the screen in one unit of a frame.
function G.Dots(f)
  local _, high = ask(rawget(_G, "GetPhysicalScreenSize"))
  local s = f and ask(f.GetEffectiveScale, f)
  if type(high) ~= "number" or high < 400 or type(s) ~= "number" or s <= 0 then return 1 end
  return s * high / 768
end
function G.Px(n, f) local k = G.Dots(f) return math.max(1, math.floor(n * k + 0.5)) / k end
function G.Disc(r, f)
  local art = G.ART.disc or T.Deck and T.Deck.ART and T.Deck.ART.disc
  local want, best, most = r * G.Dots(f), nil, nil
  for px in pairs(art or {}) do
    if px >= want and (not best or px < best) then best = px end
    if not most or px > most then most = px end
  end
  return best and art[best] or most and art[most] or G.DISC
end
function G.Soft(t) if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end return t end

-- ROUND CORNERS -----------------------------------------------------------------------------------------------------------
-- (moved here from Deck.lua, which draws with the same: `host` = who answers Disc, Px, Dots, Soft and DISC)
local CORNERS = { { "TOPLEFT", 0, 0.5, 0, 0.5 }, { "TOPRIGHT", 0.5, 1, 0, 0.5 }, { "BOTTOMLEFT", 0, 0.5, 0.5, 1 }, { "BOTTOMRIGHT", 0.5, 1, 0.5, 1 } }
local RR = {}
RR.__index = RR
--- (`inset` = that much smaller than its owner all round, `sub` = its place in the layer: two on ONE owner draw in a sure order)
function G.Rounded(owner, layer, radius, inset, sub, host)
  host = host or G
  local o = setmetatable({ owner = owner, host = host, radius = radius or host.RADIUS.piece, inset = inset or 0, sub = sub or 0, parts = {}, c = {}, shown = true, alpha = 1, rounded = true }, RR)
  local function t() local x = owner:CreateTexture(nil, layer or "BACKGROUND", nil, o.sub) o.parts[#o.parts + 1] = x return x end
  o.mid, o.top, o.bot = t(), t(), t()
  for i, k in ipairs(CORNERS) do local x = host.Soft(t()) x:SetTexture(host.DISC) x:SetTexCoord(k[2], k[3], k[4], k[5]) o.c[i] = x end
  o:Fit()
  return o
end
--- The corner for the owner's size now; the pieces placed again only when it changed.
function RR:Fit()
  local R, f, n, H = self.radius, self.owner, self.inset, self.host
  local dots = H.Dots(f)
  if n > 0 and n <= 2 then n = H.Px(n, f) end               -- (a rim: the same thickness all round)
  local w, h = ask(f.GetWidth, f), ask(f.GetHeight, f)
  if type(w) == "number" and w > 0 and type(h) == "number" and h > 0 then R = math.max(0, math.min(R, math.floor(math.min(w, h) / 2) - n)) end
  if self.R == R and self.dots == dots then return R end
  self.R, self.dots = R, dots
  local file = H.Disc(R, f)
  if self.file ~= file then
    self.file = file
    for i, x in ipairs(self.c) do x:SetTexture(self.flat and (self.flat == "ALL" or CORNERS[i][1]:find(self.flat)) and G.WHITE or file) end
  end
  local m, tp, bt = self.mid, self.top, self.bot
  m:ClearAllPoints() m:SetPoint("TOPLEFT", f, "TOPLEFT", n, -R - n) m:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -n, R + n)
  tp:ClearAllPoints() tp:SetPoint("TOPLEFT", f, "TOPLEFT", R + n, -n) tp:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -R - n, -R - n)
  bt:ClearAllPoints() bt:SetPoint("TOPLEFT", f, "BOTTOMLEFT", R + n, R + n) bt:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -R - n, n)
  for i, k in ipairs(CORNERS) do
    local x = self.c[i]
    x:ClearAllPoints() x:SetPoint(k[1], f, k[1], k[2] == 0 and n or -n, k[4] == 0 and -n or n) x:SetSize(math.max(R, 1), math.max(R, 1))
    if R > 0 and self.shown then x:Show() else x:Hide() end
  end
  return R
end
--- Square on one side ("TOP", "BOTTOM", "LEFT", "RIGHT"; "ALL" = no round corner, the middle piece of a stack; nil = round all over).
function RR:Flat(side)
  if self.flat == side then return self end
  self.flat, self.file = side, nil
  self.R = nil
  self:Fit()
  return self
end
--- Another corner from now on (a piece used for another kind, another look).
function RR:Corner(radius)
  if self.radius == radius then return end
  self.radius, self.R = radius, nil
  self:Fit()
end
function RR:SetColorTexture(r, g, b, a)
  self:Fit()
  a = a or 1
  if self.r == r and self.g == g and self.b == b and self.a == a then return end
  self.r, self.g, self.b, self.a = r, g, b, a
  self.mid:SetColorTexture(r, g, b, a) self.top:SetColorTexture(r, g, b, a) self.bot:SetColorTexture(r, g, b, a)
  for _, x in ipairs(self.c) do x:SetVertexColor(r, g, b, a) end
  if self.alpha ~= 1 then for _, x in ipairs(self.parts) do x:SetAlpha(self.alpha) end end
end
RR.SetVertexColor = RR.SetColorTexture                     -- (a white plate that was tinted: the same words)
function RR:SetAlpha(a) if self.alpha == a then return end self.alpha = a for _, x in ipairs(self.parts) do x:SetAlpha(a) end end
function RR:GetAlpha() return self.alpha end
function RR:Show() self.shown = true for _, x in ipairs(self.parts) do x:Show() end if (self.R or 1) <= 0 then for _, x in ipairs(self.c) do x:Hide() end end end
function RR:Hide() self.shown = false for _, x in ipairs(self.parts) do x:Hide() end end
function RR:IsShown() return self.shown end
function RR:SetShown(on) if on then self:Show() else self:Hide() end end
function RR:SetAllPoints() end              -- (always its owner's whole box)
function RR:SetPoint() end
function RR:ClearAllPoints() end

-- A PICTURE WITH ROUND CORNERS (minor 2, the laptop's painting and its games): three bands and four corners, each corner cut by a round mask.
local PP = {}
PP.__index = PP
function G.Picture(owner, layer, radius, sub)
  local p = setmetatable({ owner = owner, radius = radius or G.RADIUS.box, parts = {}, masks = {} }, PP)
  for i = 1, 7 do p.parts[i] = owner:CreateTexture(nil, layer or "BORDER", nil, sub or 0) end
  for i = 1, 4 do
    local m = ask(owner.CreateMaskTexture, owner)
    if m then p.masks[i] = m ask(p.parts[3 + i].AddMaskTexture, p.parts[3 + i], m) end
  end
  return p
end
--- `ratio` = the painting's own width / height (its file may be squeezed); `fx`, `fy` = which part is kept when it is cut (0.5 = the middle).
function PP:Cover(file, ratio, fx, fy, cut)
  if self.file ~= file then for _, x in ipairs(self.parts) do x:SetTexture(file) end end
  self.file, self.ratio, self.fx, self.fy, self.w = file, ratio or 1, fx or 0.5, fy or 0.5, nil
  self.cut = type(cut) == "table" and cut or nil           -- (a file is as wide as a power of two: what is painted may end before it does)
  self:Fit()
end
function PP:Fit()
  local f, w, h = self.owner, self.owner:GetWidth(), self.owner:GetHeight()
  if not self.file or type(w) ~= "number" or w <= 0 or h <= 0 or self.w == w and self.h == h then return end
  self.w, self.h = w, h
  local R = G.Px(math.min(self.radius, w / 2, h / 2), f)
  local have, l, t, cw, ch = w / h, 0, 0, 1, 1             -- the part of the file that is seen
  if have > self.ratio then ch = self.ratio / have t = (1 - ch) * self.fy else cw = have / self.ratio l = (1 - cw) * self.fx end
  local c = self.cut
  if c then l, cw, t, ch = c[1] + l * (c[2] - c[1]), cw * (c[2] - c[1]), c[3] + t * (c[4] - c[3]), ch * (c[4] - c[3]) end
  local function put(x, x0, y0, x1, y1)
    x:ClearAllPoints()
    x:SetPoint("TOPLEFT", f, "TOPLEFT", x0, -y0) x:SetSize(x1 - x0, y1 - y0)
    x:SetTexCoord(l + cw * x0 / w, l + cw * x1 / w, t + ch * y0 / h, t + ch * y1 / h)
  end
  local p = self.parts
  put(p[1], 0, R, w, h - R) put(p[2], R, 0, w - R, R) put(p[3], R, h - R, w - R, h)
  local disc = G.Disc(R, f)
  for i, k in ipairs(CORNERS) do
    local x0, y0 = k[2] == 0 and 0 or w - R, k[4] == 0 and 0 or h - R
    put(p[3 + i], x0, y0, x0 + R, y0 + R)
    local m = self.masks[i]
    if m then m:SetTexture(disc, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") m:ClearAllPoints() m:SetPoint(k[1], f, k[1], 0, 0) m:SetSize(2 * R, 2 * R) end
  end
end
function PP:SetAlpha(a) for _, x in ipairs(self.parts) do x:SetAlpha(a) end end
function PP:SetDesaturated(on) for _, x in ipairs(self.parts) do ask(x.SetDesaturated, x, on) end end
function PP:SetShown(on) for _, x in ipairs(self.parts) do if on then x:Show() else x:Hide() end end end

-- PIECES ------------------------------------------------------------------------------------------------------------------
--- A line of a window in this size, in the letters that are on. `o.font` of G.Text = a font of its own (a terminal's): that one is left alone.
function G.Size(s, size, flags) return T.Letters.Set(s, size, flags, "window") end
function G.Text(parent, size, name, o)
  o = o or {}
  local s = parent:CreateFontString(nil, "OVERLAY")
  if o.font then s:SetFont(o.font, size or 13, o.flags or "") else G.Size(s, size or 13, o.flags) end
  if s.SetWordWrap then s:SetWordWrap(o.wrap and true or false) end
  if o.how and s.SetJustifyH then s:SetJustifyH(o.how) end
  G.Wear(s, "ink", name or "ink", nil, o.night)
  if o.text then s:SetText(o.text) end
  return s
end

--- THE TOP LINE AS A TERMINAL (Arn, 1 Jan 2027: "the only thing i like about the old window is the header looks like a real terminal that changes
--- depending on what the game is doing"; picked ROLLED of three, https://claude.ai/artifact/PFeuQVmLpuPjCQ9AHNB8Cb). Words in pieces: as many pieces
--- as before = only those that are different roll up, the others stand or step aside; another number of pieces = the whole line rolls.
--- Nothing runs while nothing rolls. The cursor blinks by the client's own animation.
G.LINE = { secs = 0.32, space = 0.3 }
local function pieces(words, name)
  local out = {}
  for _, p in ipairs(type(words) == "table" and words or { words }) do
    local s, ink = p, name
    if type(p) == "table" then s, ink = p[1], p[2] or name end
    s = tostring(s == nil and "" or s)
    -- (spaces at a piece's ends are a gap of ours: the client does not count them alike everywhere)
    local a, mid, z = s:match("^( *)(.-)( *)$")
    if mid ~= "" then out[#out + 1] = { s = mid, ink = ink, before = #a, after = #z } elseif out[#out] then out[#out].after = out[#out].after + #a end
  end
  return out
end
function G.Line(parent, size, o)
  o, size = o or {}, size or 13
  local l = CreateFrame("Frame", nil, parent)
  l:SetHeight(o.h or size + 9)
  if l.SetClipsChildren then l:SetClipsChildren(true) end
  local box = CreateFrame("Frame", nil, l)                 -- (a frame cuts its children: the words are a child's)
  box:SetAllPoints(l)
  l.now, l.old, l.free, l.said = {}, {}, {}, ""
  if o.cursor ~= false then
    l.cur = G.Wear(box:CreateTexture(nil, "ARTWORK"), "ground", "dim", 1, o.night)
    l.cur:SetSize(math.floor(size * 0.55), 2)
    local g = ask(l.cur.CreateAnimationGroup, l.cur)
    local on = g and ask(g.CreateAnimation, g, "Alpha")
    local off = g and ask(g.CreateAnimation, g, "Alpha")
    if on and off then
      on:SetFromAlpha(1) on:SetToAlpha(1) on:SetDuration(0.5) on:SetOrder(1)
      off:SetFromAlpha(0) off:SetToAlpha(0) off:SetDuration(0.5) off:SetOrder(2)
      g:SetLooping("REPEAT")
      l.blink = g
    end
  end
  local function wide(fs, s)
    local v = ask(fs.GetUnboundedStringWidth or fs.GetStringWidth, fs)
    return type(v) == "number" and v > 0 and v or #s * size * 0.55
  end
  local function put(p, x, y)
    if p.x == x and p.y == y then return end
    p.x, p.y = x, y
    p.fs:ClearAllPoints()
    p.fs:SetPoint("LEFT", box, "LEFT", x, y)
  end
  local function drop(list) for i = #list, 1, -1 do local p = list[i] p.fs:Hide() l.free[#l.free + 1] = p.fs list[i] = nil end end
  local function cursor(x) if l.cur and l.curX ~= x then l.curX = x l.cur:ClearAllPoints() l.cur:SetPoint("LEFT", box, "LEFT", x, 3 - math.floor(size / 2)) end end
  local function stand(k)                                   -- 0 = as it was, 1 = as it is
    local high, e = l:GetHeight() or size + 9, 1 - (1 - k) ^ 3
    for _, p in ipairs(l.old) do put(p, p.x, high * e) end
    for _, p in ipairs(l.now) do put(p, p.from and p.from + (p.to - p.from) * e or p.to, p.new and high * (e - 1) or 0) end
    cursor((l.endFrom or l.endAt) + (l.endAt - (l.endFrom or l.endAt)) * e)
  end
  local function done()
    l:SetScript("OnUpdate", nil)
    l.t = nil
    drop(l.old)
    for _, p in ipairs(l.now) do p.new, p.from = nil, nil end
    l.endFrom = nil
    stand(1)
  end
  local function room() local v = ask(l.GetWidth, l) return type(v) == "number" and v > 1 and v - (l.cur and size * 0.55 + 3 or 0) or nil end
  --- Where every piece stands, and what has no room cut: the piece at the edge ends in "...", the ones after it go.
  local function lay(list)
    local x, most, gap = 0, room(), size * G.LINE.space
    for i, p in ipairs(list) do
      p.to = x + p.before * gap
      p.fs:SetText(p.s)
      local w = wide(p.fs, p.s)
      if most and p.to + w > most then
        local s = p.s
        while s ~= "" and p.to + wide(p.fs, s .. "...") > most do
          s = s:gsub("[%z\1-\127\194-\244][\128-\191]*$", "")
          p.fs:SetText(s .. "...")
        end
        local bare = s == "" and i > 1                     -- (not even one letter: it ends before this piece)
        x = bare and p.to - p.before * gap or p.to + wide(p.fs, s .. "...")
        for j = #list, bare and i or i + 1, -1 do list[j].fs:Hide() l.free[#l.free + 1] = list[j].fs list[j] = nil end
        l.cut = true
        break
      end
      x = p.to + w + p.after * gap
    end
    l.endAt = x + 2
  end
  --- Say this from now on. Answers whether it is something else than before. `still` = just there, without the roll.
  function l:Say(words, still)
    local list, key = pieces(words, o.name or "ink"), {}
    for i, p in ipairs(list) do key[i] = (" "):rep(p.before) .. p.s .. (" "):rep(p.after) end
    local said = table.concat(key):gsub("^ +", ""):gsub(" +$", "")
    for i, p in ipairs(list) do key[i] = p.ink .. ":" .. key[i] end
    key = table.concat(key, "\1")
    if key == self.key then return false end
    if self.t then done() end
    local was = self.now
    local same, first = #was == #list and #list > 0, self.key == nil
    self.key, self.said, self.words, self.cut, self.now = key, said, words, nil, list
    self.endFrom = self.endAt
    for i, p in ipairs(list) do
      local w = same and was[i] or nil
      if w and w.s == p.s and w.ink == p.ink then
        p.fs, p.x, p.y, p.from = w.fs, w.x, w.y, w.x
      else
        p.fs = table.remove(self.free) or G.Text(box, size, p.ink, { how = "LEFT", night = o.night })
        G.Wear(p.fs, "ink", p.ink, nil, o.night)
        p.new = true
        p.fs:Show()
        if w then self.old[#self.old + 1] = w end
      end
    end
    if not same then for _, w in ipairs(was) do self.old[#self.old + 1] = w end end
    lay(list)
    if still or first or not self:IsVisible() then done() return true end
    self.t = 0
    stand(0)
    self:SetScript("OnUpdate", function(_, elapsed)
      self.t = self.t + elapsed
      if self.t >= G.LINE.secs then done() else stand(self.t / G.LINE.secs) end
    end)
    return true
  end
  --- Measured again: other letters, another width.
  function l:Again()
    if not self.key then return end
    local words = self.words
    drop(self.old) drop(self.now)
    self.key = nil
    self:Say(words, true)
  end
  T.Letters.OnChange(function() l:Again() end)
  l:SetScript("OnSizeChanged", function(_, w) 
    w = math.floor((w or 0) + 0.5)
    if w == l.wide then return end
    l.wide = w
    local most = room()
    if l.cut or l.endAt and most and l.endAt - 2 > most then l:Again() end      -- (what fits goes on rolling: a key beside it grew)
  end)
  l:SetScript("OnShow", function()
    if l.blink then l.blink:Play() end
    l:Again()
    if not l.asked and C_Timer and C_Timer.After then l.asked = true C_Timer.After(0.6, function() l:Again() end) end      -- (a font file may come late: measured once more)
  end)
  l:SetScript("OnHide", function() if l.t then done() end end)
  if l.blink then l.blink:Play() end
  return l
end

--- A thin round rim and the ground in it: what stands on another ground of nearly the same colour.
function G.Pane(f, name, radius, o)
  o = o or {}
  if o.rim ~= false then f.rim = G.Wear(G.Rounded(f, "BACKGROUND", radius, 0, 0), "ground", o.rim or "line", o.rimA, o.night) end
  f.ground = G.Wear(G.Rounded(f, "BACKGROUND", radius, o.rim ~= false and 1 or 0, 1), "ground", name or "card", o.a, o.night)
  return f.ground
end

local KEYS = { fill = { "fill", "onFill" }, card = { "sunken", "ink" }, quiet = { false, "accent" } }
G.fits = G.fits or setmetatable({}, { __mode = "k" })        -- the keys as wide as their word: other letters, another width
T.Letters.OnChange(function() for b in pairs(G.fits) do b:Room() end end)
function G.Key(parent, o)
  local b = CreateFrame("Button", nil, parent)
  local k = KEYS[o.kind or "card"]
  b:SetSize(o.w or 80, o.h or 28)
  b.ground = G.Rounded(b, "BACKGROUND", o.r or G.RADIUS.key)
  b.wash = G.Wear(G.Rounded(b, "ARTWORK", o.r or G.RADIUS.key), "ground", "ink", 0.12, o.night)
  b.wash:Hide()
  b.word = G.Text(b, o.size or 13, "ink", { how = "CENTER", night = o.night })
  b.word:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.tip = o.tip
  function b:Say(word)
    if self.said == word then return end
    self.said = word
    self.word:SetText(word)
    if o.fit then G.fits[self] = o.w or 0 self:Room() end
  end
  function b:Room() self:SetWidth(math.max(o.w or 0, math.ceil((ask(self.word.GetStringWidth, self.word) or 0) + 24))) end
  function b:Kind(kind)                                     -- another kind from now on (the one that is picked)
    k = KEYS[kind]
    if k[1] then G.Wear(self.ground, "ground", k[1], o.a, o.night) self.ground:Show() else self.ground:Hide() end
    G.Wear(self.word, "ink", k[2], nil, o.night)
  end
  b:Kind(o.kind or "card")
  b:Say(o.word or "")
  b:SetScript("OnEnter", function(self)
    self.wash:Fit() self.wash:Show()
    if self.tip and GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
      GameTooltip:AddLine(self.tip[1])
      if self.tip[2] then GameTooltip:AddLine(self.tip[2], 0.7, 0.7, 0.7, true) end   -- art
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function(self) self.wash:Hide() if self.tip and GameTooltip then GameTooltip:Hide() end end)
  if o.fn then b:SetScript("OnClick", o.fn) end
  return b
end

--- A sign drawn in lines: "x", "max", "window", "-".
local SIGN = {
  x = { { -4, 4, 4, -4 }, { -4, -4, 4, 4 } },
  max = { { -4, 4, 4, 4 }, { 4, 4, 4, -4 }, { 4, -4, -4, -4 }, { -4, -4, -4, 4 } },
  power = { { 0, 6, 0, 0.5 } },
  window = { { -4, 1, 1, 1 }, { 1, 1, 1, -4 }, { 1, -4, -4, -4 }, { -4, -4, -4, 1 }, { -1, 4, 4, 4 }, { 4, 4, 4, -1 } },
}
for i = 0, 9 do                                              -- (the ring round it, open at the top)
  local a, b = math.rad(38 + i * 28.4), math.rad(38 + (i + 1) * 28.4)
  SIGN.power[i + 2] = { math.sin(a) * 5.2, math.cos(a) * 5.2, math.sin(b) * 5.2, math.cos(b) * 5.2 }
end
function G.Sign(parent, sign, fn, tip, night)
  local b = G.Key(parent, { w = 24, h = 24, r = 12, kind = "card", fn = fn, tip = tip, night = night })
  b.lines = {}
  function b:Sign(s)
    if self.sign == s then return end
    self.sign = s
    for i, p in ipairs(SIGN[s]) do
      local l = self.lines[i]
      if not l then
        l = self:CreateLine(nil, "OVERLAY")
        l:SetTexture(G.WHITE) l:SetThickness(1.5)
        self.lines[i] = G.Wear(l, "tint", "ink", nil, night)
      end
      l:SetStartPoint("CENTER", self, p[1], p[2]) l:SetEndPoint("CENTER", self, p[3], p[4]) l:Show()
    end
    for i = #SIGN[s] + 1, #self.lines do self.lines[i]:Hide() end
  end
  b:Sign(sign)
  return b
end

-- A WINDOW ----------------------------------------------------------------------------------------------------------------
--- Its frame: `head` (the top line, what you drag), `title`, `body` (everything under it), `x`, `big` (when it can be), `grip`.
function G.Window(o)
  local f = CreateFrame("Frame", o.name, UIParent)
  f:Hide()
  f:SetSize(o.w, o.h)
  f:SetScale(G.Base())
  f:SetFrameStrata(o.strata or "HIGH")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  G.Pane(f, o.ground or "ground", G.RADIUS.window, { rim = "line2", night = o.night })
  local h = CreateFrame("Frame", nil, f)
  f.head = h
  h:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0) h:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0) h:SetHeight(G.HEAD)
  h:EnableMouse(true)
  h:RegisterForDrag("LeftButton")
  function f:Keep()                                        -- where it stands now, handed to its addon
    local p, _, rp, x, y = self:GetPoint(1)
    if o.place and p then o.place({ p, rp or p, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5), math.floor(self:GetWidth() + 0.5), math.floor(self:GetHeight() + 0.5) }) end
  end
  local function drop(self)
    if not self.moving then return end
    self.moving = nil
    self:StopMovingOrSizing()
    if self.host then                                      -- (the client pins what was dragged to the SCREEN: back to its host, whole inside it)
      local l, t, hl, ht = self:GetLeft(), self:GetTop(), self.host:GetLeft(), self.host:GetTop()
      if l and t and hl and ht then self:Stand(l - hl, t - ht) end
    end
    self:Keep()
  end
  h:SetScript("OnDragStart", function() if not f.isMax then f.moving = true f:Front() f:StartMoving() end end)
  h:SetScript("OnDragStop", function() drop(f) end)
  h:SetScript("OnMouseUp", function(_, b)                   -- two quick clicks on the top line = the whole screen, and back
    if b ~= "LeftButton" or not o.max or f.moving then return end
    local now = ask(GetTime) or 0
    if f.tapped and now - f.tapped < 0.35 then f.tapped = nil f:Max(not f.isMax) else f.tapped = now end
  end)
  f.title = G.Text(h, 13, o.says and "gold" or "ink", { how = "LEFT", text = o.title or o.says and "BiS>" or nil, night = o.night })
  f.title:SetPoint("LEFT", h, "LEFT", 14, 0)
  f.x = G.Sign(h, "x", function() if o.close then o.close() else f:Hide() end end, { "Close" }, o.night)
  f.x:SetPoint("RIGHT", h, "RIGHT", -8, 0)
  if o.max then
    f.big = G.Sign(h, "max", function() f:Max(not f.isMax) end, { "The whole screen, and back" }, o.night)
    f.big:SetPoint("RIGHT", f.x, "LEFT", -6, 0)
  end
  if o.says then                                           -- (no mouse of its own: the top line is still what you drag the window by)
    f.line = G.Line(h, 13, { night = o.night })
    f.line:SetPoint("LEFT", f.title, "RIGHT", 6, 0)
    f.line:SetPoint("RIGHT", f.big or f.x, "LEFT", -10, 0)
    function f:Say(words, still) return self.line:Say(words, still) end
  end
  f.body = CreateFrame("Frame", nil, f)
  f.body:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -G.HEAD) f.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  --- Before the others. On the screen the client does it; in a host THE ORDER IS OURS (`host.stack`, last = in front): Raise() does not change the
  --- level a frame answers in the same breath (seen live, 25 Dec 2026), so nobody could ask who is in front.
  function f:Front()
    local s = self.host and self.host.stack
    if not s then return self:Raise() end
    if s[#s] ~= self then
      for i = #s, 1, -1 do if s[i] == self then table.remove(s, i) end end
      s[#s + 1] = self
    end
    local base = self.host:GetFrameLevel() or 1
    for i, w in ipairs(s) do if w:GetFrameLevel() ~= base + i * G.STEP then w:SetFrameLevel(base + i * G.STEP) end end
  end
  --- Inside its host: `x`, `y` from the host's top left, never over its edge.
  function f:Stand(x, y)
    local host = self.host
    local w, t = host:GetWidth() - self:GetWidth(), host:GetHeight() - self:GetHeight()
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT", host, "TOPLEFT", math.floor(math.max(0, math.min(x, w)) + 0.5), -math.floor(math.max(0, math.min(-y, t)) + 0.5))
  end
  --- Into another window (`at` = { x, y } from its top left, the first time), or on the screen again (nil).
  function f:Into(host, at)
    local s = self.host and self.host.stack
    for i = s and #s or 0, 1, -1 do if s[i] == self then table.remove(s, i) end end
    self.host, self.hostAt = host, at
    self:SetParent(host or UIParent)
    self:SetFrameStrata(host and host:GetFrameStrata() or o.strata or "HIGH")
    self:SetToplevel(not host)
    self:SetClampedToScreen(not host)
    if host then host.stack = host.stack or {} self:Front() end
    self:SetScale(host and 1 or o.scale and o.scale() or G.Base())
  end
  --- Its place: the one kept, else `o.at`; a host smaller than it was makes it smaller too, as far as it may.
  function f:Place(pos)
    local host = self.host
    local kept = type(pos) == "table" and type(pos[1]) == "string"
    local w = kept and tonumber(pos[5])
    local t = kept and tonumber(pos[6])
    if o.min then
      w, t = w and t and w or o.w, w and t or o.h
      if host then w, t = math.min(w, host:GetWidth()), math.min(t, host:GetHeight()) end
      self:SetSize(math.max(o.min[1], w), math.max(o.min[2], t))
    end
    if host then
      self:Stand(kept and tonumber(pos[3]) or self.hostAt and self.hostAt[1] or 0, kept and tonumber(pos[4]) or self.hostAt and self.hostAt[2] or 0)
    else
      self:ClearAllPoints()
      local a = o.at or { "CENTER", 0, 0 }
      if kept then self:SetPoint(pos[1], UIParent, pos[2] or pos[1], tonumber(pos[3]) or 0, tonumber(pos[4]) or 0)
      else self:SetPoint(a[1], UIParent, a[1], a[2], a[3]) end
    end
    self:Fit()
  end
  function f:Fit()
    self.rim:Fit() self.ground:Fit()
    if o.size then o.size(self:GetWidth(), self:GetHeight()) end
  end
  function f:Max(on)
    self.isMax = on and true or nil
    if self.big then self.big:Sign(on and "window" or "max") end
    if self.grip then self.grip:SetShown(not on) end
    o.max(on and true or false)
  end
  if o.min then
    f:SetResizable(true)
    if f.SetResizeBounds then f:SetResizeBounds(o.min[1], o.min[2]) end
    local g = CreateFrame("Button", nil, f)
    f.grip = g
    g:SetSize(18, 18) g:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
    g:SetFrameLevel((f:GetFrameLevel() or 1) + 20)
    for i = 1, 2 do
      local l = g:CreateLine(nil, "OVERLAY")
      l:SetTexture(G.WHITE) l:SetThickness(1.5)
      l:SetStartPoint("BOTTOMRIGHT", g, -4, 4 + i * 4 - 4 + 2) l:SetEndPoint("BOTTOMRIGHT", g, -4 - i * 4 + 4 - 2, 4)
      G.Wear(l, "tint", "dim", 0.8, o.night)
    end
    g:SetScript("OnMouseDown", function() f.moving = true f:StartSizing("BOTTOMRIGHT") end)
    g:SetScript("OnMouseUp", function() drop(f) f:Fit() end)
    f:SetScript("OnSizeChanged", function(self) if self.moving then self:Fit() end end)
  end
  G.Scaled(f, function() return not f.host and (o.scale and o.scale() or G.Base()) or nil end, function() f:Fit() end)
  f:SetScript("OnShow", function(self) self:SetScale(self.host and 1 or o.scale and o.scale() or G.Base()) G.Repaint() if o.show then o.show() end end)
  f:SetScript("OnHide", function(self) drop(self) if o.hide then o.hide() end end)
  return f
end

-- SLIDE TO POWER OFF (26 Dec 2026, Arn: "if i hold the side button itll bring the slide to shut down, which just is the /camp or /logout command") ----------
-- LOGGING OUT IS THE GAME'S OWN: Logout() is only done for its secure code, so the last thing here is a real press on one of its secure buttons that says /logout.
-- The button lies over the whole track (on the screen itself, never on the phone: a secure child would lock its parent in a fight). Pressed on the knob, pulled, let
-- go: that is ONE click for the client, and only when the knob is at the end does the button know what to do (PreClick). Let go before, or beside it: nothing.
-- Nothing of ours logs anybody out: no timer, no key. A fight, a click beside it, twenty idle seconds put it away.
G.SLIDE = { w = 232, h = 54, pad = 4, full = 0.94, give = 18, back = 0.22, idle = 20, word = "slide to power off", go = "let go", under = "Logs this character out" }
local SL = G.SLIDE

local function catcher()
  if G.slideCatch ~= nil then return G.slideCatch end
  local fine, c = pcall(CreateFrame, "Button", "BiSPowerSlide", UIParent, "SecureActionButtonTemplate")
  G.slideCatch = fine and c or false
  if not G.slideCatch then return false end
  c:RegisterForClicks("LeftButtonUp")
  c:SetAttribute("useOnKeyDown", false)                      -- (the letting go counts, whatever the player's own setting for keys is)
  c:SetFrameStrata("DIALOG")
  c:SetHitRectInsets(0, -3 * SL.give, -SL.give, -SL.give)      -- (a hand goes on past the end)
  c:SetScript("OnMouseDown", function(_, b) if b == "LeftButton" then G.SlideHold(true) end end)
  c:SetScript("OnMouseUp", function() G.SlideHold(false) end)
  c:SetScript("PreClick", function(self)
    if ask(InCombatLockdown) then return end
    local v = G.slide
    local go = v and v.at >= SL.full
    self:SetAttribute("type1", go and "macro" or nil)
    self:SetAttribute("macrotext1", go and (type(SLASH_LOGOUT1) == "string" and SLASH_LOGOUT1 or "/logout") or nil)
    self.went = go or nil
  end)
  c:SetScript("PostClick", function(self)
    if not ask(InCombatLockdown) then self:SetAttribute("type1", nil) self:SetAttribute("macrotext1", nil) end
    if not self.went then return end
    self.went = nil
    local done = G.slide and G.slide.done
    G.SlideAway()
    if done then done() end
  end)
  c:Hide()
  return c
end

--- The secure button over the track, where that is on the screen now.
local function lay(v)
  local c, t = G.slideCatch, v.track
  if ask(InCombatLockdown) then return end
  local k, us = ask(t.GetEffectiveScale, t) or 1, ask(UIParent.GetEffectiveScale, UIParent) or 1
  local l, b = ask(t.GetLeft, t), ask(t.GetBottom, t)
  if not (l and b) or v.l == l * k and v.b == b * k and v.k == k then return end
  v.l, v.b, v.k = l * k, b * k, k
  c:ClearAllPoints()
  c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l * k / us, b * k / us)
  c:SetSize(t:GetWidth() * k / us, t:GetHeight() * k / us)
end
local function mouse(v) return (ask(GetCursorPosition) or 0) / (v.k or 1) - (v.l or 0) / (v.k or 1) end

--- Pressed (only on the knob does it move) or let go.
function G.SlideHold(on)
  local v = G.slide
  if not v then return end
  v.idle = 0
  if not on then v.grab = nil return end
  local x = mouse(v) - SL.pad - v.at * v.way
  v.grab = x >= -6 and x <= v.knob:GetWidth() + 6 and x or nil
end
function G.SlidePaint(v)
  v.knob:SetPoint("LEFT", v.track, "LEFT", SL.pad + v.at * v.way, 0)
  local full = v.at >= SL.full
  if v.full ~= full then v.full = full v.word:SetText(full and SL.go or SL.word) end
  v.word:SetAlpha(full and 1 or math.max(0, 1 - v.at * 2.2) * (0.72 + 0.28 * math.sin((v.t or 0) * 3)))
end
local function tick(v, el)
  v.t, v.idle = (v.t or 0) + el, (v.idle or 0) + el
  if v.grab then
    v.at = math.max(0, math.min(1, (mouse(v) - SL.pad - v.grab) / v.way))
    v.idle = 0
  elseif v.at > 0 then v.at = math.max(0, v.at - el / SL.back) end
  if v.idle > SL.idle then return G.SlideAway() end
  lay(v)
  G.SlidePaint(v)
end

local function veil(over, o)
  local v = CreateFrame("Button", nil, over)
  v:SetAllPoints(over)
  v.bg = G.Rounded(v, "BACKGROUND", o.r or G.RADIUS.window)
  v.bg:SetColorTexture(0, 0, 0, 0.95)                        -- art (a screen going dark, in every look)
  v:SetScript("OnClick", function() G.SlideAway() end)
  local t = CreateFrame("Frame", nil, v)
  v.track = t
  t.ground = G.Rounded(t, "BACKGROUND", SL.h / 2 - 1)      -- (never quite half: its three bands do not lie on each other)
  t.ground:SetColorTexture(1, 1, 1, 0.16)                    -- art
  v.word = G.Text(t, 15, "ink", { how = "CENTER", night = true })
  v.word:SetPoint("CENTER", t, "CENTER", SL.h / 2 - 6, 0)
  v.under = G.Text(v, 12, "dim", { how = "CENTER", night = true, text = SL.under })
  v.under:SetPoint("TOP", t, "BOTTOM", 0, -10)
  local n = SL.h - 2 * SL.pad
  local k = G.Sign(t, "power", nil, nil, true)               -- (the knob is a picture: the secure button over it hears the hand)
  v.knob = k
  k:EnableMouse(false)
  k:SetSize(n, n)
  k.ground:Hide()
  k.disc = G.Rounded(k, "BACKGROUND", n / 2, 0, 1)
  k.disc:SetColorTexture(1, 1, 1, 0.96)                      -- art
  for i, p in ipairs(SIGN.power) do
    local l = k.lines[i]
    l:SetThickness(2.5)
    G.Wear(l, "tint", "red", nil, true)
    l:SetStartPoint("CENTER", k, p[1] * 1.7, p[2] * 1.7) l:SetEndPoint("CENTER", k, p[3] * 1.7, p[4] * 1.7)
  end
  v.stay = G.Sign(v, "x", function() G.SlideAway() end, nil, true)
  v.stay:SetSize(44, 44)
  v.stay.ground:Corner(21) v.stay.wash:Corner(21)
  v.stay:SetPoint("TOP", t, "BOTTOM", 0, -74)
  v.no = G.Text(v, 12, "ink", { how = "CENTER", night = true, text = "Cancel" })
  v.no:SetPoint("TOP", v.stay, "BOTTOM", 0, -6)
  v:SetScript("OnHide", function() G.SlideAway() end)
  v:SetScript("OnUpdate", tick)
  return v
end

--- Up over `over` (a phone, a laptop). false = not now.
function G.PowerSlide(over, o)
  o = o or {}
  if ask(InCombatLockdown) or not over:IsShown() then return false end
  local c = catcher()
  if not c then return false end
  G.SlideAway()
  local v = over.powerSlide or veil(over, o)
  over.powerSlide = v
  v:SetFrameLevel((over:GetFrameLevel() or 1) + (o.level or 400))
  v.track:SetFrameLevel(v:GetFrameLevel() + 1) v.knob:SetFrameLevel(v:GetFrameLevel() + 2) v.stay:SetFrameLevel(v:GetFrameLevel() + 1)
  local w = math.min(SL.w, over:GetWidth() - 36)
  v.track:SetSize(w, SL.h)
  v.track:ClearAllPoints()
  v.track:SetPoint("CENTER", over, "CENTER", 0, o.up or 60)
  v.knob:ClearAllPoints()
  v.way = w - 2 * SL.pad - v.knob:GetWidth()
  v.bg:Fit() v.track.ground:Fit() v.knob.disc:Fit() v.stay.ground:Fit()
  v.at, v.grab, v.t, v.idle, v.full, v.l, v.done, v.gone = 0, nil, 0, 0, nil, nil, o.done, o.gone
  G.slide = v
  v:Show()
  lay(v)
  G.SlidePaint(v)
  c:Show()
  return true
end
-- A fight puts it away. Heard from the first moment on and for good (8, 31 Dec 2026): the slide opens out of a timer, and a sign-up from a timer is answered with "blocked" while the gamepad's own screen is on.
G.slideEar = G.slideEar or CreateFrame("Frame")
pcall(G.slideEar.RegisterEvent, G.slideEar, "PLAYER_REGEN_DISABLED")
G.slideEar:SetScript("OnEvent", function() if G.slide then G.SlideAway() end end)
--- Put away; nobody is logged out by this.
function G.SlideAway()
  local v, c = G.slide, G.slideCatch
  if c and not ask(InCombatLockdown) then c:Hide() end
  if not v then return false end
  G.slide = nil
  v:Hide()
  if v.gone then v.gone() end
  return true
end
