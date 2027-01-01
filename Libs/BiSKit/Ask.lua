--[[
  BiSTheme / Ask.lua  --  WHAT CAN BE ASKED: ONE REGISTER FOR EVERY ADDON, AND AUTOFILL FROM IT (30 Dec 2026).

  Arn: "lets turn the search bar to anythining we can ask ... build an engine to learn auto and then we put into the other addons" - "also auto fill
  like names and commands". Studied first: 138 typed sentences, 39 answered rightly; some 500 things already carry their own name and words and no
  line could reach them (_wt/tablet/pages/ask-anything.md). So nobody writes sentences here: whoever HAS something hands it in as it describes itself.

    Ask.Sign{ owner = "BiSGamba", order = 40, list = fn -> entries }        -- again = instead of the last. An entry:
        key, name            what it is called; `key` never changes (what was learned hangs on it)
        about                a few words under it; a function: asked when it is shown ("Rivals, it is on")
        also = { "words" }   other names it REALLY has (a command's alias): never a guess at what somebody might say
        takes                nil, "player", "item", "place", "onoff", "choice" (with values = { names }), or any kind handed in
        run = fn(value) -> { text, back = fn }     nil = whoever owns the line answers it (Shell's talk)
        care                 "free" / "press": Enter on the whole line is that press. "ask", or none with a `run`: not from a line.
                             "never" is thrown away here: it cannot be reached by any word
    Ask.Kind("player", { owner =, values = fn -> { { name, sub, on = false (not there now), order } } })      -- several may know the same kind
    Ask.Kind("place", { owner =, find = fn(words) -> the same })                  -- too many to list: asked with the words
    Ask.Fill(typed, max) -> { { text, sub, line, more, at, to, e, value } }       -- `more`: the line wants something behind it; at, to: the letters that fit
    Ask.Read(line) -> entry, value        only a WHOLE name with a whole value behind it: nothing is guessed
    Ask.Do(line) -> nil (nobody's) / { text, back, ink }
    Ask.Took(entry, value, n)             chosen from the list 1, done 2: what you use stands higher; it halves every 14 days
    Ask.store = fn -> table               the host's saved table, for that. Names stay on this computer
    Ask.Old() / Ask.Rest()                something changed / nobody types: thrown away

  ONE ANSWER FOR EVERY ADDON (minor 2; Arn: "saving for one addon saves for all addons"): "keep" = may what happens be written down to be searched, "pull" = may
  the data of other addons be read. Whoever has a saved table lends it, the answer stands in all of them and the newest counts, so nobody is asked twice.
    Ask.Hold("BiSGamba", fn -> saved table, changed = fn(what, yes))              Ask.Said("keep") -> true / false / nil = never asked        Ask.Say("keep", true)

  PICKING ONLY FILLS THE LINE. Nothing runs by itself, nothing is kept while nobody types (Rest); the index is built at the first letter, people are
  read once for KEEP seconds. In a fight there is nothing (the painters ask, and Do refuses).
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local MINOR = 6
if (T.ASK_MINOR or 0) >= MINOR then return end
T.ASK_MINOR = MINOR
T.Ask = T.Ask or { by = {}, kinds = {} }
local Q = T.Ask
Q.KEEP, Q.HALF, Q.ENTRIES, Q.PEOPLE, Q.FIRST = 30, 14, 200, 100, "used"      -- s, days, how many are remembered; who stands first ("used" / "near")
local CARE = { free = true, press = true }

local function call(fn, ...)
  if type(fn) ~= "function" then return fn end
  local ok, a, b = pcall(fn, ...)
  if ok then return a, b end
  if geterrorhandler then pcall(geterrorhandler(), a) end
end
local function ask(fn, ...) if type(fn) ~= "function" then return nil end local ok, a = pcall(fn, ...) if ok then return a end end
local function plain(v) if v ~= nil and issecretvalue and issecretvalue(v) then return nil end return v end
local function G(name) return rawget(_G, name) end
local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function now() return GetTime and GetTime() or 0 end
local function day() return math.floor((G("time") and ask(G("time")) or 0) / 86400) end
function Q.Fight() return ask(G("InCombatLockdown")) == true end

------------------------------------------------------------------------------------------------------------------- who has what --
function Q.Sign(o)
  if type(o) ~= "table" or type(o.owner) ~= "string" or (type(o.list) ~= "function" and type(o.list) ~= "table") then return nil, "owner and list" end
  Q.by[o.owner] = o
  Q.Old()
  return true
end
function Q.Kind(name, o)
  if type(name) ~= "string" or type(o) ~= "table" or type(o.owner) ~= "string" or not (o.values or o.find) then return nil, "name, owner and values" end
  Q.kinds[name] = Q.kinds[name] or {}
  Q.kinds[name][o.owner] = o
  Q.Old()
  return true
end
function Q.Old() Q.index, Q.lists = nil, nil end
Q.Rest = Q.Old

--- Everything there is, once: { e, low, owner, order }. Two of one name get their owner before it, or neither could be told apart in a line.
function Q.Index()
  if Q.index then return Q.index end
  local out, names = {}, {}
  local owners = {}
  for o in pairs(Q.by) do owners[#owners + 1] = o end
  table.sort(owners, function(a, b) local x, y = Q.by[a].order or 50, Q.by[b].order or 50 if x ~= y then return x < y end return a < b end)
  for _, o in ipairs(owners) do
    local list = call(Q.by[o].list)
    for _, e in ipairs(type(list) == "table" and list or {}) do
      local name = type(e) == "table" and type(e.key) == "string" and plain(e.name)
      name = type(name) == "string" and trim(name) or ""
      local twin = names[name:lower()]                       -- (two know the same thing by the same key: the first of them)
      for _, x in ipairs(twin or {}) do if x.e.key == e.key then name = "" end end
      if name ~= "" and e.care ~= "never" then
        local x = { e = e, name = name, low = name:lower(), id = o .. ":" .. e.key, by = o, quiet = e.quiet or nil, order = #out + 1, of = type(e.of) == "string" and e.of or nil }
        out[#out + 1] = x
        names[x.low] = names[x.low] or {}
        table.insert(names[x.low], x)
      end
    end
  end
  for _, same in pairs(names) do
    if #same > 1 then for _, x in ipairs(same) do if x.of then x.name = x.of .. " " .. x.name:sub(1, 1):lower() .. x.name:sub(2) x.low = x.name:lower() end end end
  end
  Q.index = out
  return out
end

------------------------------------------------------------------------------------------------------------------------- values --
local ONOFF = { { "on" }, { "off" } }
--- What can stand behind an entry, those with `words` in them.
local function values(x, words)
  local kind = x.e.takes
  if kind == "onoff" then return ONOFF end
  if kind == "choice" then
    local out = {}
    for i, v in ipairs(call(x.e.values) or {}) do out[i] = { tostring(v) } end
    return out
  end
  Q.lists = Q.lists or {}
  local kept = Q.lists[kind]
  local out
  if kept and now() - kept.at < Q.KEEP and now() >= kept.at then out = kept
  else
    out = { at = now() }
    local had = {}
    local owners = {}
    for o, k in pairs(Q.kinds[kind] or {}) do if k.values then owners[#owners + 1] = o end end
    table.sort(owners, function(a, b) local p, q = Q.kinds[kind][a].order or 50, Q.kinds[kind][b].order or 50 if p ~= q then return p < q end return a < b end)
    for _, o in ipairs(owners) do
      for _, v in ipairs(call(Q.kinds[kind][o].values) or {}) do
        local name = plain(v[1])
        if type(name) == "string" and name ~= "" and not had[name:lower()] then
          had[name:lower()] = true
          out[#out + 1] = v
        end
      end
    end
    Q.lists[kind] = out
  end
  if words == "" then return out end
  local found
  for _, k in pairs(Q.kinds[kind] or {}) do
    if k.find then
      if not found then found = {} for i, v in ipairs(out) do found[i] = v found[v[1]:lower()] = true end end
      for _, v in ipairs(call(k.find, words) or {}) do
        local name = plain(v[1])
        if type(name) == "string" and name ~= "" and not found[name:lower()] then found[name:lower()] = true found[#found + 1] = v end
      end
    end
  end
  return found or out
end
--- Where these letters begin a word of the name: 1 = the name itself, more = a later word, nil = nowhere (never inside a word).
local function begins(low, words)
  if words == "" then return 1 end
  if low:sub(1, #words) == words then return 1 end
  local from = 1
  while true do
    local at = low:find(words, from, true)
    if not at then return nil end
    if low:sub(at - 1, at - 1):find("[%s%-:]") then return at end
    from = at + 1
  end
end

------------------------------------------------------------------------------------------------------------------------ learned --
local function book()
  local s = type(Q.store) == "function" and call(Q.store)
  if type(s) ~= "table" then Q.own = Q.own or {} s = Q.own end
  s.did, s.who = s.did or {}, s.who or {}
  return s
end
local function score(t, id)
  local u = id and t[id]
  if type(u) ~= "table" then return 0 end
  return (tonumber(u[1]) or 0) * 0.5 ^ (math.max(0, day() - (tonumber(u[2]) or 0)) / Q.HALF)
end
local function add(t, id, n, most)
  local all, least, low = 0, nil, nil
  t[id] = { math.min(99, score(t, id) + n), day() }
  for k in pairs(t) do
    all = all + 1
    local s = k ~= id and score(t, k)
    if s and (not low or s < low) then least, low = k, s end
  end
  if all > most and least then t[least] = nil end
end
function Q.Took(x, value, n)
  local b = book()
  if x and x.id then add(b.did, x.id, n or 1, Q.ENTRIES) end
  if x and value and x.e.takes == "player" then add(b.who, value:lower(), n or 1, Q.PEOPLE) end
end
function Q.Forget() local b = book() b.did, b.who = {}, {} end

------------------------------------------------------------------------------------------------ a sentence: which one is meant --
--[[ Arn, 30 Dec 2026: "how do i show riptide on the frames, how can i make this bigger, how do i mark a rival. engine not individaul saved questions".
  NO SENTENCE IS KNOWN HERE. A thing is found by the words it already carries: its name, `also`, where it stands (`of`, `page`), what it says it does (`about`, `tip`), its choices
  (`values`), and what stands in it right now (`things` = fn -> names, "Riptide"). `words` = more words for it, only searched, never
  offered as a name; `quiet` = found by a sentence, not offered letter by letter. A word that many have says little, a word that one has says nearly all. One letter wrong is
  forgiven when nobody has the word as it was typed. Not found = nil, and whoever asked says so.
    Ask.Seek(line, max) -> { { x = entry, s = how sure 0 .. 1.3 }, ... }, info = { missed = words nobody has, off / on = what was asked for, amount, owner, this }
  An entry may have: `go` = fn, opens the place where it stands; `now` = fn -> what it is set to, in words; `amount = true` = a number that goes up and down; `sw` = fn -> true / false.
  An owner may have `title` ("the healing frames"), `called` = words people call the whole of it (they pick WHICH addon, never which setting), `root` = how its frames' names begin, `go` = opens its settings. ]]
local function set(s) local t = {} for w in s:gmatch("%S+") do t[w] = true end return t end
-- the small words of English: they name nothing
Q.SMALL = set("a an the to of on in at for from by with and or but is are am was were be been do does did done how what where which who when why can could would should will i me my mine you your we us our they them their it its this that these those there here so too very just please want need like make makes made get gets got let lets set change turn put way have has had im id ive no if then than as up out into over any all some more still keep always never while going go see use about also one thing things app apps setting settings option options button buttons open close opens help pls plz really showing gone wrong bad ugly whats whos wheres whens hows whys")
Q.OFF, Q.ON = set("off stop disable hide remove without dont mute"), set("show enable start")
Q.THIS = set("this it that these")
-- does it ask to change something, or how that is done ... or for a fact? (A fact is no switch: only a page may answer it, and only a sure one.)
Q.WANTS = set("how change set make show hide turn enable disable stop start remove mute setting settings option options add put reset pick choose")
Q.FACT = set("whats whos wheres whens hows whys who whose what when which why is are am was were did does do has have")
Q.COUNT = set("many much long often far")
Q.FIELD = { name = 1, also = 0.85, words = 0.85, things = 0.9, page = 0.6, about = 0.55, tip = 0.55, values = 0.5 }
Q.SURE = 0.5
Q.TIPS = 2                  -- so many words of its explanation, when none of the words it is called by was said
function Q.Stem(w)
  if #w > 4 and w:sub(-3) == "ies" then w = w:sub(1, -4) .. "y"
  else
    for _, e in ipairs({ "ings", "ing", "est", "ers", "er", "ed", "es", "ly", "s" }) do
      if #w - #e >= 3 and w:sub(-#e) == e and not (e == "s" and w:sub(-2) == "ss") then w = w:sub(1, -#e - 1) break end
    end
  end
  if #w > 3 and w:find("([bdfgmnprt])%1$") then w = w:sub(1, -2) end
  if #w > 3 and w:sub(-1) == "e" then w = w:sub(1, -2) end
  if #w > 3 and w:sub(-1) == "y" then w = w:sub(1, -2) .. "i" end
  return w
end
local function wordsOf(s) local out = {} for w in tostring(s or ""):lower():gsub("['`]", ""):gsub("\226\128\153", ""):gmatch("[%w\128-\255]+") do out[#out + 1] = w end return out end
local function flatOf(v)
  v = call(v)
  if type(v) == "table" then local t = {} for i, x in ipairs(v) do t[i] = tostring(plain(type(x) == "table" and (x[2] or x[1]) or x) or "") end return table.concat(t, " ") end
  return type(plain(v)) == "string" and v or ""
end
--[[ PLAIN WORDS, OR EXPLAINED (Arn, 30 Dec 2026: "lets use plain words as much as possible and if not we in the plumbing we describe what each term means so the finder can find"): what the terms of this game mean, said once for every addon.
  "hot" typed finds "Heals over time", "heal over time" typed finds what only says "HoT", and "what is a proc" is answered with it. Several ways to say it: ";" between them, the first is the one that is shown. It explains the TERM, never a question.
  An addon's own terms: Ask.Means{ word = "what it means" }. A capital short word in a name without a meaning = Ask.Unexplained() (every addon's suite asks it). ]]
Q.MEANS = {}
function Q.Means(t) for w, m in pairs(t) do Q.MEANS[Q.Stem(w:lower())] = { word = w, say = m:match("^[^;]+"), all = m } end Q.Old() end
Q.Means{
  hot = "a heal over time; renew riptide rejuvenation", dot = "damage over time; bleed; poison", buff = "a good spell on somebody", debuff = "a bad spell on somebody", proc = "a spell that is free or stronger for a moment; spell ready; lights up", crit = "a hit or a heal twice as big; critical",
  dispel = "take a bad spell off somebody; cure; cleanse; remove debuff", cleanse = "take a bad spell off somebody; cure; dispel; remove debuff", cure = "take a bad spell off somebody; dispel; cleanse", kick = "stop a spell while it is cast; interrupt", interrupt = "stop a spell while it is cast; kick",
  cc = "you cannot act: stunned, feared, asleep; stunned; silenced", mc = "mind control: a friend the enemy steers; mind controlled", los = "line of sight: something stands between you; out of sight; sight", oom = "out of mana; mana", overheal = "healing that was too much; too much healing",
  rez = "bring somebody back to life; revive; resurrect", res = "bring somebody back to life; revive; resurrect", dps = "damage a second, or who deals it; damage", aoe = "hits everybody in a place; area", gcd = "the short wait after every spell; cooldown", cd = "the wait until you can use it again; cooldown",
  vip = "somebody you keep at the top; important; first", mvp = "the best player of the match; best player", bg = "a battleground; battlegrounds", xp = "experience: what you need for the next level; experience; level", afk = "away from the keyboard; away", ah = "the auction house; auction",
  lfg = "looking for a group; group", lfm = "looking for more people; group; jobs", wts = "somebody wants to sell; sell", wtb = "somebody wants to buy; buy", npc = "somebody the game plays, not a person", alt = "your other character", ui = "the windows and buttons of the game; windows", fm = "the radio; music; radio",
  innervate = "a druid gives you mana; mana", totem = "what a shaman puts on the ground", trinket = "a small thing you wear that you can use", macro = "one button that does what you wrote", griefer = "a player who spoils it for others", rival = "an enemy player you want to meet again", crosshair = "the mark round a target; mark; aim",
  logout = "leave the game",
  keybind = "what a key or a click does; bind", clique = "an addon that lets you heal by clicking", rank = "how strong a spell you use", tank = "who the boss hits", mats = "what goes into it; materials", pet = "an animal that fights with you",
}
--- What a term means, when that is what is asked: "what is a proc", "what does hot mean".
function Q.Meant(line)
  local what, term = false, nil
  for _, w in ipairs(wordsOf(line)) do
    if w == "my" or w == "your" or w == "our" then return nil end      -- ("what is my xp" asks for the number, not for the word)
    if w == "what" or w == "whats" or w == "mean" or w == "means" then what = true
    elseif not Q.SMALL[w] then if term then return nil end term = Q.MEANS[Q.Stem(w)] if not term then return nil end end
  end
  return what and term or nil
end
--- The names that carry a short word in capitals nobody explained.
function Q.Unexplained()
  local out, had = {}, {}
  for _, x in ipairs(Q.Index()) do
    for w in tostring(x.e.name or ""):gmatch("%f[%w]%u%u%u?%u?%f[%W]") do if not had[w] and w ~= "ON" and w ~= "OFF" and w ~= "OK" and not Q.MEANS[Q.Stem(w:lower())] then had[w] = true out[#out + 1] = w .. " (" .. x.e.name .. ")" end end
  end
  return out
end
--- Every thing with its words; made at the first sentence, thrown away with the register.
function Q.Book()
  local index = Q.Index()
  if index.book then return index.book end
  local ix = { list = {}, df = {}, all = {}, n = 0, called = {}, grow = {} }
  for o, by in pairs(Q.by) do for _, w in ipairs(wordsOf(by.called)) do ix.called[Q.Stem(w)] = o end end
  for _, x in ipairs(index) do
    local d = { x = x, w = {}, name = {}, k = {} }      -- (k = the words it is CALLED by, not only what it says it does)
    for f, k in pairs(Q.FIELD) do
      local v = x.e[f]
      if f ~= "values" or x.e.takes == "choice" then for _, w in ipairs(wordsOf(f == "name" and x.e.name or v ~= nil and flatOf(v) or "")) do local s = Q.Stem(w) if (d.w[s] or 0) < k then d.w[s] = k end if f ~= "tip" and f ~= "about" then d.k[s] = true end end end
    end
    local more = {}
    for s, k in pairs(d.w) do local m = Q.MEANS[s] if m then for _, w in ipairs(wordsOf(m.all)) do local v = Q.Stem(w) if d.k[s] and not Q.SMALL[w] then d.k[v] = true end if not Q.SMALL[w] and (more[v] or 0) < k * 0.6 then more[v] = k * 0.6 end end end end
    for s, k in pairs(more) do if (d.w[s] or 0) < k then d.w[s] = k end end
    for _, w in ipairs(wordsOf(x.of)) do local s = Q.Stem(w) d.k[s] = true if (d.w[s] or 0) < Q.FIELD.page then d.w[s] = Q.FIELD.page end end
    for _, w in ipairs(wordsOf(x.e.name)) do if not Q.SMALL[w] then d.name[Q.Stem(w)] = true end end
    for s in pairs(d.w) do ix.df[s] = (ix.df[s] or 0) + 1 if x.e.amount then ix.grow[s] = true end end
    ix.n = ix.n + 1
    ix.list[ix.n] = d
  end
  for s in pairs(ix.df) do if #s >= 4 then ix.all[#ix.all + 1] = s end end
  index.book = ix
  return ix
end
--- One letter wrong, missing, too many, or two swapped.
function Q.Near1(a, b)
  local la, lb = #a, #b
  if math.abs(la - lb) > 1 or a:sub(1, 1) ~= b:sub(1, 1) then return false end
  local i = 1
  while i <= la and a:sub(i, i) == b:sub(i, i) do i = i + 1 end
  if la > lb then return a:sub(i + 1) == b:sub(i) end
  if la < lb then return a:sub(i) == b:sub(i + 1) end
  return a:sub(i + 1) == b:sub(i + 1) or a:sub(i, i) == b:sub(i + 1, i + 1) and a:sub(i + 1, i + 1) == b:sub(i, i) and a:sub(i + 2) == b:sub(i + 2)
end
--- TWO WORDS THAT ARE ONE TERM ("log out"; the probe, 31 Dec 2026: "log" alone found the fight recorder): written together they are a term somebody explained in Q.Means. Then the first word alone counts only a little.
local function pairOf(said, i) local s = said[i + 1] and Q.Stem(said[i] .. said[i + 1]) return s and Q.MEANS[s] and s or nil end
local function terms(ix, line)
  local out, had, info, before = {}, {}, { missed = {} }, nil
  local said = wordsOf(line)
  for i, w in ipairs(said) do if Q.WANTS[w] and not (w == "how" and Q.COUNT[said[i + 1] or ""]) then info.wants = true end end
  for k, w in ipairs(said) do
    local s = Q.Stem(w)
    if Q.OFF[w] then info.off = true elseif Q.ON[w] or w == "on" and before == "turn" then info.on = true end
    if Q.THIS[w] then info.this = true end
    if w == "my" or w == "your" or w == "our" then info.mine = true end
    if not (Q.SMALL[w] or Q.OFF[w] or Q.ON[w]) and not had[s] then
      had[s] = true
      local two = pairOf(said, k)
      local t = { w = w, as = { [s] = two and 0.4 or 1 } }
      if two then t.as[two] = 1 end
      if before == "too" or before == "more" or before == "less" or #w > 4 and w:sub(-2) == "er" and #s <= #w - 2 then t.amount = ix.grow[s] end      -- (bigger, too small, wider: a word some number has; "too busy" is none)
      local df = ix.df[s] or 0
      if two then df = ix.df[two] or 0 end
      if not two and #s >= 4 then for _, o in ipairs(ix.all) do if o ~= s and (o:sub(1, #s) == s or s:sub(1, #o) == o) then t.as[o] = 0.7 df = df + ix.df[o] end end end
      if df == 0 and #s >= 4 and not ix.called[s] then for _, o in ipairs(ix.all) do if Q.Near1(s, o) then t.as[o] = 0.75 df = df + ix.df[o] end end end
      local m = Q.MEANS[two or s]
      if m then                                                -- (a term: each way to say it is as good as the word)
        t.ways = {}
        for one in m.all:gmatch("[^;]+") do local way, least = {}, nil for _, v in ipairs(wordsOf(one)) do if not Q.SMALL[v] then local vs = Q.Stem(v) way[#way + 1] = vs local n = ix.df[vs] or 0 if not least or n < least then least = n end end end if way[1] and #way <= 3 and least > 0 then t.ways[#t.ways + 1] = way df = math.max(df, least) end end
      end
      t.idf = math.log(1 + ix.n / math.max(df, 1))
      if ix.called[s] then info.owner, info.said = ix.called[s], w t.idf = t.idf * 0.3 t.owner = true
      elseif df == 0 then info.missed[#info.missed + 1] = w if info.wants then t.idf = t.idf * 0.6 end end
      if t.amount and df > 0 then info.amount = true end
      out[#out + 1] = t
    end
    before = w
  end
  info.wants = info.wants or info.amount or info.off or info.on
  info.fact = not info.wants and (Q.FACT[said[1] or ""] or said[1] == "how") and true or nil
  return out, info
end
function Q.Seek(line, max)
  local ix = Q.Book()
  local list, info = terms(ix, line)
  local sum, out, things = 0, {}, 0
  for _, t in ipairs(list) do sum = sum + t.idf if not t.owner then things = things + 1 end end
  if things == 0 then return out, info end
  for i, d in ipairs(ix.list) do
    local got, name, all, nouns, hit, sure = 0, 0, 0, 0, 0, false
    for _, t in ipairs(list) do
      local best = 0
      if t.owner and d.x.by == info.owner then best = 1 end
      if t.amount and d.x.e.amount then best = 0.6 end      -- (any number can get bigger: which one, the other words say)
      for s, k in pairs(t.as) do local v = (d.w[s] or 0) * k if v > best then best = v end if d.k[s] and not t.owner then sure = true end end
      for _, way in ipairs(t.ways or {}) do local v = 1 for _, s in ipairs(way) do v = math.min(v, d.w[s] or 0) end if v > 0 then sure = true end if v * 0.75 > best then best = v * 0.75 end end           -- (the word itself is better than what it means)
      got = got + best * t.idf
      if not t.amount and not t.owner then nouns = nouns + 1 if best > 0 then hit = hit + 1 end end
    end
    local e = d.x.e
    local plainOne = not (e.sw or e.takes or e.amount) or not info.mine and not e.sw and e.now and (e.takes == "choice" or e.amount)      -- ("whats the colour of health": what it is set to is a fact too)
    if got > 0 and (nouns == 0 or hit > 0) and (not info.fact or plainOne) then
      for s in pairs(d.name) do all = all + 1 for _, t in ipairs(list) do if t.as[s] then name = name + 1 break end end end
      local s = got / sum + (all > 0 and 0.15 * name / all or 0)
      if info.owner and d.x.by ~= info.owner then s = 0 end       -- (they said which: never another one's)
      if info.amount then s = s + (d.x.e.amount and 0.25 or -0.1) elseif (info.off or info.on) and (d.x.e.sw or d.x.e.takes == "onoff") then s = s + 0.08 end
      if not sure and hit < Q.TIPS then s = 0 end                -- (one word out of its explanation is no reason: "how do i move the phone" and a switch that says "move")
      if s >= (info.fact and 0.75 or Q.SURE) then out[#out + 1] = { x = d.x, s = s, i = i } end
    end
  end
  if info.this and not info.owner then                      -- ("this" = what the mouse is on)
    local here = Q.Here()
    info.here = here
    if here then for _, o in ipairs(out) do if o.x.by == here then o.s = o.s + 0.3 end end end
  end
  table.sort(out, function(a, b) if a.s ~= b.s then return a.s > b.s end return a.i < b.i end)
  for i = #out, 1, -1 do if i > (max or 4) or out[i].s < out[1].s - 0.3 then out[i] = nil end end
  return out, info
end
--- That found, as rows every one of our windows can draw: the thing, where it stands, what it is set to, and its key. nil = nothing sure enough.
local function title(o) local by = Q.by[o] return by and by.title or nil end
local function pressed(row, fn) return function()
  if Q.Fight() then row.sub = "Not in a fight." return end
  local got = call(fn)
  if row.now then row.right = call(row.now) end
  if row.isOn then row.sw = call(row.isOn) and true or false end
  Q.Old()
  if type(got) == "table" and got.text and got.text ~= "" then row.sub = got.text end
  return got
end end
--- The choice that stands in the sentence ("the theme to light").
local function named(e, line)
  local low, best = " " .. table.concat(wordsOf(line), " ") .. " ", nil
  for _, v in ipairs(call(e.values) or {}) do
    local w = table.concat(wordsOf(v), " ")
    if w ~= "" and not Q.SMALL[w] and low:find(" " .. w .. " ", 1, true) and (not best or #w > #best[2]) then best = { tostring(v), w } end
  end
  return best and best[1]
end
function Q.Row(x, line)
  local e = x.e
  local at = { title(x.by), type(e.where) == "string" and e.where or nil }
  local where = at[1] and at[2] and at[1] .. ", " .. at[2] or at[1] or at[2]
  local tip = type(e.tip) == "table" and e.tip[1] or e.tip
  local row = { text = e.name, sub = where and where:gsub("^%l", string.upper) or nil, tip = type(tip) == "string" and tip ~= "" and tip or nil, now = e.now }
  row.right = e.now and call(e.now) or nil
  local go = e.go and { word = "SHOW", fn = pressed(row, e.go) } or nil
  if e.sw and e.run then
    local function word() return call(e.sw) and "TURN OFF" or "TURN ON" end
    row.act, row.isOn, row.sw = { word = word() }, e.sw, call(e.sw) and true or false      -- (drawn as the switch it is)
    row.act.fn = pressed(row, function() local got = call(e.run, call(e.sw) and "off" or "on") row.act.word = word() return got end)
    row.side = go
  elseif e.by then
    row.more, row.less = { word = "+", fn = pressed(row, function() return e.by(1) end) }, { word = "-", fn = pressed(row, function() return e.by(-1) end) }
  elseif e.takes == "choice" and e.run and named(e, line) then
    local v = named(e, line)
    row.act = { word = v:upper(), fn = pressed(row, function() return e.run(v) end) }      -- (one key: with SHOW beside it the windows drew SHOW alone)
  elseif e.takes == "player" and e.run then
    local who = plain(ask(G("UnitIsPlayer"), "target")) == true and plain(ask(G("GetUnitName") or G("UnitName"), "target", false)) or nil
    if type(who) == "string" and who ~= "" then row.sub, row.act = "Your target: " .. who, { word = e.verb or "DO IT", fn = pressed(row, function() return e.run(who) end) }
    else row.sub, row.act = e.how or "Target them first, then ask again.", go end
  else row.act = go or e.run and (not e.takes or e.any) and CARE[e.care or ""] and { word = e.verb or "OPEN", fn = pressed(row, e.run) } or nil end
  return row
end
function Q.Answer(line, sure, max)
  if Q.Fight() then return nil end
  local term = Q.Meant(line)
  if term then return { s = 1, text = "In this game:", rows = { { text = term.word:upper(), sub = term.say } } }, { missed = {}, wants = true } end
  local found, info = Q.Seek(line, max)
  if not found[1] or found[1].s < (sure or Q.SURE) then      -- (which addon it is about is known, the thing is not: its settings, and it says so)
    local by = not sure and info.owner and Q.by[info.owner]
    if by and by.go then return { s = 0, text = "I don't find that one. All of them stand here:", rows = { { text = (by.title or info.owner):gsub("^%l", string.upper), sub = "Its settings", act = { word = "SHOW", fn = function() return call(by.go) end } } } }, info end
    return nil, info
  end
  local rows = {}
  for _, f in ipairs(found) do
    local row = Q.Row(f.x, line)
    if row.act or row.more or f.x.e.how then rows[#rows + 1] = row end     -- (what has no key of its own is no answer here)
  end
  if #rows == 0 then return nil, info end
  return { rows = rows, s = found[1].s, text = #rows == 1 and "Here it is." or "One of these:" }, info
end
--- Whose window the mouse is on: its owner's name, and the frame. (Asked only when somebody says "this".)
function Q.Here()
  local foci = ask(G("GetMouseFoci"))
  local f = type(foci) == "table" and foci[1] or ask(G("GetMouseFocus"))
  local first = f
  for _ = 1, 25 do
    if type(f) ~= "table" or ask(f.IsForbidden, f) == true then return nil end
    local n = plain(ask(f.GetName, f))
    if type(n) == "string" then for o, by in pairs(Q.by) do if by.root and n:sub(1, #by.root) == by.root then return o, first end end end
    f = ask(f.GetParent, f)
  end
end

------------------------------------------------------------------------------------------------------------ one answer for all --
Q.holds = Q.holds or {}
local function saidIn(o)
  local s = call(o.store)
  if type(s) ~= "table" then return nil end
  if type(s.said) ~= "table" then return {}, s end            -- (looking writes nothing)
  return s.said, s
end
local function newest(what)
  local best
  for _, o in pairs(Q.holds) do
    local said = saidIn(o)
    local x = said and said[what]
    if type(x) == "table" and type(x.on) == "boolean" and (not best or (tonumber(x.at) or 0) > (tonumber(best.at) or 0)) then best = x end
  end
  return best
end
local function put(what, on, at)
  for _, o in pairs(Q.holds) do
    local said, s = saidIn(o)
    if s then
      local x = said[what]
      if type(x) ~= "table" or x.on ~= on or x.at ~= at then said[what] = { on = on, at = at } s.said = said end
    end
  end
end
function Q.Hold(owner, store, changed)
  if type(owner) ~= "string" or type(store) ~= "function" then return nil, "owner and store" end
  Q.holds[owner] = { store = store, changed = changed }
  return true
end
--- What was answered, in whichever addon; one that was not there then gets it written down now.
function Q.Said(what)
  local x = newest(what)
  if not x then return nil end
  put(what, x.on, x.at)
  return x.on
end
function Q.Say(what, on)
  local at, was = tonumber(ask(G("GetServerTime")) or ask(G("time"))) or 0, newest(what)
  if was then at = math.max(at, (tonumber(was.at) or 0) + 1) end
  put(what, on and true or false, at)
  for _, o in pairs(Q.holds) do if o.changed then call(o.changed, what, on and true or false) end end
end

------------------------------------------------------------------------------------------------------------------------ autofill --
--- The values behind an entry, the best first: there now before away, then what begins so, then whom you use most (or who is closest), then as handed in.
local function sorted(x, words, max)
  local b, out = book(), {}
  for i, v in ipairs(values(x, words)) do
    local name = v[1]
    local at = begins(name:lower(), words)
    if at and name:lower() ~= words then
      out[#out + 1] = { v = v, at = at, s = x.e.takes == "player" and Q.FIRST == "used" and score(b.who, name:lower()) or 0, i = i, o = v.order or 50 }
    end
  end
  table.sort(out, function(p, q)
    if (p.v.on == false) ~= (q.v.on == false) then return q.v.on == false end
    if (p.at == 1) ~= (q.at == 1) then return p.at == 1 end
    if p.s ~= q.s then return p.s > q.s end
    if p.o ~= q.o then return p.o < q.o end
    return p.i < q.i
  end)
  for i = #out, max + 1, -1 do out[i] = nil end
  return out
end
local function about(x) local s = call(x.e.about) return type(plain(s)) == "string" and s or nil end
local function whole(x, value) return x.name .. " " .. value end

function Q.Fill(typed, max)
  typed = tostring(typed or ""):gsub("^%s+", "")
  max = max or 6
  local low, out = typed:lower():gsub("%s+", " "), {}
  if not low:find("%S") or Q.Fight() then return out end
  local index, b = Q.Index(), book()
  -- (a) the line begins with what wants something behind it: that
  local head
  for _, x in ipairs(index) do
    if x.e.takes and #low > #x.low and low:sub(1, #x.low + 1) == x.low .. " " and (not head or #x.low > #head.low) then head = x end
  end
  if head then
    local words = trim(low:sub(#head.low + 2))
    for _, p in ipairs(sorted(head, words, max)) do
      out[#out + 1] = { text = p.v[1], sub = p.v.sub, line = whole(head, p.v[1]), at = p.at, to = p.at + #words - 1, x = head, value = p.v[1], away = p.v.on == false or nil }
    end
  end
  -- (b) what is called so
  local words, list = trim(low), {}
  for _, x in ipairs(index) do
    local at = not x.quiet and begins(x.low, words) or nil
    local by
    if not at and not x.quiet then for _, a in ipairs(x.e.also or {}) do if a:lower():sub(1, #words) == words then at, by = 2, a break end end end
    if at and not (x.low == words and (not x.e.takes or head == x)) then list[#list + 1] = { x = x, at = at, by = by, s = score(b.did, x.id) } end
  end
  table.sort(list, function(p, q)
    if (p.at == 1) ~= (q.at == 1) then return p.at == 1 end
    if p.s ~= q.s then return p.s > q.s end
    return p.x.order < q.x.order
  end)
  for _, p in ipairs(list) do
    if #out >= max then break end
    local x = p.x
    out[#out + 1] = { text = x.name, sub = about(x), line = x.name .. (x.e.takes and " " or ""), more = x.e.takes and true or nil, at = not p.by and p.at or nil, to = not p.by and p.at + #words - 1 or nil, x = x }
  end
  -- (c) a name first: what can be done with them
  if #words >= 2 and not head and #out < max then
    local can = {}
    for _, x in ipairs(index) do if x.e.takes == "player" then can[#can + 1] = { x = x, s = score(b.did, x.id) } end end
    table.sort(can, function(p, q) if p.s ~= q.s then return p.s > q.s end return p.x.order < q.x.order end)
    for _, p in ipairs(can[1] and sorted(can[1].x, words, 2) or {}) do
      if p.v.on ~= false then
        for i = 1, math.min(2, #can) do
          local x = can[i].x
          local at = #x.name + 1 + p.at
          if #out < max then out[#out + 1] = { text = whole(x, p.v[1]), sub = p.v.sub, line = whole(x, p.v[1]), at = at, to = at + #words - 1, x = x, value = p.v[1] } end
        end
      end
    end
    if #words >= 3 then                                      -- (and what only one thing can be done with: "badl" -> Go to Badlands)
      for _, x in ipairs(index) do
        if Q.Only(x) and x.e.takes ~= "player" then
          for _, v in ipairs(values(x, words)) do
            local name = v[1]:lower()
            if v.on ~= false and name:sub(1, #words) == words and #out < max then
              local at = #x.name + 2
              out[#out + 1] = { text = whole(x, v[1]), sub = v.sub, line = whole(x, v[1]), at = at, to = at + #words - 1, x = x, value = v[1] }
            end
          end
        end
      end
    end
  end
  return out
end

---------------------------------------------------------------------------------------------------------------- the whole line --
--- The name as it is written, for one typed by hand ("the badlands" -> "Badlands"); nil = nobody here knows it.
function Q.Called(kind, words)
  local low = trim(tostring(words or "")):lower():gsub("%s+", " "):gsub("^the ", ""):gsub("[%.!?]+$", "")
  if low == "" then return nil end
  for _, v in ipairs(values({ e = { takes = kind } }, low)) do
    if v.on ~= false and v[1]:lower():gsub("^the ", "") == low then return v[1] end
  end
end
--- A NAME AND NOTHING ELSE (31 Dec 2026, Arn typed "badlands" and had to say "i want to go to badlands"): when there is one thing only that can be done with what is called so, and it costs nothing, that is meant. -> entry, name
function Q.Bare(line)
  for _, x in ipairs(Q.Index()) do
    if Q.Only(x) then
      local name = Q.Called(x.e.takes, line)
      if name then return x, name end
    end
  end
end
--- The only one for its kind, and free?
function Q.Only(x)
  local kind = x.e.takes
  if x.quiet or not kind or kind == "onoff" or kind == "choice" or x.e.care ~= "free" or type(x.e.run) ~= "function" then return false end
  for _, o in ipairs(Q.Index()) do if o ~= x and not o.quiet and o.e.takes == kind then return false end end
  return true
end
function Q.Read(line)
  local low = trim(line):lower():gsub("%s+", " ")
  if low == "" then return nil end
  local best, rest
  for _, x in ipairs(Q.Index()) do
    if x.quiet then                                         -- (an app: its own window opens it)
    elseif low == x.low then
      if not x.e.takes then return x end
      best, rest = best or x, rest or ""
    elseif x.e.takes and low:sub(1, #x.low + 1) == x.low .. " " and (not best or rest == "" or #x.low > #best.low) then best, rest = x, low:sub(#x.low + 2) end
  end
  if not best or rest == "" then return nil, nil, best end
  for _, v in ipairs(values(best, rest)) do if v[1]:lower() == rest then return best, v[1] end end
  if best.e.any then return best, rest end                   -- (anything may stand there: Nav looks for it itself)
  return nil, nil, best
end
--- Your Enter on a whole line. nil = not one of these (or its owner answers itself).
function Q.Do(line)
  local x, value = Q.Read(line)
  if not x then x, value = Q.Bare(line) end
  if not x then return nil end
  if type(x.e.run) ~= "function" or not CARE[x.e.care or ""] then Q.Took(x, value, 2) return nil end
  if Q.Fight() then return { text = "Not in a fight.", ink = "warn" } end
  local got = call(x.e.run, value)
  if got == nil then return { text = x.name .. " did not answer.", ink = "warn" } end
  Q.Took(x, value, 2)
  Q.Old()                                                    -- (a switch says something else now)
  return type(got) == "table" and got or { text = type(got) == "string" and got or "Done." }
end

--------------------------------------------------------------------------------------------------- people: what every addon may read --
--- Who you point at, your group, your friends, your guild. Names the game hides are left out. (Linked phones, messages: BiS>OS hands them in, before these.)
function Q.Near()
  local out = {}
  local me = plain(ask(G("UnitName"), "player"))
  local name = G("GetUnitName") or G("UnitName")
  local function put(n, sub, on, order)
    n = plain(n)
    if type(n) ~= "string" or n == "" or n == me then return end
    out[#out + 1] = { (n:gsub("%-.*$", "")), sub = sub .. (on == false and ", not online" or ""), on = on, order = order }
  end
  if plain(ask(G("UnitIsPlayer"), "target")) == true then put(ask(name, "target", false), "your target", nil, 10) end
  local raid = plain(ask(G("IsInRaid"))) == true
  local n = tonumber(plain(ask(G("GetNumGroupMembers")))) or 0
  for i = 1, raid and n or n - 1 do
    local u = (raid and "raid" or "party") .. i
    local on                                                 -- (nil = nobody says; never "x and nil or false": that is always false)
    if plain(ask(G("UnitIsConnected"), u)) == false then on = false end
    put(ask(name, u, false), "your group", on, 20)
  end
  local F = G("C_FriendList")
  for i = 1, F and tonumber(plain(ask(F.GetNumFriends))) or 0 do
    local x = ask(F.GetFriendInfoByIndex, i)
    if type(x) == "table" then put(x.name, "your friend", plain(x.connected) and true or false, 30) end
  end
  for i = 1, tonumber(plain(ask(G("GetNumGuildMembers")))) or 0 do
    local ok, who, _, _, _, _, _, _, _, on = pcall(G("GetGuildRosterInfo"), i)
    if ok then put(who, "your guild", plain(on) and true or false, 40) end
  end
  return out
end
Q.Kind("player", { owner = "BiSTheme", order = 50, values = Q.Near })
--- What is in your bags, by name.
function Q.Bags()
  local out, had, C, I = {}, {}, G("C_Container"), G("C_Item")
  if not C or not I then return out end
  for bag = 0, 5 do
    for s = 1, tonumber(plain(ask(C.GetContainerNumSlots, bag))) or 0 do
      local x = ask(C.GetContainerItemInfo, bag, s)
      local id = type(x) == "table" and plain(x.itemID)
      if id and not had[id] then
        had[id] = true
        local n = plain(ask(I.GetItemNameByID, id))
        if type(n) == "string" then out[#out + 1] = { n, sub = (plain(ask(I.GetItemCount, id)) or 1) .. " in your bags", id = id, order = 20 } end
      end
    end
  end
  return out
end
Q.Kind("item", { owner = "BiSTheme", order = 50, values = Q.Bags })
