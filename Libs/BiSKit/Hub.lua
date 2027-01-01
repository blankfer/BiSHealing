--[[
  BiSTheme / Hub.lua  --  WHERE AN ADDON AND A DEVICE MEET (1 Jan 2027).

  Arn: "i want to get to the point where we build a new app like the gamba addon and the phone app will look just as good because of how we label
  the addons that we make, so almost no or nothing that we would ever have to touch the bis os ourselves" - "the bis os and shell broadcast their
  design language and the new addons listen ... and vice versa gamba tell the other addons hey this is what i have i want you to put it here" -
  "and they merge and meet in the middle to design it".

  THE ADDON says what each thing IS and where it wants it. THE DEVICE (the phone, Shell) says which kinds it can draw and how much room it has.
  Hub.Meet lays the page out between the two: what does not fit on top goes down into the list, a kind the device does not know comes as a plain
  line, a word too long for its key takes its short form. Nobody names anybody: who loads first does not matter.

  AN ADDON, all of it (no colours, no sizes, no pictures, no phone):
    local me = BiSTheme.Hub.Tell{
      owner = "BiSGamba", key = "gamba", name = "Gamba", icon = "Ga", about = "one line", order = 40,
      now = fn -> { ask = "turn" | "invite" | "here" | "debt" | nil, id = which one (NOT NOW holds for it only), words, tone,
                    facts, next = DEED, more = { DEED } },                       -- what goes on this second: the card, and the page with `now = true`
      pages = { { key, name = "Table", now = true, title, under, words, facts, next, more, things, empty }, ... },     -- each a value or a fn
      settings = fn -> { { name = "The round", things = { ... } }, ... },
      window = DEED,                                                            -- its own big window
    }
    me:Changed()                                                                 -- something is different: whoever shows it paints again

  A DEED  { word = "Call the 3 missing", short = "Call 3", why = "what it does, one line", fn, off = true (not now: its word says why),
            looks = true (only shows something), go = a page's key (go there after) }
  A FACT  { word = "Seats", value = VALUE, tone }
  A VALUE "words" | 7 | { gold = 420 } | { change = -420 } (with its sign and its colour) | { secs = 90 }
  TONES   good bad wait (something is asked of you) you quiet
  THINGS in a list: { is = ...
    "person"  name, class = "MAGE", you, place = 3, note, value, tone, won / lost
    "debt"    from, to, gold, you = "owe" | "get" | nil, note
    "choice"  word, what, choices = { { value, "Word" }, ... }, get = fn, set = fn(value)
    "switch"  word, what, get = fn -> bool, set = fn(bool)
    "step"    word, what, get = fn -> VALUE, set = fn(-1 | 1)
    "picks"   word, what, chosen = { ITEM }, rest = { ITEM }, most = 6, place = fn(key, n) (stand at n; from the rest = put in), take = fn(key) (out)
              ITEM = { key, name, icon | item = id | spell = id }          -- an order you make by hand: squares on top, the rest in a drawer
    "deed"    word, what, key = DEED
    "head"    word, value
    "line"    word, note, value, tone }
  and for any of them: key = DEED (its button), opens = fn -> a page (a press goes there; the way back is the device's own).

  A DEVICE:
    BiSTheme.Hub.Listen{ key = "phone", kinds = { person = true, ... }, room = { word = 16, facts = 4, more = 3, name = 12, what = 60 }, off = can it show a key
      that is off?, take = fn(app), changed = fn(app) }

  WHEN A PAGE COMES OUT WRONG: it is never repaired in the addon. Arn: "we dont fix them, we train the tools and plumbing" - the kind, the middle or
  the device is, and every addon is better for it.
  A NEW KIND: here, in the devices that can draw it, and nowhere else. A device from before shows it as a line.
  Pure Lua, no frames. Newest minor wins; who told and who listens is kept across copies.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
if (T.HUB_MINOR or 0) >= 1 then return end
T.HUB_MINOR = 1

local Hub = T.Hub or {}
T.Hub = Hub
Hub.apps, Hub.order, Hub.devices = Hub.apps or {}, Hub.order or {}, Hub.devices or {}
Hub.ERRORS = 3                                            -- so many, and that question is not asked again
Hub.ROOM = { word = 16, facts = 4, more = 3, name = 12, what = 60 }
Hub.ASK = { turn = 9, invite = 8, here = 5, debt = 4 }     -- how much it wants to be seen, for every device
Hub.KINDS = { person = true, debt = true, choice = true, switch = true, step = true, picks = true, deed = true, head = true, line = true }

local function id(a) return a.owner .. ":" .. a.key end
local function hidden(v) return v ~= nil and issecretvalue and issecretvalue(v) or false end

--- Ask an app something. A plain value is its own answer. An error is its own addon's: said once, and after three that question rests.
function Hub.Ask(app, what, f, ...)
  if type(f) ~= "function" then if hidden(f) then return nil end return f end
  app.wrong = app.wrong or {}
  if (app.wrong[what] or 0) >= Hub.ERRORS then return nil end
  local ok, a, b = pcall(f, ...)
  if ok then if hidden(a) then a = nil end if hidden(b) then b = nil end return a, b end
  app.wrong[what] = (app.wrong[what] or 0) + 1
  if app.wrong[what] == 1 then
    app.said = tostring(app.owner) .. " (" .. what .. "): " .. tostring(a)
    if geterrorhandler then geterrorhandler()(app.said) end
  end
  return nil
end

-- VALUES ----------------------------------------------------------------------------------------------------------------------
local function commas(n)
  local s = tostring(math.floor(math.abs(n) + 0.5))
  while true do local t, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") s = t if k == 0 then break end end
  return s
end
--- A value as words, and its tone when it has one of its own.
function Hub.Say(v)
  if v == nil or hidden(v) then return nil end
  if type(v) ~= "table" then return tostring(v) end
  if v.gold then return (v.gold < 0 and "-" or "") .. commas(v.gold) .. "g", v.gold == 0 and "quiet" or "gold" end
  if v.change then return (v.change > 0 and "+" or v.change < 0 and "-" or "") .. commas(v.change) .. "g", v.change > 0 and "good" or v.change < 0 and "bad" or "quiet" end
  if v.secs then
    local s = math.max(0, math.ceil(v.secs))
    return s < 60 and s .. "s" or s < 3600 and ("%d:%02d"):format(math.floor(s / 60), s % 60) or ("%dh %dm"):format(math.floor(s / 3600), math.floor(s % 3600 / 60)), "wait"
  end
  return nil
end
-- OURS, AND ANYBODY'S: the same labels. Whoever is not in this list brings no colours, pictures or links, on no device.
Hub.OURS = Hub.OURS or {}
for _, o in ipairs({ "BiSTools", "BiSHealing", "BiSMemories", "BiSGuild", "BiSGamba", "Nebbinator", "BiSShell", "BiSGuides", "BiSDeck", "BiSProbe", "BiSTheme" }) do Hub.OURS[o] = true end
function Hub.Ours(owner) return Hub.OURS[owner] or false end
function Hub.Clean(v, most)
  if type(v) ~= "string" then return v end
  return (v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|[TAHhtnK].-|[tah]", ""):gsub("[|%c]", " "):sub(1, most or 60))
end
--- The longest way to say it that fits: itself, its short form, without the little words, cut.
function Hub.Fit(d, most)
  local w = tostring(d.word or "")
  if #w <= most then return w end
  if d.short and #d.short <= most then return d.short end
  local s = (" " .. w .. " "):gsub(" [Tt]he ", " "):gsub(" [Aa]n? ", " "):gsub("^ +", ""):gsub(" +$", "")
  if #s <= most then return s end
  s = s:sub(1, most)
  return (s:match("^(.+) %S*$")) or s
end
--- A heading somebody wrote in capitals, as a sentence: whether headings are in capitals is the device's to say.
function Hub.Heading(s)
  s = tostring(s or "")
  if #s > 3 and s == s:upper() and s:find("%u%u") then return s:sub(1, 1) .. s:sub(2):lower() end
  return s
end
local BESIDE = { switch = true, step = true, deed = true }     -- (a device that gives these two lines says how many letters that is: room.beside)
--- A line under something: whole, or its first sentence, or cut at a word. The device shows the rest where it shows more (`why`).
function Hub.Under(s, most)
  if type(s) ~= "string" or #s <= most then return s end
  local one = s:match("^(.-[%.%?!])%s")
  if one and #one <= most + 1 then return (one:gsub("%.$", "")) end
  one = (one or s):gsub("%.$", "")
  if #one <= most then return one end
  return (one:sub(1, most - 3):match("^(.+) %S*$") or one:sub(1, most - 3)) .. "..."
end
local function deed(d, dev)
  if type(d) ~= "table" or not d.word then return nil end
  local able = not d.off and type(d.fn) == "function"
  if not able and not dev.off then return nil end
  return { word = Hub.Fit(d, dev.room.word), why = d.why, fn = able and d.fn or nil, off = not able or nil, looks = d.looks, go = d.go }
end

-- THE MIDDLE ------------------------------------------------------------------------------------------------------------------
--- What a thing says to somebody who does not know its kind: the same words, nothing to look at.
function Hub.Plain(t)
  if t.is == "person" then
    return { is = "line", word = (t.place and t.place .. ". " or "") .. tostring(t.name), note = t.note or t.won and "won" or t.lost and "lost" or nil, value = t.value, tone = t.tone, key = t.key, opens = t.opens }
  elseif t.is == "debt" then
    return { is = "line", word = Hub.Owes(t), note = t.note, value = { gold = t.gold }, tone = t.you == "owe" and "bad" or t.you == "get" and "good" or nil, key = t.key, opens = t.opens }
  end
  local v = t.value
  if t.is == "picks" then
    local names = {}
    for i, x in ipairs(t.chosen or {}) do names[i] = tostring(x.name) end
    v = #names > 0 and table.concat(names, ", ") or "none"
  end
  if v == nil and type(t.get) == "function" then
    v = t.get()
    for _, c in ipairs(t.choices or {}) do if c[1] == v then v = c[2] end end
    if type(v) == "boolean" then v = v and "on" or "off" end
  end
  return { is = "line", word = tostring(t.word or t.name or ""), note = t.note or t.what, value = v, tone = t.tone, key = t.key, opens = t.opens }
end
function Hub.Owes(t)
  if t.you == "owe" then return "You owe " .. tostring(t.to) end
  if t.you == "get" then return tostring(t.from) .. " owes you" end
  return tostring(t.from) .. " owes " .. tostring(t.to)
end

--- A page of an app laid out for a device: { title, under, words, tone, wait, facts, next, more, things, empty }. Everything asked once.
--- `page` = one of its pages, or one a thing opened.
function Hub.Meet(dev, app, page)
  local room, out = dev.room, { facts = {}, more = {}, things = {} }
  local function ask(k) return Hub.Ask(app, (page.key or "page") .. "." .. k, page[k]) end
  local now = page.now and Hub.Now(app) or {}
  out.title, out.under = ask("title") or app.name, ask("under")
  local w, tone = ask("words")
  out.words, out.tone = w or now.words, tone or now.tone
  local top = {}                                           -- what had no room on top: first in the list
  for _, f in ipairs(ask("facts") or now.facts or {}) do
    if #out.facts < room.facts then
      local say, own = Hub.Say(f.value)
      out.facts[#out.facts + 1] = { word = f.word, value = say or "-", tone = say and say ~= "-" and (f.tone or own) or "quiet", key = f.key }
    else top[#top + 1] = { is = "line", word = f.word, value = f.value, tone = f.tone } end
  end
  local nx = ask("next") or now.next
  out.next = deed(nx, dev)
  if nx and nx.word and (nx.off or not nx.fn) then out.wait = nx.word end     -- nothing to press: its word says what is waited for
  local function put(t)
    local kind = t.is
    if not (Hub.KINDS[kind] and dev.kinds[kind]) then
      local ok, p = pcall(Hub.Plain, t)
      t = ok and p or { is = "line", word = tostring(t.word or t.name or "") }
    end
    local o = {}
    for k, v in pairs(t) do o[k] = v end
    o.key = t.key and deed(t.key, dev) or nil
    if t.is == "deed" and not o.key then return end
    for _, k in ipairs({ "what", "note" }) do
      if type(o[k]) == "string" then local s = Hub.Under(o[k], BESIDE[o.is] and room.beside or room.what) if s ~= o[k] then o.why, o[k] = o[k], s end end
    end
    if t.is == "head" then o.word = Hub.Heading(t.word) end
    o.say, o.own = Hub.Say(t.value)
    if t.is == "debt" then o.say = Hub.Say({ gold = t.gold or 0 }) end
    out.things[#out.things + 1] = o
  end
  for _, t in ipairs(top) do put(t) end
  local more = {}
  for i, d in ipairs(ask("more") or now.more or {}) do more[i] = d end
  if page.now and type(app.window) == "table" then         -- its own window: last, the first to give way
    more[#more + 1] = { word = app.window.word, short = app.window.short, why = app.window.why, fn = app.window.fn, looks = true }
  end
  for _, d in ipairs(more) do
    if #out.more < room.more then out.more[#out.more + 1] = deed(d, dev)
    elseif not d.off then put({ is = "deed", word = d.word, what = d.why, key = d }) end
  end
  for _, t in ipairs(ask("things") or {}) do if type(t) == "table" then put(t) end end
  if #out.things == 0 then out.empty = ask("empty") end
  if not Hub.Ours(app.owner) then
    for _, k in ipairs({ "title", "under", "words", "wait", "empty" }) do out[k] = Hub.Clean(out[k], k == "empty" and 400 or 60) end
    for _, l in ipairs({ out.facts, out.things, out.more }) do
      for _, t in ipairs(l) do for k, v in pairs(t) do if type(v) == "string" and k ~= "is" then t[k] = Hub.Clean(v, k == "what" and 120 or 60) end end t.icon = nil end
    end
  end
  return out
end
--- Its settings as one list of things, each group under its heading.
function Hub.Sets(dev, app)
  return Hub.Meet(dev, app, { key = "settings", things = function()
    local out = {}
    for _, g in ipairs(Hub.Settings(app)) do
      out[#out + 1] = { is = "head", word = g.name }
      for _, t in ipairs(g.things or {}) do out[#out + 1] = t end
    end
    return out
  end }).things
end

-- ROWS ------------------------------------------------------------------------------------------------------------------------
-- What the phone and the laptop draw alike: { text, sub, right, ink, tint, pic, coords, mark, act, side, sw, less, more, seg, head, tip }. What a page looks
-- like there is the device's own; a device of another kind (a terminal) reads the things themselves.
--   o = { caps = headings and keys in capitals, pic = fn(class) -> picture, coords, go = fn(page's key), open = fn(page) }
Hub.INK = { good = "good", bad = "warn", wait = "gold", you = "accent", quiet = "ink2", gold = "gold" }
local INK = Hub.INK
local function Cap(s) s = tostring(s or "") return s:sub(1, 1):upper() .. s:sub(2):lower() end
Hub.Cap = Cap
--- A deed as a button, or nil when it cannot be pressed.
function Hub.Key(d, o)
  if not d or not d.fn then return nil end
  return { word = o.caps and d.word:upper() or d.word, tip = d.why, peek = d.looks, fn = function() d.fn() if d.go and o.go then o.go(d.go) end end }
end
function Hub.Rows(app, things, o)
  local function caps(s) s = tostring(s or "") return o.caps and s:upper() or s end
  local ROW = {}
  function ROW.person(t)
    local pic, co
    if not t.place and o.pic then pic, co = o.pic(t.class) end
    local cls = t.class and Cap(t.class)
    local note = t.note or t.won and "won" or t.lost and "lost" or t.you and not t.place and "you" or nil
    return { text = t.you and t.place and "You" or t.name, pic = pic, coords = co, mark = not pic and t.place and tostring(t.place) or nil, sub = cls and note and cls .. ", " .. note or note or cls,
      tint = t.won and "good" or t.lost and "warn" or t.you and t.place and "accent" or not t.place and t.class or nil, right = t.say, ink = INK[t.tone or t.own] or "ink2" }
  end
  function ROW.debt(t) return { text = Hub.Owes(t), sub = t.note, right = t.say, ink = t.you == "owe" and "warn" or t.you == "get" and "good" or "ink2" } end
  function ROW.head(t) return { head = true, text = caps(t.word), right = t.say or "" } end
  function ROW.line(t) return { text = tostring(t.word or ""), sub = t.note, right = t.say, ink = INK[t.tone or t.own] or "ink2" } end
  function ROW.deed(t) return { text = t.word, sub = t.what, flush = true, whole = true } end
  function ROW.switch(t)
    local is = t.get() and true or false
    return { text = t.word, sub = t.what, flush = true, whole = true, sw = is, right = is and "ON" or "OFF", ink = is and "good" or "dim", act = { word = "switch", chip = true, peek = true, fn = function() t.set(not is) end } }
  end
  function ROW.step(t)
    return { text = t.word, sub = t.what, flush = true, whole = true, right = Hub.Say(t.get()) or "-", ink = "gold", less = { word = "-", peek = true, fn = function() t.set(-1) end }, more = { word = "+", peek = true, fn = function() t.set(1) end } }
  end
  function ROW.choice(t)
    local names, is, v = {}, nil, t.get()
    for i, c in ipairs(t.choices) do names[i] = c[2] if c[1] == v then is = i end end
    return { text = t.word, sub = t.what, flush = true, card = t.word, seg = { values = names, at = is, pick = function(i) t.set(t.choices[i][1]) end } }
  end
  --- AN ORDER MADE BY HAND: what is in stands numbered (a press takes it out, UP moves it), the rest under it. (No drag yet.)
  local function picks(t, out)
    local function pic(x)
      if x.icon then return x.icon end
      if x.item and C_Item and C_Item.GetItemIconByID then return Hub.Ask(app, "item", C_Item.GetItemIconByID, x.item) end
      if x.spell and C_Spell and C_Spell.GetSpellTexture then return Hub.Ask(app, "spell", C_Spell.GetSpellTexture, x.spell) end
    end
    out[#out + 1] = { head = true, text = caps(t.word), right = t.most and #t.chosen .. " of " .. t.most or tostring(#t.chosen) }
    for i, x in ipairs(t.chosen) do
      out[#out + 1] = { text = x.name, pic = pic(x), mark = not pic(x) and tostring(i) or nil, right = pic(x) and tostring(i) or nil, tip = "Press: out of the list", act = { word = "take out", peek = true, fn = function() t.take(x.key) end },
        side = i > 1 and { word = caps("Up"), peek = true, fn = function() t.place(x.key, i - 1) end } or nil }
    end
    if #t.rest > 0 then out[#out + 1] = { head = true, text = caps("Not in it"), right = "" } end
    local full = t.most and #t.chosen >= t.most
    for _, x in ipairs(t.rest) do
      out[#out + 1] = { text = x.name, pic = pic(x), mark = not pic(x) and "+" or nil, tint = full and "dim" or nil, act = not full and { word = "put in", peek = true, fn = function() t.place(x.key, #t.chosen + 1) end } or nil }
    end
  end
  local out = {}
  for _, t in ipairs(things) do
    local ok, r
    if t.is == "picks" then ok, r = pcall(picks, t, out) else ok, r = pcall(ROW[t.is] or ROW.line, t) end
    if not ok then Hub.Ask(app, "a " .. tostring(t.is), function() error(r, 0) end)
    elseif t.is ~= "picks" then
      local open = t.opens and { word = "open", peek = true, fn = function() local p = Hub.Ask(app, "opens", t.opens) if type(p) == "table" then p.key = p.key or "opened" o.open(p) end end }
      local key = Hub.Key(t.key, o)
      r.tip = r.tip or t.why
      if open then r.act, r.side = open, key elseif key then r.act, r.verb = key, key.word end
      out[#out + 1] = r
    end
  end
  return out
end
function Hub.Now(app) local n = Hub.Ask(app, "now", app.now) return type(n) == "table" and n or {} end
--- Its pages. None given = one: what stands right in the app (things, facts, empty, under), with its `now`.
function Hub.Pages(app)
  local p = Hub.Ask(app, "pages", app.pages)
  if type(p) == "table" and #p > 0 then return p end
  return { { key = "only", name = app.name, now = true, under = app.under, facts = app.facts, things = app.things, empty = app.empty } }
end
function Hub.Settings(app) local p = Hub.Ask(app, "settings", app.settings) return type(p) == "table" and p or {} end

-- TELL AND LISTEN -------------------------------------------------------------------------------------------------------------
local function meet(dev, app)
  if dev.met[id(app)] == app then return end
  dev.met[id(app)] = app
  local ok, why = pcall(dev.take, app)
  if not ok and geterrorhandler then geterrorhandler()(tostring(dev.key) .. ": " .. tostring(why)) end
end
--- An addon: this is what I have. Telling again under the same owner and key takes the place of what was said before.
function Hub.Tell(app)
  if type(app) ~= "table" or type(app.owner) ~= "string" or type(app.key) ~= "string" or type(app.name) ~= "string" then return nil, "owner, key and name" end
  if not Hub.apps[id(app)] then Hub.order[#Hub.order + 1] = id(app) end
  Hub.apps[id(app)] = app
  for _, d in pairs(Hub.devices) do meet(d, app) end
  return { app = app, Changed = function() for _, d in pairs(Hub.devices) do if d.changed then pcall(d.changed, app) end end end }
end
--- A device: this is what I can show. It meets everybody who told already, and everybody who will.
function Hub.Listen(dev)
  if type(dev) ~= "table" or type(dev.key) ~= "string" or type(dev.take) ~= "function" then return nil, "key and take" end
  dev.kinds, dev.met = dev.kinds or {}, {}
  dev.kinds.line = true
  local room = {}
  for k, v in pairs(Hub.ROOM) do room[k] = dev.room and dev.room[k] or v end
  room.beside = dev.room and dev.room.beside               -- (seen 1 Jan 2027: it was left behind here, and the phone kept cutting at `what`)
  dev.room = room
  Hub.devices[dev.key] = dev
  for _, k in ipairs(Hub.order) do meet(dev, Hub.apps[k]) end
  return dev
end
