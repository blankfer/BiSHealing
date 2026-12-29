--[[ THE TABLET'S OTHER PAGES (29 Dec 2026): cues, debuffs, your own buffs, trinkets and everything else. Arn: "that button has like five or six tabs. They are all
  like different sizes ... Let's just have it through the same thing ... it's just like a lot of doubling up on the way the windows were drawn". There were FOUR windows
  (the binds, the options, the deck's tabs, the tablet). Now every button and every word opens the tablet (TB.Door in Tablet.lua); the old ones stay in the code
  as what opens without the family's kit, and by `/bish oldwindow`, until this was seen working.
  Nothing is kept here: a line reads and sets through the same functions the old pages use (CU.*, RI.*, TR.*, NS.CFG.Entries). TB.TOP[page] = lines over the page's
  switches, TB.FOOT[page] = under them. The suite wants every row of the old windows on exactly one page. ]]
local _, NS = ...
local TB, RD, RU, CU, RI, TR = NS.TB, NS.RD, NS.RU, NS.CU, NS.RI, NS.TR

local function first(s) return (s:sub(1, 1):upper() .. s:sub(2)) end
local function head(word) return { kind = "head", name = word } end
local function saved() return NS.DB() end
--- What a setter answers: a word why not is said at the foot of the page.
local function told(ok, why) if not ok and type(why) == "string" then return first(why) .. "." end end
--- A line that opens to more lines under it; only one stands open.
local function opens(key, l)
    l.kind, l.open = "choice", TB.open == key
    l.act = function() if TB.open == key then TB.open = nil else TB.open = key end end
    return l
end
local function add(out, list) for _, l in ipairs(list) do out[#out + 1] = l end return out end

-- ------------------------------------------------------------------ cues and debuffs
TB.VOICE = { off = "Says nothing", spell = "Says the spell", name = "Spell and who" }
local function nameOf(list, id) for _, o in ipairs(list) do if o.id == id then return o.name end end return id end
--- The lines under a cue you pressed.
local function dressing(key, out)
    out[#out + 1] = opens("look", { sub = true, name = "How it looks", says = nameOf(CU.LOOKS, CU.Look(key)), tip = "It stands on the pretend people as you pick it." })
    if TB.open == "look" then
        for _, o in ipairs(CU.LOOKS) do
            out[#out + 1] = { kind = "option", name = o.name, on = CU.Look(key) == o.id, act = function() CU.SetLook(key, o.id) end }
        end
    end
    out[#out + 1] = opens("sound", { sub = true, name = "Sound", says = nameOf(CU.SOUNDS, CU.Sound(key)), tip = "You hear it when you pick it." })
    if TB.open == "sound" then
        for _, o in ipairs(CU.SOUNDS) do
            out[#out + 1] = { kind = "option", name = o.name, on = CU.Sound(key) == o.id, act = function() CU.SetSound(key, o.id) CU.Play(o.id) end }
        end
    end
    out[#out + 1] = { kind = "choice", sub = true, name = "Voice", says = TB.VOICE[CU.Voice(key)] or CU.Voice(key), tip = "Press for the next one.", act = function()
        local at = 1
        for i, o in ipairs(CU.VOICES) do if o.id == CU.Voice(key) then at = i end end
        local id = CU.VOICES[at % #CU.VOICES + 1].id
        CU.SetVoice(key, id)
        CU.Speak(CU.BY[key], id, "Tin")
    end }
    out[#out + 1] = { kind = "choice", sub = true, name = "Hear it", says = "Try", tip = "Its sound and its voice, now.", act = function() CU.Say(key, "Tin", true) end }
    out[#out + 1] = { kind = "choice", sub = true, name = "As it was on the first day", says = "Reset", tip = "Its look, sound and voice. It stays on or off as it is.", act = function() CU.Default(key) end }
    return out
end
local function cues(tab)
    return function()
        local out = {}
        local shown = CU.TabShown(tab)
        if #shown == 0 then return out end
        out[1] = head(tab == "cues" and "Press a name for its look and its sound" or "What a debuff says on the box")
        for i, key in ipairs(shown) do
            local q = CU.BY[key]
            out[#out + 1] = { kind = "switch", key = "cue:" .. key, name = q.name, tip = q.tip, open = TB.cue == key,
                get = function() return CU.On(key) end, set = function(on) CU.SetOn(key, on) end,
                up = i > 1 and function() CU.Move(key, -1) end or nil,
                act = function() if TB.cue == key then TB.cue = nil else TB.cue = key end TB.open = nil end }
            if TB.cue == key then dressing(key, out) end
        end
        return out
    end
end
TB.TOP.cues, TB.TOP.debuffs = cues("cues"), cues("debuffs")
function TB.FOOT.cues()
    return { head("Share them"),
        { kind = "choice", name = "Copy how yours are set", says = "Copy", tip = "One line of letters, for a friend or your other character.", act = function() CU.Tones() CU.ShowString("export") end },
        { kind = "choice", name = "Put in a friend's", says = "Paste", tip = "The line a friend gave you. It takes the place of how yours are set.", act = function() CU.Tones() CU.ShowString("import") end } }
end
--- The cue you pressed, on a box of the pretend people: its picture or its turning model, or its word.
function TB.CueShow()
    local P = TB.f and TB.f.party
    if not P then return nil end
    local key = (TB.page == "cues" or TB.page == "debuffs") and TB.cue or nil
    if not key and not P.cue then return nil end
    local c, b = P.cue, P.boxes[3]
    if not c then
        c = { face = CU.Face(b, key, 20) }
        c.back = b:CreateTexture(nil, "ARTWORK", nil, 2)
        c.word = b:CreateFontString(nil, "OVERLAY")
        c.back:SetColorTexture(RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], 1)
        c.back:SetPoint("TOPLEFT", c.word, "TOPLEFT", -4, 2) c.back:SetPoint("BOTTOMRIGHT", c.word, "BOTTOMRIGHT", 4, -2)
        P.cue = c
    end
    if key then c.face.key = key end
    local faced = CU.FaceShow(c.face, key ~= nil)
    c.face.sq:ClearAllPoints() c.face.sq:SetPoint("BOTTOMLEFT", b.lost, "BOTTOMLEFT", 3, 2)
    c.word:SetFont(RU.FONT, 12, "")
    c.word:SetTextColor(RU.INK[1], RU.INK[2], RU.INK[3], 1)
    c.word:ClearAllPoints() c.word:SetPoint("BOTTOMLEFT", b.lost, "BOTTOMLEFT", 6, 4)
    local word = key and not faced and CU.Word(key) or ""
    c.word:SetText(word)
    c.back:SetShown(word ~= "")
    return faced and "face" or word
end

-- ------------------------------------------------------------------ your own buffs
TB.MORE.buffsound = function()
    return { kind = "choice", name = "Which sound", says = (NS.SA.Word():gsub("^Sound: ", "")), tip = "Pick one of the game's, or type a sound id.", act = function(row) NS.SA.TogglePick(row) end }
end
function TB.FOOT.buffs()
    if not RD.Sw("rollin") then return {} end
    local rows = RI.Rows()
    local out = { head(#rows == 0 and "No buff of your own in your spellbook yet" or "Rolls in when it is gone, the first one first") }
    for _, r in ipairs(rows) do
        local key = r.e.key
        out[#out + 1] = { kind = "switch", key = "roll:" .. key, icon = NS.SpellPic(RI.Spell(r.e)) or 136048, name = (r.place and r.place .. ". " or "") .. RI.Word(r.e),
            tip = "One is missing here? Cast it on yourself and open this page again.",
            get = function() return RI.InPlan(key) ~= nil end, set = function(on) return told(RI.Pick(key, on)) end,
            up = r.place and r.place > 1 and function() return told(RI.Move(key, -1)) end or nil }
    end
    out[#out + 1] = head("How they roll in")
    for _, o in ipairs(RI.OPTS) do
        local at, now = 1, RI.Get(o[1])
        for i, c in ipairs(o[3]) do if c[1] == now then at = i end end
        local c = o[3][at]
        out[#out + 1] = { kind = "choice", key = "opt:" .. o[1], name = o[2], says = c[2], tip = c[3] or "Press for the next one.", act = function() return told(RI.Set(o[1], o[3][at % #o[3] + 1][1])) end }
    end
    out[#out + 1] = { kind = "choice", name = "Show me", says = "Try", tip = "As if they were gone, for a moment.", act = function() if RI.Try() == 0 then return "Turn a buff on first." end end }
    return out
end

-- ------------------------------------------------------------------ trinkets
function TB.TOP.trinkets()
    local out = {}
    for _, slot in ipairs(TR.SLOTS) do
        out[#out + 1] = head(slot == 13 and "Top slot, the best one first" or "Bottom slot, the best one first")
        local worn, rows = TR.Worn(slot), TR.Rows(slot)
        for _, r in ipairs(rows) do
            local id = r.id
            out[#out + 1] = { kind = "switch", key = "tr:" .. slot .. ":" .. id, icon = TR.Icon(id) or 134400, item = id,
                name = (r.place and r.place .. ". " or "") .. (TR.Name(id) or "item " .. id), says = id == worn and "on you" or nil,
                get = function() return TR.InList(slot, id) and true or false end, set = function(on) TR.SetIn(slot, id, on) end,
                up = r.place and r.place > 1 and function() TR.Move(slot, id, -1) end or nil }
        end
        if #rows == 0 then out[#out + 1] = { kind = "note", name = "You carry no trinket." } end
    end
    return out
end
--- What stands at the foot of a page while the mouse is on nothing.
TB.NOTE.trinkets = "Out of a fight each slot puts on the first one of its list that is ready. Nothing changes in a fight."

-- ------------------------------------------------------------------ what is on it: the deck itself
local function look(v) if NS.DO.look then NS.DO.look(v == "classic" and NS.Dress() or v) end end
function TB.TOP.deck()
    local deck = RD.Picked()
    local out = { head("The frames"), { kind = "choice", key = "look", name = "Deck or classic", says = deck and "Deck" or "Classic",
        tip = "The deck: everything a healer looks at in one window. Classic: a plain grid.", act = function() look(deck and "classic" or "deck") end } }
    if not deck then out[3] = { kind = "note", name = "The rest of this page is for the deck." } return out end
    out[#out + 1] = { kind = "choice", key = "sort", name = "Order", says = RD.SORT_WORD[RD.DeckSort()], tip = "Press for the next one. It is laid out before a fight and stays put in one.",
        act = function() RD.NextSort() end }
    out[#out + 1] = { kind = "step", key = "width", name = "How wide", says = math.floor((RD.DeckWidth() or tonumber(RD.deckInnerW) or 382) + 0.5) .. " px", tip = "The corner of the deck does the same with Shift held.",
        by = function(n)
            local now = RD.DeckWidth() or tonumber(RD.deckInnerW) or 382
            RD.SetDeckWidth(math.min(800, math.floor(now / 10 + 0.5) * 10 + n * 10))
            NS.YO.Relay()
        end }
    local now = RD.SwPresetNow()
    out[#out + 1] = opens("preset", { key = "preset", name = "How much is on it", says = now and TB.PRESET[now][1] or "Your own mix", tip = "Three ways to start from. It changes the switches below." })
    if TB.open == "preset" then
        for _, k in ipairs(RD.SW_ORDER) do
            out[#out + 1] = { kind = "option", name = TB.PRESET[k][1], tip = TB.PRESET[k][2], on = now == k, act = function() RD.SwPreset(k) end }
        end
    end
    return out
end
TB.PRESET = { bare = { "Only the boxes", "Everything else off." }, lean = { "The basics", "Names, your target, interrupts, cures and totems." }, full = { "Everything", "All of it on." } }
function TB.FOOT.deck()
    if not RD.Picked() then return {} end
    return { head("Start over"), opens("reset", { key = "reset", name = "All of it back to the start", says = "Reset", tip = "Everything on, its own width, order and size. Your colours and clicks stay." }),
        TB.open == "reset" and { kind = "option", name = "Yes, put it back", act = function() TB.open = nil RD.SwReset() end } or nil }
end

-- ------------------------------------------------------------------ everything else: the rows of the options window
--- What has a better place on another page.
TB.ELSEWHERE = { tablet = "this window", setup = "again", mouse = "clicks", shown = "more", number = "frames", colour = "frames", ring = "frames", hover = "frames", look = "deck", buffwatch = "buffs", buffsound = "buffs", buffsoundid = "buffs" }
TB.HEADS = { frames = "The frames", clicks = "Clicks", look = "Classic: how it looks", layout = "Groups", cells = "Classic: more boxes", now = "Classic: buttons for right now", buffs = "Classic: buff buttons", channel = "Sharing with other BiS> players" }
TB.NAMES = { dress = "Dark colours", flash = "Flash when they are out of sight", clique = "Clique has my clicks", overword = "When it says overheal", overbutton = "Which click it judges" }
--- A row of the options window as a line of ours.
local function row(o)
    local l = { key = "opt:" .. o.key, name = TB.NAMES[o.key] or first(o.label), tip = o.help }
    if o.kind == "toggle" then
        l.kind, l.get, l.set = "switch", function() return o.get(saved()) and true or false end, function(on) o.set(saved(), on) end
    elseif o.kind == "seg" then
        local now, at = o.get(saved()), 0
        for i, v in ipairs(o.values) do if v == now then at = i end end
        l.kind, l.says, l.act = "choice", first(tostring(now)), function() o.set(saved(), o.values[at % #o.values + 1]) end
    elseif o.kind == "step" then
        l.kind, l.says = "step", first(tostring(o.show and o.show(saved()) or o.get(saved())))
        l.by = function(n)
            local v = math.floor((o.get(saved()) + n * o.step) / o.step + 0.5) * o.step
            o.set(saved(), math.max(o.min, math.min(o.max, v)))
        end
    else l.kind, l.says, l.act = "choice", first((o.button or "go"):lower()), function() o.action(saved()) end end
    return l
end
function TB.TOP.more()
    local out, used = {}, {}
    for _, e in ipairs(NS.CFG.Entries()) do
        local lines = {}
        if e.key ~= "reminders" and e.switch then
            lines[1] = { kind = "switch", key = "sec:" .. e.key, name = "On", tip = e.desc, get = function() return e.switch.get() and true or false end, set = function(on) e.switch.set(on) end }
        end
        for _, o in ipairs(e.options or {}) do
            used[o.key] = true
            if not TB.ELSEWHERE[o.key] then lines[#lines + 1] = row(o) end
        end
        if #lines > 0 then out[#out + 1] = head(TB.HEADS[e.key] or first(e.title)) add(out, lines) end
    end
    local rest = {}                                                        -- (a row of the options window no section there takes)
    for _, sec in ipairs(NS.CFG.Tables()) do
        for _, o in ipairs(sec.options) do if not used[o.key] and not TB.ELSEWHERE[o.key] and o.kind ~= "cells" then rest[#rest + 1] = row(o) end end
    end
    if #rest > 0 then out[#out + 1] = head("The overheal word") add(out, rest) end
    return out
end
