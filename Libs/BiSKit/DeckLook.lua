--[[
  BiSTheme / DeckLook.lua  --  WHAT THE PHONE WEARS (23 Dec 2026, BiS> OS step 1: the body and the themes).

  Arn, 23 Dec: "make the phone feel more like a phone like with an actual screen" - "What if we do each design as a theme with
  different colors ... And all with a light dark auto theme". His picks: the body and the themes first, Quiet in purple, the shape
  as now (9:16). The sketch: https://claude.ai/artifact/3neEPkTMfHz8h4vawBSFfD

  A page says WHAT a thing is; the look says how it is drawn and where it stands. A look is four small tables, all of them here:
    hex     its colours, by the same names as always (a name it lacks = the family's own colour). NEVER written into T.hex:
            every addon reads that one, and a light phone would turn their words dark on black.
    faces   the ground of each kind of piece: { colour, alpha }, false = no ground
    r       the corner of each kind of piece
    slots   where the parts stand: handed to T.DeckLayout (nil = as it always was)
  Nobody asks "is this Glass?" outside this file. This file knows no frame.

  Glass, Cards and Quiet come dark and light; auto follows the PC's clock. The looks from before (Dark, Night drive, Light, High
  contrast) are drawn as they always were, and Dark stays the one you get until you pick.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local MINOR = 6                        -- 6 (25 Dec): the same wallpaper in other colours; 4 (24 Dec): K.Readable also upwards; 3 (23 Dec): the look "Wallpaper"
if (T.DECKLOOK_MINOR or 0) >= MINOR then return end
T.DECKLOOK_MINOR = MINOR

local K = {}
T.DeckLook = K
K.DAY = { 7, 19 }                                          -- auto: light from this hour until that one

-- a name a look does not have is one of its others (rgb in Deck.lua follows these)
K.ALIAS = { fill = "gold", onFill = "ink", tabOn = "accentSoft", onShade = "ink", onShade2 = "ink2", onShadeAccent = "accent" }

-- the body: the black round the screen, its thin light rim, the camera, the key at its side
K.BODY = { edge = 8, rim = 1, screen = 30, key = { w = 3, h = 52, y = 104, hit = 14 }, hex = { rim = "57506b", edge = "020203", pill = "000000" } }

--- a conversation (BiS Tools' Messages; Arn, 23 Dec: "like how Apple used to be blue chat and green chat bubbles"): what you wrote,
--- blue to somebody with the phone, green to everybody else; what they wrote on the look's own ground
K.CHAT = { blue = "0a6fe0", green = "1f7a37" }

local QUALITY = { uncommon = "16692a", rare = "1b5cab", epic = "7b3fd4", onShade = "ffffff", onShade2 = "e2e2e8", onShadeAccent = "ffffff" }
local function lit(t) for k, v in pairs(QUALITY) do if not t[k] then t[k] = v end end return t end

-- every one of the three: the choice that counts and the switch that is on are filled, the pressed button is a solid one
local function shape(o)
  o.solid, o.body = true, true
  return o
end

local GLASS = shape{
  slots = { body = true, pad = 14, row = 32, title = 30, letter = 11, kick = "under", big = 40, bigTop = true, tabs = 34 },
  r = { less = 12, plus = 12, side = 12, piece = 8, card = 16, app = 10, hero = 16, box = 12, big = 14, key = 10, tab = 14, tabbar = 17, find = 12, seg = 10, chip = 8, group = 18, settile = 10, text = 16, stepcard = 16, icon = 10, cardbtn = 9, head = 20, ring = 24, window = 20 },
  faces = { row = false, tab = false, tabbar = { "sunken", 1 }, big = { "fill", 1 }, key = { "card", 1 }, find = { "card", 1 }, gear = false, out = { "card", 1 }, step = { "card", 1 },
    switch = { "card", 1 }, preset = { "card", 1 }, nudge = { "card", 1 }, more = { "card", 1 }, morecards = { "card", 1 }, seg = { "sunken", 1 } },
  group = true, line = true,                               -- (rows stand together in one box, a hairline between them)
}
local CARDS = shape{
  slots = { body = true, pad = 14, row = 32, title = 30, letter = 11, big = 44, tabs = 38 },
  r = { less = 12, plus = 12, side = 12, piece = 10, card = 20, app = 12, hero = 22, box = 14, big = 18, key = 14, tab = 15, tabbar = 19, find = 12, seg = 12, chip = 9, group = 18, settile = 12, text = 18, stepcard = 20, icon = 12, cardbtn = 10, head = 22, ring = 26, window = 22 },
  faces = { row = false, tab = false, tabbar = { "card", 1 }, big = { "fill", 1 }, key = { "sunken", 1 }, hero = { "accentSoft", 1 }, card = { "accentSoft", 1 }, find = { "card", 1 }, gear = false,
    out = { "sunken", 1 }, step = { "card", 1 }, switch = { "card", 1 }, preset = { "sunken", 1 }, nudge = { "sunken", 1 }, more = { "sunken", 1 }, morecards = { "sunken", 1 }, cardbtn = { "ground", 0.6 } },
}
local QUIET = shape{
  slots = { body = true, pad = 18, row = 28, title = 30, letter = 11, big = 38, tabs = 28, homeTitle = true },
  r = { piece = 4, card = 6, app = 4, hero = 4, box = 4, big = 8, key = 6, tab = 4, tabbar = 4, find = 12, seg = 6, chip = 4, group = 6, settile = 4, text = 4, stepcard = 6, icon = 4, cardbtn = 4, head = 12, ring = 14, window = 12 },
  faces = { row = false, tab = false, tabbar = false, app = false, box = false, hero = false, text = false, settile = false, big = { "fill", 1 }, key = { "card", 1 }, find = { "card", 1 }, gear = false,
    out = { "card", 1 }, step = false, switch = false, preset = { "card", 1 }, nudge = { "card", 1 }, more = { "card", 1 }, morecards = { "card", 1 }, seg = { "card", 1 } },
  under = true,                                            -- (no ground under the tab that is open: a line under its word)
  bare = true,                                             -- (rows that share a card stand apart, without a box)
}

-- THE WALLPAPER (Arn, 23 Dec: "the lock screen looks so good that when I open the phone it feels a little underwhelming"; picked "the painting
-- turns to glass" and colours that follow it). Glass's shapes; its grounds are a pane of white over the picture (DeckWall.lua lays it behind them).
local function copy(t, with) local o = {} for k, v in pairs(t) do o[k] = v end for k, v in pairs(with) do o[k] = v end return o end
local WALL = copy(GLASS, { wall = true,
  -- a ground that would be this colour is the pane instead: how much of it by night, by day (what lies OVER something stays solid)
  pane = { card = { 0.13, 0.62 }, sunken = { 0.09, 0.4 }, accentSoft = { 0.13, 0.62 }, tabOn = { 0.3, 0.9 }, ground = { 0.14, 0.75 } } })

K.THEMES = {
  -- THE THEMES OF 22 NOV ("Let's make Ryan gosling mode a mode you have to turn on theme , I like the clean style that you did
  -- first , we like dark mode other people can change the theme"). Dark = the family's own colours, the default. A theme may have
  -- a `sky`: bands behind the head of the home screen, top to bottom (never behind a list).
  { key = "dark", name = "Dark", short = "Purple", hex = {} },
  { key = "drive", name = "Night drive", short = "Night", hex = { ground = "0b0814", card = "140e22", sunken = "211836", line = "33224f", line2 = "4a2f6b", ink = "f4ecfa", ink2 = "d6c8e6", dim = "a294b8",
      accent = "ff85c0", accentSoft = "3d1a44", warn = "ff9d7d" },
    sky = { "0b0814", "120b20", "1a1033", "241238", "2e1445", "3a1553", "6a2060", "a8446a" } },
  { key = "light", name = "Light", day = true, hex = { ground = "f6f4fa", card = "ffffff", sunken = "ebe7f3", line = "d8d0e8", line2 = "bdb1d6", ink = "191527", ink2 = "453d5e", dim = "5f5775",
      accent = "7a2fc4", accentSoft = "e6d6f8", good = "0b6b6d", green = "1f7a3d", gold = "765800", warn = "96305c", red = "b3261e",
      uncommon = "1a7a2e", rare = "1b63b5", epic = "7b3fd4", onShade = "ffffff", onShade2 = "e6e0f0", onShadeAccent = "dcc2ff" } },
  { key = "contrast", name = "High contrast", short = "Contrast", hex = { ground = "000000", card = "0d0d0d", sunken = "1c1c1c", line = "8a8a8a", line2 = "b4b4b4", ink = "ffffff", ink2 = "ffffff", dim = "e2e2e2",
      accent = "d3b0ff", accentSoft = "3a2a55", good = "5ff0e8", gold = "ffe14d", warn = "ffa6c6" } },
  -- THE THREE OF 23 DEC: `hex` = dark, `light` = light, `shape` = the rest of the look
  { key = "glass", name = "Glass", shape = GLASS, about = "Black or soft grey, blue, rows in boxes",
    hex = { ground = "000000", card = "1c1c1e", sunken = "2c2c2e", line = "38383a", line2 = "5a5a5e", ink = "ffffff", ink2 = "d1d1d6", dim = "a0a0a8", accent = "4aa3ff", fill = "0a6fe0", onFill = "ffffff",
      accentSoft = "1c1c1e", tabOn = "5a5a5f", good = "30d158", green = "30d158", gold = "ffd60a", warn = "ff9f0a", red = "ff6961", pill = "0f0f12" },
    light = lit{ ground = "f2f2f7", card = "ffffff", sunken = "e5e5ea", line = "dcdce1", line2 = "b4b4bb", ink = "000000", ink2 = "3a3a3f", dim = "606068", accent = "0062cc", fill = "0068d6", onFill = "ffffff",
      accentSoft = "ffffff", tabOn = "ffffff", good = "18752f", green = "18752f", gold = "7d5000", warn = "a03c00", red = "c0221a" } },
  { key = "cards", name = "Cards", shape = CARDS, about = "Green, big soft cards, large buttons",
    hex = { ground = "0b0f0c", card = "18201a", sunken = "222c25", line = "2c382f", line2 = "4a5c4f", ink = "e2ebe2", ink2 = "c2cfc4", dim = "9aa99e", accent = "83dba0", fill = "83dba0", onFill = "00391b",
      accentSoft = "143d26", tabOn = "1f5535", good = "83dba0", green = "83dba0", gold = "efc94f", warn = "f7a86c", red = "ff9c90" },
    light = lit{ ground = "f5fbf4", card = "e8f0e7", sunken = "dde8dd", line = "cddacd", line2 = "9fb2a1", ink = "171d18", ink2 = "3c4a3f", dim = "4f5c52", accent = "1a6b3c", fill = "1a6b3c", onFill = "ffffff",
      accentSoft = "c3efcd", tabOn = "aee5bd", good = "1a6b3c", green = "1a6b3c", gold = "6b5000", warn = "933c06", red = "b3261e" } },
  { key = "quiet", name = "Quiet", shape = QUIET, about = "Graphite and purple, no boxes",
    hex = { ground = "1f1f1f", card = "2e2e2e", sunken = "383838", line = "454545", line2 = "666666", ink = "ffffff", ink2 = "d6d6d6", dim = "b4b4b4", accent = "a9adf8", fill = "4f52b2", onFill = "ffffff",
      accentSoft = "2e2e2e", tabOn = "454545", good = "6bc267", green = "6bc267", gold = "f7c948", warn = "f5a65b", red = "f4959b", uncommon = "6bc267", rare = "7db8f5", epic = "c9a0ff" },
    light = lit{ ground = "fafafa", card = "ededed", sunken = "e4e4e4", line = "dddddd", line2 = "b0b0b0", ink = "242424", ink2 = "424242", dim = "5c5c5c", accent = "4f52b2", fill = "5b5fc7", onFill = "ffffff",
      accentSoft = "ededed", tabOn = "d8d8d8", good = "0e700e", green = "0e700e", gold = "765200", warn = "963a00", red = "b10e1c" } },
  -- (its colours are worked out from the wallpaper's three: K.WallHex; these two are the ones without a wallpaper, filled in below)
  { key = "wall", name = "Wallpaper", shape = WALL, about = "Your wallpaper behind it, as soft glass" },
}
K.MODES = { "light", "dark", "auto" }

--- Is it day? `hour` = the PC's clock, 0-23 (nil = not told: night).
function K.Day(hour) return type(hour) == "number" and hour >= K.DAY[1] and hour < K.DAY[2] or false end

local function part(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
local function light(r, g, b) return 0.2126 * part(r) + 0.7152 * part(g) + 0.0722 * part(b) end
local function split(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end
local function join(r, g, b) return ("%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)) end
--- `k` of the way from one colour to another.
function K.Mix(a, b, k)
  local r, g, bl = split(a)
  local r2, g2, b2 = split(b)
  return join(r + (r2 - r) * k, g + (g2 - g) * k, bl + (b2 - bl) * k)
end
--- How well one colour is read on another (WCAG: 4.5 = small words).
function K.Contrast(a, b)
  local x, y = light(split(a)) + 0.05, light(split(b)) + 0.05
  return x > y and x / y or y / x
end
--- The same colour, lighter (or darker) until it can be read on every one of `on`.
local function clear(hex, to, on, least)
  for k = 0, 20 do
    local h, fine = K.Mix(hex, to, k / 20), true
    for _, o in ipairs(on) do if K.Contrast(h, o) < least then fine = false end end
    if fine then return h end
  end
  return to
end
K.WALL = { "1d1440", "50367a", "ffb25c" }                    -- (no wallpaper yet)
--- A whole look's colours from a wallpaper's three: { deep, mid, hot }.
function K.WallHex(c, day)
  local deep, mid, hot = c[1], c[2], c[3]
  local W, B = "ffffff", "000000"
  if day then
    local h = lit{ ground = K.Mix(mid, W, 0.88), card = W, sunken = K.Mix(mid, W, 0.8), line = K.Mix(mid, W, 0.7), line2 = K.Mix(mid, W, 0.45), ink = K.Mix(deep, B, 0.55), onFill = W, accentSoft = W, tabOn = W, pane = W }
    local on = { h.ground, h.sunken, h.card }
    h.ink2, h.dim, h.accent = clear(K.Mix(deep, mid, 0.3), B, on, 5.5), clear(K.Mix(mid, deep, 0.3), B, on, 4.6), clear(K.Mix(mid, hot, 0.25), B, on, 4.6)
    h.fill = h.accent
    for k, v in pairs({ good = "18752f", green = "18752f", gold = "7d5000", warn = "a03c00", red = "c0221a", uncommon = QUALITY.uncommon, rare = QUALITY.rare, epic = QUALITY.epic }) do h[k] = clear(v, B, on, 4.6) end
    return h
  end
  local h = { ground = K.Mix(deep, B, 0.25), card = K.Mix(deep, mid, 0.25), sunken = K.Mix(deep, mid, 0.45), line = K.Mix(mid, W, 0.12), line2 = K.Mix(mid, W, 0.35), ink = W, tabOn = K.Mix(deep, mid, 0.75), fill = hot, onFill = "2b1405", pane = W }
  h.accentSoft = h.card
  -- (the picture's brightest spot under the pane is about this bright: what is read there is read everywhere)
  local on = { h.ground, h.card, h.sunken, K.Mix("6a4a3a", W, 0.13) }
  h.ink2, h.dim, h.accent = clear(K.Mix(mid, W, 0.84), W, on, 4.6), clear(K.Mix(mid, W, 0.7), W, on, 4.6), clear(hot, W, on, 4.6)
  for k, v in pairs({ good = "7fe8df", green = "8ff0a8", gold = "ffd76a", warn = "ffb38a", red = "ffa199", uncommon = "8fe89a", rare = "9fd0ff", epic = "dcb8ff" }) do h[k] = clear(v, W, on, 4.6) end
  return h
end
for _, t in ipairs(K.THEMES) do if t.key == "wall" then t.hex, t.light = K.WallHex(K.WALL), K.WallHex(K.WALL, true) end end

local made = {}
--- The look for a key: its colours for day or night, `strong` = the words and lines as clear as they get. The same table each time.
function K.Resolve(key, day, strong)
  local th
  for _, t in ipairs(K.THEMES) do if t.key == key then th = t end end
  th = th or K.THEMES[1]
  if not th.shape then return th end
  day = day and true or false
  local w = th.shape.wall and K.wall                        -- (DeckWall.lua: the wallpaper that is on, { key, c })
  local id = th.key .. (w and "=" .. (w.id or w.key) or "") .. (day and ":day" or ":night") .. (strong and ":strong" or "")
  if made[id] then return made[id] end
  local hex = {}
  for k, v in pairs(w and K.WallHex(w.c, day) or day and th.light or th.hex) do hex[k] = v end
  if strong then
    hex.ground, hex.ink = day and "ffffff" or "000000", day and "000000" or "ffffff"
    hex.ink2, hex.dim, hex.line, hex.line2 = hex.ink, hex.ink, hex.ink, hex.ink
  end
  made[id] = { key = th.key, name = th.name, hex = hex, day = day, strong = strong or nil, shape = th.shape, slots = th.shape.slots }
  return made[id]
end

--- A colour somebody else picked (a class's), made dark enough to be read on `hex` by day: 4.5 to 1 at least.
K.WALL_LIT = K.Mix("6a4a3a", "ffffff", 0.13)                -- (the picture's brightest spot under a pane is about this bright)
--- `up` = on a dark ground: made lighter, to 3:1 (a name in its class's colour: a shaman's blue was lost on the wallpaper, 24 Dec 2026).
function K.Readable(r, g, b, hex, up)
  if up then
    local on = light(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255) + 0.05
    for _ = 1, 40 do
      if (light(r, g, b) + 0.05) / on >= 3 then break end
      r, g, b = r + (1 - r) * 0.06, g + (1 - g) * 0.06, b + (1 - b) * 0.06
    end
    return r, g, b
  end
  local on = light(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255) + 0.05
  for _ = 1, 40 do
    if on / (light(r, g, b) + 0.05) >= 4.5 then break end
    r, g, b = r * 0.93, g * 0.93, b * 0.93
  end
  return r, g, b
end
