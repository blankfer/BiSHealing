--[[
  BiSTheme / Letters.lua  --  THE LETTERS OF EVERY BiS APP (26 Dec 2026).

  Arn, after the terminal's own font: "is there a font that we can use for all our apps that are crispy like that can be read even if really small" -
  "i like B just because of the 0 slash can we put them all in game and let the people choose" - "dont know how we will get around how stuff will get
  cutoff" - "maybe some engine that checks for that , and i guess these fonts go in the library". So, once, here:

    L.FACES                       the fonts there are; each its file and how wide it runs (Arial Narrow = 1). L.Add(face) = one more
    L.Set(fs, size, flags, kin)   writes `fs` in the letters that are on, and again whenever they change. `size` = what the page was drawn for in ITS old
                                  letters (kin nil = the phone's Arial Narrow, "window" = the game's own font); a wider font is drawn a little smaller
    L.Fit(fs, room)               a line that still does not fit gets smaller by itself, a step at a time, never under L.LEAST (the phone does it for every
                                  line it paints). What nothing helps ends in dots, whole under the mouse
    L.Pick(key) / L.Now()         the player's choice (kept with the phone's look, `letters`; nil = L.FIRST where its file is here, else as it was)
    L.OnChange(fn)                told after a change: who measured something measures again
    L.lost                        [words] = true: lines that did not fit at the smallest size either (the probe deck reads it)

  A FONT FILE COMES IN LATE: the first SetFont with a file the client has not used answers false and draws nothing; half a second later it is there, but only
  for words IN SIGHT (PLAY #27). So one faint dot asks for it, and until it is there everything keeps the letters it has: never an empty line.
  No event, no OnUpdate; one timer while a font is being asked for.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local MINOR = 1
if (T.LETTERS_MINOR or 0) >= MINOR then return end
T.LETTERS_MINOR = MINOR

local L = T.Letters or {}
T.Letters = L
L.NARROW = "Fonts\\ARIALN.TTF"
L.GAME = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
L.FIRST = "atkinson"                                       -- (his pick)
L.LEAST = 8                                                -- never smaller by itself (ten dots of the screen on the phone)
L.EVERY, L.MOST = 0.5, 60                                  -- asking for a file: how often, how many times
L.KEEP = 10                                                -- up to this size a font is drawn as large as the old one: small words are what this is for
--- wide = how wide a line runs against Arial Narrow at the same size (measured, 14 dots); k = how much of the size it is drawn in. Sorted as shown.
L.FACES = L.FACES or {
  { key = "atkinson", name = "Atkinson", wide = 1.20, k = 0.92, about = "Made for reading small; the 0 has a slash" },
  { key = "slim", name = "Slim", wide = 1.10, k = 0.96, about = "Narrow and even" },
  { key = "inter", name = "Inter", wide = 1.28, k = 0.90, about = "Round and open" },
  { key = "mono", name = "Mono", wide = 1.54, k = 0.86, about = "Every letter as wide as the next: best on the laptop" },
  { key = "narrow", name = "Narrow", file = L.NARROW, wide = 1, k = 1, about = "As it was" },
}
L.WINDOW = 1.18                                            -- the game's own font runs this much wider than Arial Narrow: a window drawn for it has that room

L.worn, L.ears, L.lost = L.worn or setmetatable({}, { __mode = "k" }), L.ears or {}, L.lost or {}
L.here, L.asks = L.here or {}, L.asks or {}                -- [file] = true: the client has it
L.n = L.n or 1                                             -- grows with every change: whoever remembers a measured size remembers this too

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok and not (issecretvalue and issecretvalue(a)) then return a end
end
local function round(v) return math.floor(v + 0.5) end

function L.Face(key) for _, f in ipairs(L.FACES) do if f.key == key then return f end end end
--- One more font, or the file of one that stands in the list without (`file`): whoever carries the files says where they lie.
function L.Add(face)
  local f = L.Face(face.key)
  if f then for k, v in pairs(face) do f[k] = v end else L.FACES[#L.FACES + 1] = face f = face end
  L.Look()
  return f
end
--- The fonts a player can pick here: those that have a file.
function L.List()
  local out = {}
  for _, f in ipairs(L.FACES) do if f.file then out[#out + 1] = f end end
  return out
end

-- WHAT IS ON ----------------------------------------------------------------------------------------------------------------
local function store()
  local D = T.Deck
  if D and D.HOST and D.Store then return D.Store() end    -- (the phone's look is everybody's)
  return L.db
end
--- The font that is wanted: the player's, else the first one, else nil = every place its own old one.
function L.Now()
  local s = store()
  local f = L.Face(s and s.letters) if f and f.file then return f end
  f = L.Face(L.FIRST) if f and f.file then return f end
end
local function own(file) return type(file) == "string" and file:lower():find("^fonts\\") and true or false end      -- (the game's own are always there)
local function has(f) return not f.file or own(f.file) or L.here[f.file] or false end

--- The size `face` is drawn in where the page was drawn for `size`.
function L.Size(face, size, kin)
  if not face or face.k == 1 and kin ~= "window" then return size end
  if size <= L.KEEP then return size end
  local k = kin == "window" and math.min(1, face.k * L.WINDOW) or face.k
  return math.max(L.KEEP, round(size * k))
end
--- How much wider a line of the phone runs in the letters that are on: who guesses a width by counting letters asks.
function L.Wider() local f = L.face return f and f.wide * f.k or 1 end

local function write(fs, w)
  local face = w.slim and L.Face("narrow") or w.face and L.Face(w.face) or L.face
  if face and not has(face) then face = L.face end
  local file = face and face.file or w.kin == "window" and L.GAME or L.NARROW
  local px = math.max(1, L.Size(face, w.size, w.kin) - (w.less or 0))
  w.px = px
  local ok = fs:SetFont(file, px, w.flags)
  if ok == false and file ~= L.NARROW then                 -- (refused: a line without a font would throw at its first word)
    L.fell = (L.fell or 0) + 1
    fs:SetFont(L.NARROW, math.max(1, w.size - (w.less or 0)), w.flags)
  end
  return ok
end
--- `one` = this line in a font of its own (the list shows each name in its letters).
function L.Set(fs, size, flags, kin, one)
  local w = L.worn[fs]
  if not w then w = {} L.worn[fs] = w end
  w.size, w.flags, w.kin, w.face, w.less, w.key, w.slim = size, flags or "", kin, one, nil, nil, nil
  fs.less = nil
  return write(fs, w)
end

-- IT MUST FIT ---------------------------------------------------------------------------------------------------------------
local function over(fs, room)
  if fs.wraps then return ask(fs.IsTruncated, fs) == true end
  local v = ask(fs.GetUnboundedStringWidth or fs.GetStringWidth, fs)
  if type(v) ~= "number" then return false end
  return room > 1 and v > room + 0.5
end
--- Smaller till it fits; the same words in the same room (`about` = how high it is) = nothing is measured again.
--- true = it stands whole. A line that may end in dots (`fs.dots`: somebody's own words in a list) is left alone.
function L.Fit(fs, room, about)
  local w = L.worn[fs]
  local said = fs.said
  if not w or fs.dots or type(said) ~= "string" or said == "" then return true end
  room = room or ask(fs.GetWidth, fs) or 0
  if w.key == said and w.about == about and w.room == room and w.n == L.n then return w.whole end
  if w.less or w.slim then w.less, w.slim, fs.less = nil, nil, nil write(fs, w) end
  local least, out = math.min(L.LEAST, w.px), over(fs, room)
  local function smaller()
    while out and w.px > least do
      w.less = (w.less or 0) + 1
      write(fs, w)
      out = over(fs, room)
    end
  end
  smaller()
  if out and (w.face and L.Face(w.face) or L.face or {}).file ~= L.NARROW then      -- (the smallest is still too wide, "Nebbinator" in Mono: this one line in the narrow letters)
    w.slim, w.less = true, nil
    write(fs, w)
    out = over(fs, room)
    smaller()
  end
  fs.less = w.less
  if out then L.lost[said] = true end
  w.key, w.about, w.room, w.n, w.whole = said, about, room, L.n, not out
  return not out
end

-- A CHANGE ------------------------------------------------------------------------------------------------------------------
function L.OnChange(fn) L.ears[#L.ears + 1] = fn end
local function change()
  L.n = L.n + 1
  for k in pairs(L.lost) do L.lost[k] = nil end
  for fs, w in pairs(L.worn) do w.less, w.key, w.slim, fs.less = nil, nil, nil, nil write(fs, w) end
  local r = T.DECK_L
  if r then r.WIDER = L.Wider() end
  for _, fn in ipairs(L.ears) do pcall(fn) end
end
--- Ask the client for a font file, till it is there.
function L.Need(f)
  if not f or has(f) then return true end
  if not (UIParent and UIParent.CreateFontString) then return false end
  local a = L.asks[f.file]
  if not a then a = { n = 0 } L.asks[f.file] = a end
  if a.on or a.n >= L.MOST then return false end
  local fs = a.fs
  if not fs then
    fs = UIParent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(L.NARROW, 12, "")
    fs:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    fs:SetAlpha(0.01)                                      -- (in sight, nearly: a hidden one never gets its file)
    fs:SetText(".")
    a.fs = fs
  end
  a.n = a.n + 1
  ask(fs.SetFont, fs, f.file, 12, "")
  local got = ask(fs.GetFont, fs)
  if type(got) == "string" and got:lower():gsub("/", "\\") == f.file:lower():gsub("/", "\\") then
    L.here[f.file], a.on = true, nil
    fs:Hide()
    if L.Now() == f then L.Look() else change() end        -- (another one than the one that is on: its name in the list changes over)
    return true
  end
  if C_Timer and C_Timer.After then
    a.on = true
    C_Timer.After(L.EVERY, function() a.on = nil L.Need(f) end)
  end
  return false
end
--- The choice may have changed (a look was picked, the saves came in). Answers whether the letters did.
function L.Look()
  local f = L.Now()
  if f and not has(f) then
    if L.ready then local a = L.asks[f.file] if a and a.n >= L.MOST then a.n = 0 end L.Need(f) end
    if not has(f) then return false end
  end
  if f == L.face then return false end
  L.face = f
  change()
  return true
end
function L.Pick(key)
  local s = store()
  if not s or not L.Face(key) then return false end
  s.letters = key
  L.Look()
  return true
end

-- the saves are there at the login, and so is the screen
if not L.ev and CreateFrame then
  L.ev = CreateFrame("Frame")
  L.ev:RegisterEvent("PLAYER_LOGIN")
  L.ev:SetScript("OnEvent", function() L.ready = true L.Look() end)
end
if IsLoggedIn and IsLoggedIn() then L.ready = true L.Look() end
