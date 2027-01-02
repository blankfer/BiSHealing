--[[ THE SETTINGS, SORTED (29 Dec 2026). Arn: "right now looks like we just merged everything but kept everything separate ... let's figure out our categories first and
  then organize everything in there ... we can look at how the game does it ... and we could even add a search bar"; "leave some room for other stuff that we haven't
  thought of". The sketch he clicked: https://claude.ai/artifact/9biLspmAfpP7nzzuzQPCiF (all sounds on one page; Heal / Damage / Tank follows the spec).

  ONE LIST, TB.CAT: a setting is ONE entry there, with its page, its heading, a name people would look for, a line that says what it does, other words they might type.
  The ten pages, the search, "Copy my settings" and the suite's "nothing is lost, nothing stands twice" all read it. A new setting = one entry; a new kind of thing =
  one heading. What is not built yet is not in it: the window never shows a thing that does nothing.
      keys = { ... }   a switch; the deck's switches (RD.SW) and cues (CU.BY) it turns, all together. Not for your class: not shown
      get, set         a switch of another kind        pick = list or function, get, set   one of several: { value, word, tip, chips }
      step = { least, most, by }, get, set, show       a number        act, says     a button        lines(out), says   opens to lines of its own
      rare             below the key "More settings"      sub   belongs to the one over it      both   for classic too (else only on the deck)      own   stays out of the copied line
      heal             only for who heals (TB.Role)     opt   the row of the options window it is (its words are searched too)
  Nothing is kept here: every entry reads and sets through the functions that were there (RD.Sw, CU.*, RI.*, TR.*, YO.*, the options window's own rows). ]]
local _, NS = ...
local TB, RD, RU, CU, RI, TR, YO = NS.TB, NS.RD, NS.RU, NS.CU, NS.RI, NS.TR, NS.YO

local function first(s) return (s:sub(1, 1):upper() .. s:sub(2)) end
local function head(word) return { kind = "head", name = word } end
local function fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function radar() local d = NS.DB() d.radar = type(d.radar) == "table" and d.radar or {} return d.radar end
--- What a setter answers: a word why not is said at the foot of the page.
local function told(ok, why) if not ok and type(why) == "string" then return first(why) .. "." end end

-- ------------------------------------------------------------------ one thing open at a time
-- TB.open = the path of what stands open ("watch", "watch/how"): what is over it is open too.
function TB.IsOpen(key) return TB.open ~= nil and (TB.open == key or TB.open:sub(1, #key + 1) == key .. "/") end
local function opens(key, l)
    l.kind, l.open = l.kind or "choice", TB.IsOpen(key)
    l.act = function()
        TB.cue = nil
        if TB.IsOpen(key) then TB.open = key:match("^(.*)/[^/]*$") else TB.open = key end
    end
    return l
end

-- ------------------------------------------------------------------ the list
TB.CAT, TB.BY = {}, {}
local P, H
local function at(page, heading) P, H = page, heading end
local function put(e)
    e.page, e.head, e.key = P, H, e.key or e.keys and e.keys[1] or e.opt
    TB.CAT[#TB.CAT + 1], TB.BY[e.key] = e, e
    return e
end
--- The options window's own row of that name (asked when it is drawn: that window is built late).
local function row(key)
    if not NS.CFG then return nil end
    for _, sec in ipairs(NS.CFG.Tables()) do for _, o in ipairs(sec.options) do if o.key == key then return o end end end
    for _, s in ipairs(NS.CFG.Entries()) do for _, o in ipairs(s.options or {}) do if o.key == key then return o end end end
end
local function optGet(key) return function() local o = row(key) return o and o.get(NS.DB()) end end
local function optSet(key) return function(v) local o = row(key) if o then o.set(NS.DB(), v) end end end
local function optAct(key) return function() local o = row(key) if o then o.action(NS.DB()) end end end
local function same(keys, get)
    local v
    for i, k in ipairs(keys) do if i == 1 then v = get(k) elseif get(k) ~= v then return nil end end
    return v
end

-- how much is on it ------------------------------------------------
--- What "Simple" turns off besides the preset: what the presets leave alone, seen on the boxes or under them (First.lua's own list, and the newer ones).
TB.SEEN = { "resbar", "shield", "timeline", "hotrow", "dotrow", "toprow", "eats", "handout", "shieldalarm", "rollin", "foerow", "foetop", "foejump", "tempo", "incoming", "sparks", "sparkrow", "sparkdry", "sparklit" }
--- "classic", "bare", "lean", "full", or nil = a mix of yours.
function TB.HowMuch()
    if not RD.Picked() then return "classic" end
    local now = RD.SwPresetNow()
    if now then return now ~= "bare" and now or nil end
    for _, s in ipairs(RD.SW) do if not s.layout and RD.Sw(s.key) ~= (s.key == "names") then return nil end end
    for _, k in ipairs(TB.SEEN) do if RD.Sw(k) then return nil end end
    return "bare"
end
--- YOUR OWN MIX is kept before a set of ours goes over it, and stands beside them as a fifth choice (31 Dec 2026: one look at the old frames cost it).
local function copy(t) local out = {} for k, v in pairs(type(t) == "table" and t or {}) do out[k] = v end return out end
function TB.Mixed()
    local now = RD.SwPresetNow()
    if now and now ~= "bare" then return false end
    for _, s in ipairs(RD.SW) do if not s.layout and RD.Sw(s.key) ~= (s.key == "names") then return true end end
    for _, k in ipairs(TB.SEEN) do if RD.Sw(k) then return true end end
    return false
end
--- Did this character ever have a deck of its own? (the heal effects' four are written for everybody at login)
function TB.Used(sw)
    for k in pairs(type(sw) == "table" and sw or {}) do if not tostring(k):find("^fx") then return true end end
    return false
end
function TB.KeepMix()
    local r, c = radar(), CU.DB()
    if not (TB.Used(r.sw) and TB.Mixed()) then return false end
    r.mix = { sw = copy(r.sw), on = copy(c.on), hell = c.voice.hell }
    return true
end
function TB.UseMix()
    local r, c = radar(), CU.DB()
    if type(r.mix) ~= "table" then return false end
    r.sw, c.on, c.voice.hell, r.simple = copy(r.mix.sw), copy(r.mix.on), r.mix.hell, nil
    RD.SwApply()
    return true
end
--- Once: whoever had the deck on BARE or LEAN in 1.15 and earlier keeps it that way. What came since starts on for everybody else.
TB.OLD = { "head", "edges", "pets", "attn", "target", "kicks", "cures", "cast", "alerts", "cc", "fuel", "tools", "totems", "timers", "bb", "rip", "mana", "bounce", "bsound", "oath", "vigil", "swift", "hell", "tap", "crit" }
function TB.OldDeck()
    local r = radar()
    if r.swNew then return false end
    r.swNew = 1
    if not TB.Used(r.sw) or r.sw.kicks == nil or r.sw.resbar ~= nil then return false end
    for _, how in ipairs({ "bare", "lean" }) do
        local same = true
        for _, k in ipairs(TB.OLD) do if RD.Sw(k) ~= (RD.SW_PRESETS[how][k] == true) then same = false break end end
        if same then
            local names = RD.Sw("names")
            RD.SwPreset(how)
            for _, k in ipairs(TB.SEEN) do r.sw[k] = false end
            r.sw.names = names
            RD.SwApply()
            return how
        end
    end
    return false
end
--- Simple keeps what it turned off and hands it back when you leave it: a look around costs nobody their settings.
function TB.SetHowMuch(how)
    if how == "mix" and RD.Picked() and TB.HowMuch() == nil then return end       -- (it is what you see)
    if how ~= "mix" then TB.KeepMix() end
    if how == "classic" then NS.DO.look(NS.Dress()) return end
    local r = radar()
    if not RD.Picked() then
        local new = not TB.Used(r.sw) and r.yours == nil                          -- (never on the deck before: what classic was set to comes along)
        NS.DO.look("deck")
        if new then YO.FromClassic(NS.DB()) end
    end
    if how == "mix" then return TB.UseMix() end
    if how == TB.HowMuch() then return end
    if how == "bare" then
        local kept = {}
        for _, k in ipairs(TB.SEEN) do if r.sw then kept[k] = r.sw[k] end end
        r.simple = kept
    end
    RD.SwPreset(how)
    for _, k in ipairs(TB.SEEN) do
        if how == "bare" then r.sw[k] = false
        elseif r.simple then r.sw[k] = r.simple[k]
        elseif how == "full" and r.sw[k] == false then r.sw[k] = nil end                    -- (as they come: on, or off for what starts off)
    end
    if how == "bare" then r.sw.names = true else r.simple = nil end
    if how == "full" then RI.Mine(true).toprow = nil end
    RD.SwApply()
end

at("frames", "View")
put{ key = "howmuch", opt = "look", both = true, own = true, name = "Show on each box", also = "classic deck preset minimal clean look style cockpit", mix = "Your own mix",
    pick = function()
        local out = { { "bare", "Simple", "Names and health, nothing else." }, { "lean", "Normal", "Also your target, interrupts, cures and totems." }, { "full", "Everything" } }
        if radar().mix then out[4] = { "mix", "Your own mix", "As you had it, switch by switch." } end
        out[#out + 1] = { "classic", "Classic, the old frames", "The plain grid from before. The rest of this window is for the new frames." }
        return out
    end,
    get = function() return TB.HowMuch() or radar().mix and "mix" or nil end, set = TB.SetHowMuch }

at("frames", "Colours")
put{ key = "colour", opt = "colour", name = "Health colour", tip = "By health goes from green to red as they get hurt.", also = "bar class green red theme health color",
    pick = function()
        local out = {}
        for i, l in ipairs(TB.LOOKS) do out[i] = { l.key, l.word, nil, l.bars or { l.own } } end
        out[#out + 1] = { "own", "A colour of yours", "The game's colour wheel opens.", { TB.Colour("own") } }
        return out
    end,
    get = TB.Look, set = function(v) if v == "own" then TB.Wheel("own") else TB.SetLook(v) end end }
put{ key = "colours", rare = true, own = true, name = "Your own colours", tip = "Lost health, mana, rage and energy, each its own colour.", also = "color custom palette",
    says = function() for _, c in ipairs(TB.COLOURS) do if select(2, YO.Tint(c[1])) then return "Yours" end end return "As it comes" end,
    lines = function(out)
        for _, c in ipairs(TB.COLOURS) do
            out[#out + 1] = { kind = "option", key = "tint:" .. c[1], name = c[2], chips = { TB.Colour(c[1]) }, act = function() TB.Wheel(c[1]) end }
        end
        out[#out + 1] = { kind = "option", name = "All as they come", act = function() for _, c in ipairs(TB.COLOURS) do YO.SetTint(c[1], nil) end end }
    end }
put{ key = "groundhow", keys = { "ground" }, name = "Dark background", tip = "The dark ground behind the boxes.", also = "transparent black window opacity",
    pick = function()
        local out = {}
        for i, g in ipairs(NS.TP.GROUNDS) do out[i] = { g.key, g.key == "boxes" and "Behind the boxes" or g.word } end
        out[#out + 1] = { "off", "Off" }
        return out
    end,
    get = function() return RD.Sw("ground") and NS.TP.GroundOf().key or "off" end,
    set = function(v) if v ~= "off" then NS.TP.SetGround(v) end RD.SetSw("ground", v ~= "off") end }
put{ opt = "dim", both = true, name = "Fade when out of range", tip = "How bright somebody still is when you cannot reach them.", also = "distance alpha transparency",
    step = { 0.2, 0.9, 0.05 }, get = optGet("dim"), set = optSet("dim"), show = function(v) return ("%d%%"):format(v * 100 + 0.5) end }

at("frames", "Text")
put{ keys = { "names", "head" }, name = "Names", tip = "The name on each box.", also = "header strip" }
put{ key = "num", opt = "number", name = "Health number", tip = "On the dark tag, beside the name.", also = "percent deficit lost hp text",
    pick = { { "off", "Off" }, { "lost", "What is missing" }, { "pct", "Percent" } }, get = function() return YO.Get("num") or "off" end, set = function(v) YO.Set("num", v) end }
put{ key = "letters", name = "Letter size", tip = "The letters on the boxes.", also = "font text bigger readable small", step = { YO.LETTERS.least, YO.LETTERS.most, YO.LETTERS.step },
    get = YO.Letters, set = YO.SetLetters, show = function(v) return v .. "%" end }
put{ keys = { "gtag" }, rare = true, name = "Raid group number", tip = "In a raid: a small green number before each name.", also = "party" }
put{ key = "ring", opt = "ring", rare = true, name = "Name in gold", tip = "So you find that box at once.", also = "self highlight",
    pick = { { "off", "Nobody" }, { "me", "Mine" }, { "target", "My target" } }, get = function() return YO.Get("ring") or "off" end, set = function(v) YO.Set("ring", v) end }

at("frames", "Bars")
put{ keys = { "resbar", "headmana" }, name = "Mana, rage and energy", tip = "The bar under the health. News about that person shows there too.", also = "resource power" }
put{ keys = { "shield" }, heal = true, name = "Shields", tip = "A pale line on the health: how much their shield still takes.", also = "absorb power word" }
put{ key = "height", name = "Height of the boxes", also = "taller thicker bar size", tip = "Only the health. The bar under it keeps its size.", step = { RD.BOX_H_MIN, RD.BOX_H_MAX, 10 },
    get = RD.BoxHeight, set = function(v) RD.SetBoxHeight(v) YO.Relay() end, show = function(v) return v .. "%" end }

at("frames", "Attention")
put{ keys = { "edges" }, name = "Edge turns red when low", tip = "Amber when low, red when very low.", also = "warning border health" }
put{ key = "hover", opt = "hover", rare = true, name = "Light up under the mouse", tip = "The box of whoever your mouse is on, anywhere on the screen.", also = "crosshair mouseover highlight",
    get = function() return YO.Get("hover") == true end, set = function(on) YO.Set("hover", on or nil) end }
put{ keys = { "roll", "rollkick", "trail", "rollbars" }, name = "Animations", tip = "Boxes change places, a hit drains away, buttons roll in.", also = "motion movement effects" }

at("frames", "Feel")
put{ keys = { "press" }, name = "Buttons press in", tip = "The button on top and the mini action bars.", also = "tactile keys raised click 3d" }
put{ keys = { "pressbox" }, name = "People press in", tip = "Their health boxes feel like keys. Pressed they never go darker, so it cannot look like lost health.", also = "tactile keys raised box 3d" }
put{ keys = { "pressrow" }, name = "Buttons in the row stand out", tip = "Your interrupt and your cleanse come up out of the bar under the health when you can press them.", also = "tactile raised" }
put{ keys = { "groove" }, name = "Bars are sunk in", tip = "Mana and the bar under each health: what lies deep only tells you something.", also = "tactile groove inset flat" }
put{ keys = { "bump" }, heal = true, name = "Bump when your heal lands", tip = "A short pale rim round whoever got it.", also = "tactile hit feedback landed" }
put{ key = "depth", rare = true, name = "How deep the keys are", tip = "The lines round everything you can press.", also = "tactile raised edge thick", pick = { { "low", "Light" }, { "mid", "Medium" }, { "deep", "Deep" } },
    get = function() return YO.Get("depth") or "mid" end, set = function(v) YO.Set("depth", v) YO.Relay() end }
put{ keys = { "clicksound" }, rare = true, name = "Soft click sound", tip = "At every press.", also = "tactile noise audio" }

at("layout", "Order")
put{ key = "sort", name = "Sort people", tip = "Set before a fight. In a fight nobody moves.", also = "order arrange pyramid tank",
    pick = function() local out = {} for i, k in ipairs(RD.SORTS) do out[i] = { k, RD.SORT_WORD[k] } end return out end, get = RD.DeckSort, set = RD.SetDeckSort }
put{ keys = { "learn" }, rare = true, heal = true, name = "Learn who gets hit", tip = "Between pulls the tank taking the most hits goes on top. Nothing is sent to anybody.", also = "smart fights automatic" }
put{ opt = "vip", heal = true, name = "Make my target a VIP", says = "Do it", tip = "Up with the tanks, until they leave the group. Again on the same person: back.", also = "private tank important treat as", act = optAct("vip") }

at("layout", "Size and place")
put{ opt = "scale", both = true, name = "Size", tip = "Everything together. The corner of the frames does the same.", also = "scale big small bigger smaller",
    step = { RD.SCALE_MIN, RD.SCALE_MAX, 0.05 }, get = optGet("scale"), set = optSet("scale"), show = function(v) return ("%d%%"):format(v * 100 + 0.5) end }
put{ key = "width", name = "Width", tip = "The corner of the frames does the same with Shift held.", also = "wide columns resize", step = { 120, 800, 10 },
    get = function() return RD.DeckWidth() or tonumber(RD.deckInnerW) or 382 end, set = function(v) RD.SetDeckWidth(v) YO.Relay() end, show = function(v) return math.floor(v + 0.5) .. " px" end }
put{ key = "groups", keys = { "cols" }, name = "Groups stand", tip = "In a raid.", also = "rows columns down across",
    pick = { { false, "Under each other", "Each group is a row." }, { true, "Side by side", "Each group is a column." } }, get = function() return RD.Sw("cols") end, set = function(v) RD.SetSw("cols", v) end }
put{ opt = "center", both = true, name = "Back to the middle", says = "Do it", tip = "If the frames were dragged out of reach.", also = "center centre lost move position reset", act = optAct("center") }

at("layout", "Who is shown")
put{ keys = { "target" }, name = "Your target and who it hits", tip = "Two boxes in the top row.", also = "of tot" }
put{ keys = { "tanktgt" }, sub = true, name = "The tank's target instead", tip = "Who your main tank fights, and who that one hits.", also = "assist" }
put{ keys = { "pets" }, name = "Pets", tip = "A small box with a paw.", also = "hunter warlock" }

at("layout", "Battlegrounds")
put{ keys = { "foerow" }, name = "Who each of us is on", tip = "The enemy a teammate has targeted, under their health.", also = "their target enemy pvp row mana assist focus" }
put{ keys = { "foetop" }, name = "Who most of us are on", tip = "One line over the boxes, in gold, with how many.", also = "focus target enemy pvp kill assist count" }
put{ keys = { "foejump" }, name = "Enemies on a friend", tip = "A red number from two enemies on. It counts the enemy name plates you see.", also = "pvp red number jumped attacked nameplates danger" }
put{ keys = { "foeall" }, sub = true, name = "In dungeons and raids too", tip = "These three, not only in battlegrounds.", also = "pve everywhere" }
put{ keys = { "pvpmvp" }, name = "Our best players in gold", tip = "Our side's best healer and best killer. BiS>OS reads the scoreboard.", also = "mvp pvp healer killer" }

at("clicks", "Mouse")                                             -- (its page is built by hand: this entry is for the search)
put{ opt = "mouse", both = true, name = "What your clicks do", says = "Set", tip = "Every button of your mouse, with Shift, Ctrl or Alt too.", also = "binds keybinds keybindings button macro mouseover shift" }
at("controls", "Clique")
put{ opt = "clique", both = true, own = true, name = "Clique has my clicks", tip = "Ours step aside.", also = "addon", get = optGet("clique"), set = optSet("clique") }
at("controls", "Controller")
put{ opt = "pad", both = true, own = true, name = "Play with a controller", tip = "The D-pad picks a person; A, B, X and Y cast.", also = "gamepad xbox playstation", get = optGet("pad"), set = optSet("pad") }
at("controls", "Help me choose")
put{ opt = "efficiency", both = true, heal = true, name = "Which heal is best", says = "Open", tip = "Every rank of your heals with your gear: how much, per mana, per second.", also = "efficiency hpm downrank", act = optAct("efficiency") }

at("bars", "Buttons")
put{ keys = { "tools" }, name = "Mana and food", tip = "Mana potion, runes, drink and food.", also = "tools tide grounding" }
put{ keys = { "totems" }, name = "Totems", tip = "Call, bring and recall.", also = "air water earth fire" }
put{ keys = { "timers" }, sub = true, name = "How long each totem has", tip = "Click one to drop it again.", also = "timer duration" }
put{ key = "totemorder", with = "timers", sub = true, name = "Totem order", tip = "Press one: it moves one place to the left. The first one goes to the end.", also = "arrange air water earth fire",
    order = function() local words = {} for i, slot in ipairs(RU.TotemOrder()) do words[i] = { slot = slot, word = RU.TOTEM_WORD[slot] } end return words end }
put{ keys = { "callpeek" }, sub = true, rare = true, name = "Your totem sets on Shift", tip = "Hold Shift over CALL to see and change what each one drops.", also = "peek loadout" }
put{ keys = { "cbtns" }, name = "Buffs to give", tip = "A press finds whoever is missing it.", also = "mark thorns fortitude spirit intellect seal class" }
put{ keys = { "handout" }, sub = true, name = "Also to people nearby", tip = "Out in the world, never in a fight. Water Walking and Unending Breath too.", also = "strangers random players" }
put{ keys = { "ctimers" }, name = "Your big cooldowns", tip = "Innervate, Tranquility, Fear Ward and the like, with their time.", also = "class timers" }
put{ keys = { "eats" }, name = "Consumables in dungeons", tip = "Potions, oil, elixirs and flask, with how many you carry.", also = "consumes raid runes" }

at("bars", "Trinkets")
put{ key = "trinkets", own = true, opens = "trinkets", name = "Trinket order", also = "trinket top bottom slot swap priority list order", tip = "Which one goes on first, top and bottom. A right-click on a trinket on the bars opens it too.",
    says = function()
        local n = #TR.List(13) + #TR.List(14)
        return n == 0 and "None picked" or n .. " picked"
    end,
    act = function() return TB.Show("trinkets") end }

put{ key = "trinknames", keys = { "trinknames" }, name = "The menu on Shift", tip = "Hold Shift over a trinket on the bars.", also = "swap pop out drop down names pictures",
    pick = { { true, "Names and times", "As wide as the boxes." }, { false, "Pictures only", "A small block." } },
    get = function() return RD.Sw("trinknames") end, set = function(v) RD.SetSw("trinknames", v) end }
put{ key = "trinkfill", keys = { "trinkfill" }, name = "Trinket buttons", tip = "All of a button takes the click.", also = "size wide long box fill width empty",
    pick = { { true, "Fill the row", "No empty room beside them." }, { false, "As long as their name", "In the middle, each in a thin box." } },
    get = function() return RD.Sw("trinkfill") end, set = function(v) RD.SetSw("trinkfill", v) end }

at("bars", "How they look")
put{ keys = { "smartlit" }, name = "Dim until useful", tip = "Off: every button always bright.", also = "smart lit dark" }
put{ keys = { "attn" }, name = "Red edge when it is time", tip = "Amber when it is getting close.", also = "outlines" }
put{ keys = { "saywhy" }, rare = true, name = "Say why it lights up", tip = "One line, when you point at it.", also = "explain tooltip" }
put{ keys = { "barwords" }, rare = true, name = "Words under the buttons", tip = "Mana, save, you, give, totems. The buttons leave room between.", also = "labels" }

-- buffs and debuffs ------------------------------------------------
at("buffs", "Buffs on you")
put{ key = "watch", opt = "buffwatch", keys = { "buffwatch" }, both = true, name = "Buffs to watch", tip = "Press the name to pick them and put them in order.", also = "inner fire lightning water shield missing self",
    lines = function(out)
        local rows = RI.Rows()
        for _, r in ipairs(rows) do
            local key = r.e.key
            out[#out + 1] = { kind = "switch", key = "roll:" .. key, icon = NS.SpellPic(RI.Spell(r.e)) or 136048, name = (r.place and r.place .. ". " or "") .. RI.Word(r.e),
                tip = "One is missing here? Cast it on yourself and open this page again.",
                get = function() return RI.InPlan(key) ~= nil end, set = function(on) return told(RI.Pick(key, on)) end,
                up = r.place and r.place > 1 and function() return told(RI.Move(key, -1)) end or nil }
        end
        if #rows == 0 then out[#out + 1] = { kind = "note", name = "No buff of your own in your spellbook yet." } end
    end }
put{ key = "missing", keys = { "toprow", "selfrow", "rollin", "shieldalarm" }, both = true, name = "When one is missing", also = "reminder alarm gone",
    tip = "With charges: a button on top. The others: one at the bottom, red edge when it is gone. Both cast it.",
    -- `pick` says what each press does, and when you have it already and something is still without a button, that a second press gives it one.
    pick = function()                                        -- (1 Jan 2027: a warlock had "Button on top" picked, and nothing a button could stand for)
        local big, none = { "big", "Big warning", "In the way on purpose, until you cast it." }, { "none", "Nothing" }
        if not RI.Charges() then
            return { { "low", "Button at the bottom", "With the buffs you give, on the mini action bars. Red edge when it is gone." }, big, { "both", "Both" }, none }
        end
        if #NS.CR.Self() == 0 then return { { "top", "Button on top" }, big, { "both", "Both" }, none } end
        local up, low = RD.Sw("toprow"), RD.Sw("cbtns") and RD.Sw("selfrow")
        local half = up and not low and "Press again: the ones without charges have no button yet." or low and not up and "Press again: the one with charges has no button yet." or nil
        return { { "top", "Button on top", up and half or "The ones without charges: at the bottom, on the mini action bars." }, { "low", "Only at the bottom", "The ones without charges. None on top." },
                 big, { "both", "Both", half }, none }
    end,
    get = function()
        if not RI.Charges() then
            local low, big = RD.Sw("cbtns") and RD.Sw("selfrow"), RD.Sw("rollin") or RD.Sw("shieldalarm")
            return low and (big and "both" or "low") or big and "big" or "none"
        end
        local up, big = RD.Sw("toprow"), RD.Sw("rollin") or RD.Sw("shieldalarm")
        local low = #NS.CR.Self() > 0 and RD.Sw("cbtns") and RD.Sw("selfrow")
        return (up or low) and (big and "both" or up and "top" or "low") or big and "big" or "none"
    end,
    set = function(v)
        local press = v == "top" or v == "low" or v == "both"
        if RI.Charges() then RD.SetSw("toprow", press and v ~= "low") end      -- (else it is not asked here. Both switches: this class's own, RollIn.lua)
        if not RI.Charges() or #NS.CR.Self() > 0 then           -- (Inner Fire on top, Shadowform at the bottom)
            RD.SetSw("selfrow", press)
            if press and not RD.Sw("cbtns") then RD.SetSw("cbtns", true) end
        end
        RD.SetSw("rollin", v == "big" or v == "both")
        RD.SetSw("shieldalarm", false)
        if v ~= "none" and not RD.Sw("buffwatch") then RD.SetSw("buffwatch", true) end
        RI.Build() RI.Listen()
    end }
put{ keys = { "toptall" }, when = RI.Charges, sub = true, rare = true, name = "Bigger button on top", tip = "Easier to hit in a fight.", also = "taller" }
put{ key = "bighow", both = true, own = true, sub = true, rare = true, name = "How the big warning looks", also = "flash bar words picture", tip = "Bar, words or picture. Stand still or keep flashing.",
    says = function() return RD.Sw("rollin") and "Set" or "It is off" end,
    lines = function(out)
        for _, o in ipairs(RI.OPTS) do
            local n, now = 1, RI.Get(o[1])
            for i, c in ipairs(o[3]) do if c[1] == now then n = i end end
            local c = o[3][n]
            out[#out + 1] = { kind = "choice", sub = true, key = "opt:" .. o[1], name = o[2], says = c[2], tip = c[3] or "Press for the next one.", act = function() return told(RI.Set(o[1], o[3][n % #o[3] + 1][1])) end }
        end
        out[#out + 1] = { kind = "choice", sub = true, name = "Show me", says = "Try", tip = "As if they were gone, for a moment.", act = function()
            if not RD.Sw("rollin") then return "Turn the big warning on first." end
            if RI.Try() == 0 then return "Pick a buff to watch first." end
        end }
    end }

at("buffs", "Your spells on others")
put{ key = "hotlook", keys = { "hotrow" }, heal = true, name = "Heals over time", tip = "Which one of yours runs out first, on every box.", also = "hot riptide rejuvenation renew regrowth lifebloom",
    pick = function() local out = {} for i, l in ipairs(NS.DH.LOOKS) do out[i] = { l.key, l.word } end out[#out + 1] = { "off", "Off" } return out end,
    get = function() return RD.Sw("hotrow") and NS.DH.Picked().key or "off" end,
    set = function(v) if v ~= "off" then NS.DH.SetLook(v) end RD.SetSw("hotrow", v ~= "off") end }
put{ keys = { "timeline" }, heal = true, name = "Time left as a line", tip = "Yellow: start the next heal now. Red: too late.", also = "duration bar" }
put{ keys = { "rip", "oath", "vigil", "swift" }, look = true, heal = true, name = "Mark the best next heal", also = "cue proc synergy chain heal holy shock picture icon riptide learn",
    tip = "On whoever your next heal lands harder on. Press the name for how it looks." }
put{ keys = { "dotrow" }, name = "Damage over time on your target", tip = "Only yours.", also = "dot moonfire rip corruption flame shock" }

at("buffs", "Debuffs on others")
put{ keys = { "cures", "cure" }, name = "Cure button", tip = "Lights up when they carry something you can remove.", also = "dispel cleanse decurse poison magic disease curse" }
put{ keys = { "nocure" }, look = true, sub = true, name = "Warn: do not cure this", tip = "For the few that do something bad when they are removed.", also = "dispel explode" }
put{ keys = { "bossdebuff" }, name = "Boss debuffs", tip = "The newest one, with its stacks and time.", also = "mechanic dungeon raid" }
put{ keys = { "reduce", "noheal" }, look = true, heal = true, name = "Heals land weaker, or not at all", tip = "Mortal Strike and the like.", also = "reduce healing wound" }
put{ keys = { "past" }, look = true, heal = true, rare = true, name = "Must be healed above a line", tip = "Like Grievous Garrote: gone above 90%.", also = "threshold" }
put{ keys = { "mc" }, look = true, rare = true, name = "Mind controlled", tip = "A friend the game now lets you attack.", also = "charm" }
put{ keys = { "armor" }, look = true, rare = true, name = "Tank has the armor buff", tip = "Ancestral Fortitude or Inspiration.", also = "crit" }
put{ keys = { "hell", "tap" }, look = true, heal = true, rare = true, name = "Warlock burns own health", tip = "Hellfire and Life Tap.", also = "fire self damage" }

at("combat", "Interrupts")
put{ keys = { "kicks" }, name = "Interrupt button", tip = "On the box of whoever the caster is after.", also = "kick wind shear earth shock counterspell" }
put{ keys = { "cast" }, name = "Enemy cast bars", tip = "Grey when it cannot be stopped.", also = "castbar" }
at("combat", "When your heal fails")
put{ key = "sight", keys = { "alerts" }, heal = true, name = "Out of sight, out of reach", tip = "Where it says so when your heal did not go off.", also = "los line of range flash",
    pick = { { true, "In the bar under it" }, { false, "On the health" } }, get = function() return RD.Sw("alerts") end, set = function(v) RD.SetSw("alerts", v) end }
put{ opt = "overword", heal = true, name = "Too much healing", tip = "Says OVER when this much of your heal would be wasted.", also = "over waste",
    pick = { { 2, "Any of it" }, { 3, "More than half" }, { 4, "Three quarters" }, { 1, "Never" } }, get = optGet("overword"), set = optSet("overword") }
put{ opt = "overbutton", heal = true, sub = true, rare = true, name = "Judge this click while I point", tip = "A click always judges the button you pressed.", also = "mouse",
    pick = { { 1, "Left" }, { 2, "Right" }, { 3, "Wheel" }, { 4, "Thumb 1" }, { 5, "Thumb 2" } }, get = optGet("overbutton"), set = optSet("overbutton") }
at("combat", "When you cannot act")
put{ keys = { "cc" }, name = "You are stunned or silenced", tip = "It counts down.", also = "cc fear lockout loss of control" }
put{ keys = { "ccsay" }, sub = true, name = "Tell my group", tip = "Once, when you try to cast.", also = "party chat" }
at("combat", "Bosses")
put{ keys = { "bosswarn" }, name = "Boss warnings on the box", tip = "Lights up whoever the game's own warning names.", also = "timer alert" }
put{ keys = { "bosstimes" }, name = "What the boss does next", tip = "A few seconds before. Learned from raid logs.", also = "timer bar dbm" }
put{ keys = { "tempo" }, name = "The boss's next hit", tip = "A line under your mana. Press your heal at the green mark and it lands right after the hit.", also = "swing timer attack speed tempo rhythm green line fireball" }
put{ key = "tempoclick", own = true, sub = true, heal = true, name = "The heal you press", tip = "The green mark goes by this click's cast time.", also = "left right click cast time swing",
    pick = function() local out = {} for i, s in ipairs(NS.FM.SLOTS) do out[i] = { s.key, s.label } end return out end, get = NS.TE.Click, set = NS.TE.SetClick }
put{ keys = { "incoming" }, name = "Who a boss's spell is for", tip = "The boss's face and the spell on their health while it is cast.", also = "fireball target face portrait incoming" }
at("combat", "Numbers that pop")
local SX = NS.SX
local function choice(what) local out = {} for i, c in ipairs(SX.CHOICES[what]) do out[i] = { c[1], c[2] } end return out end
local function chooser(what) return choice(what), function() return (SX.Pick(what)) end, function(v) SX.SetPick(what, v) end end
local function pickOf(key, what, e)
    e.key, e.own, e.sub = key, true, true
    e.pick, e.get, e.set = chooser(what)
    return put(e)
end
put{ keys = { "sparks" }, name = "Numbers beside you", tip = "What hits you lands on your left, what heals you on your right.", also = "combat text scrolling damage sct floating sparks" }
pickOf("sparksize", "size", { name = "How big", tip = "The numbers beside you.", also = "combat text size letters" })
pickOf("sparkfar", "far", { name = "How far from you", tip = "Close to your character, or out at the sides.", also = "combat text place position" })
put{ keys = { "sparkrow" }, heal = true, name = "Numbers under each person", tip = "The heal or the hit stands for a second in the bar under them. Their health stays clean.", also = "combat text heal amount raid party sparks" }
pickOf("sparkwho", "who", { heal = true, name = "Whose heals", tip = "The game never says who healed. In a raid we show the one that lands with your cast.", also = "mine everybody own" })
put{ keys = { "sparkdry" }, heal = true, name = "Hit, and no heal yet", tip = "Somebody takes hit after hit and nobody heals them: the bar under them says so.", also = "warning unhealed" }
put{ keys = { "sparkstar" }, rare = true, name = "A star on the big ones", tip = "Every crit, and everything over a size.", also = "crit critical" }
pickOf("sparkbig", "big", { rare = true, name = "What counts as big", tip = "Measured by your own full health.", also = "crit threshold" })
put{ keys = { "sparkpack" }, rare = true, name = "Small ones on one line", tip = "The same thing again and again is one number with a count: +120 x4.", also = "merge ticks spam" }
put{ keys = { "sparkschool" }, rare = true, name = "Each school its own sparks", tip = "Fire rises, frost splinters, shadow smokes, holy glows.", also = "colour particles effect" }
put{ keys = { "sparkrole" }, rare = true, name = "Only what your role needs", tip = "Dodges and parries for a tank, heals for a healer. Everybody sees what hits them.", also = "tank healer damage filter" }
put{ keys = { "sparklit" }, rare = true, name = "A spell is ready, big", tip = "When the game says you can use something right now, like Overpower, its name lights up over you.", also = "proc ready overpower execute" }
put{ key = "sparkshow", own = true, both = true, name = "Show me", says = "Play", tip = "A few seconds of made-up hits and heals.", also = "test preview example", act = function() SX.Show() end }
at("combat", "Mana")
put{ keys = { "fuel" }, heal = true, name = "Your mana against the boss", tip = "Which of you two runs out first.", also = "oom" }
put{ keys = { "mana" }, heal = true, name = "The group's mana", tip = "Everybody who drops under half.", also = "healers party" }
put{ keys = { "notches" }, rare = true, heal = true, name = "Lines on your mana", tip = "One line for each big heal it still holds. Off: one smooth bar.", also = "segments notches ticks smooth" }
at("combat", "Your heals")
put{ keys = { "bounce", "fxvigil", "fxmend", "fxpoh", "fxwild" }, heal = true, name = "Who your group heal hit", tip = "A line or a glow on every box it healed.", also = "path arc prayer wild growth" }
put{ keys = { "jmp" }, heal = true, rare = true, name = "Chain Heal average", tip = "How many people it hits this fight, out of 3.", also = "jumps" }
put{ keys = { "crit" }, look = true, heal = true, rare = true, name = "Your next spell will crit", tip = "The Revelation weapon enchant.", also = "proc" }
at("combat", "The dead")
put{ keys = { "rez" }, name = "Click a dead person to revive", tip = "Their box lights up when you can.", also = "resurrect res rebirth" }
put{ keys = { "reslist" }, with = "rez", sub = true, name = "Who to revive first", tip = "Hold Shift over your revive button.", also = "resurrect res" }

-- all the sounds on one page (his pick) ---------------------------
--- The cues whose sound is asked together: your class's and your proc, then what stands on somebody else.
local function cues(want) local out = {} for _, k in ipairs(CU.Shown()) do if want(CU.BY[k]) then out[#out + 1] = k end end return out end
local function yours() return cues(function(q) return q.kind == "middle" or q.key == "crit" end) end
local function theirs() return cues(function(q) return q.cat == "DEBUFFS" or q.kind == "square" end) end
local function spoken() return cues(function(q) return q.key ~= "hell" end) end
local function words(list) return function() local out = {} for i, o in ipairs(list) do out[i] = { o.id, o.name } end return out end end
local function sounds(of)
    return function(id) for _, k in ipairs(of()) do CU.SetSound(k, id) end CU.Play(id) end
end
at("sound", "Sounds")
put{ keys = { "buffsound" }, opt = "buffsound", both = true, name = "A buff of yours is gone", tip = "Works in the middle of a fight.", also = "water shield drops alarm" }
put{ key = "buffsoundid", opt = "buffsoundid", both = true, sub = true, own = true, name = "Which sound", tip = "One of the game's, or type a sound id.", also = "drops alarm id",
    says = function() return (NS.SA.Word():gsub("^Sound: ", "")) end, act = function(line) NS.SA.TogglePick(line) end }
put{ key = "cuesound", heal = true, name = "Your best next heal", tip = "When somebody new is marked. You hear it as you pick.", also = "cue riptide swiftmend", some = yours,
    pick = words(CU.SOUNDS), get = function() return same(yours(), CU.Sound) end, set = sounds(yours) }
put{ key = "debuffsound", name = "A debuff on somebody", tip = "You hear it as you pick.", also = "cue cure dispel", some = theirs,
    pick = words(CU.SOUNDS), get = function() return same(theirs(), CU.Sound) end, set = sounds(theirs) }
put{ keys = { "bsound" }, heal = true, name = "Chain Heal", tip = "A fanfare when all three crit, a buzzer when it healed only one.", also = "bounce" }
at("sound", "Voice")
put{ key = "voice", name = "Say the spell out loud", tip = "Your computer's voice, for whatever is marked on a box.", also = "tts speak speech cue", some = spoken,
    pick = { { "off", "Off" }, { "spell", "The spell" }, { "name", "The spell and who" } }, get = function() return same(spoken(), CU.Voice) end,
    set = function(v) for _, k in ipairs(spoken()) do CU.SetVoice(k, v) end CU.Speak(CU.BY[spoken()[1]], v, "Tin") end }
put{ keys = { "hellvoice" }, heal = true, rare = true, name = "Say Hellfire", tip = "When a warlock's box catches fire.", also = "tts" }

-- our other addons: what passes between us, only what really does ---
at("connected", "BiS>OS, the phone")
local function phone() local A = rawget(_G, "BiSToolsAPI") return type(A) == "table" and A.major == 1 end
local function linked() return phone() and "Linked" or "Not here" end
put{ key = "osbg", own = true, name = "Battleground scoreboard", says = linked, tip = "Gives us your side's best healer and killer. The switch stands in Layout: press.", also = "phone os link pvp mvp", act = function() TB.Go(TB.BY.pvpmvp) end }
put{ key = "ostotems", with = "totems", own = true, name = "Totem sets", says = linked, tip = "The phone's totem page sends a set to the buttons here.", also = "phone os link combo" }
put{ key = "osfood", own = true, name = "Food and the raid list", says = linked, tip = "Which food to eat now, and what your raid wants you to carry.", also = "phone os link consumables" }
at("connected", "Other people's BiS> addons")
local function comm() local L = rawget(_G, "LibBiSComm") return type(L) == "table" and L.Enabled and L.SetEnabled and L or nil end
put{ key = "channel", own = true, both = true, when = comm, name = "Talk to them", tip = "A hidden addon channel, never chat. Off: silent and deaf.", also = "channel comm share sync",
    get = function() return comm():Enabled() end,
    set = function(on) local L = comm() L:SetEnabled(on) if on and L.Hi then pcall(L.Hi, L) end if NS.Comm then NS.Comm.Save() end end }
put{ key = "commshare", own = true, both = true, sub = true, when = function() local L = comm() return L and L.Sharing and L.SetSharing end, name = "Share where I am", tip = "On your guild's BiS> maps.", also = "map location guild",
    get = function() return comm():Sharing() end, set = function(on) comm():SetSharing(on) if NS.Comm then NS.Comm.Save() end end }

at("general", "This addon")
put{ opt = "shown", own = true, both = true, name = "Show the frames", tip = "Off: nothing is drawn and nothing is clicked.", also = "hide enable disable turn off", get = optGet("shown"), set = optSet("shown") }
put{ opt = "minimap", own = true, both = true, name = "Minimap button", tip = "/bish opens this window too.", also = "icon hide", get = optGet("minimap"), set = optSet("minimap") }
put{ keys = { "bb" }, rare = true, name = "Fight recorder", tip = "The black box under the frames.", also = "blackbox log" }
at("general", "Start over")
put{ opt = "setup", own = true, name = "Set it up again", says = "Start", tip = "The questions from the first time, on pretend people. Your data stays.", also = "onboarding wizard first", act = function() TB.Close() NS.DO.setup() end }
put{ key = "reset", own = true, name = "Everything back to normal", says = "Reset", tip = "Everything on, as it comes. Your clicks, your trinkets and your buff list stay.", also = "default factory",
    lines = function(out) out[#out + 1] = { kind = "option", name = "Yes, put it all back", act = function() TB.open = nil TB.Reset() return "Everything is back to normal." end } end }
at("general", "Share")
put{ key = "export", own = true, name = "Copy my settings", says = "Copy", tip = "One line, for a friend or your other character. Your clicks and trinkets are not in it.", also = "export profile import string cues",
    act = function() TB.ShareShow("export") end }
put{ key = "import", own = true, name = "Paste a friend's", says = "Paste", tip = "It takes the place of yours. Copy yours first.", also = "import profile string cues", act = function() TB.ShareShow("import") end }

function TB.Reset()
    TB.KeepMix()
    RD.SwReset()
    YO.Reset()
    radar().simple = nil
    local c = CU.DB()
    c.look, c.sound, c.voice = {}, {}, {}
    NS.TP.SetGround("all") NS.DH.SetLook(NS.DH.LOOKS[1].key)
    for _, s in ipairs(RD.SW) do if s.layout and radar().sw then radar().sw[s.key] = nil end end
    RI.Mine(true).selfrow, RI.Mine(true).toprow = nil, nil
    for _, o in ipairs(RI.OPTS) do RI.Set(o[1], o[3][1][1]) end
    CU.Apply()
    return RD.SwApply()
end

-- ------------------------------------------------------------------ classic: the old frames' own rows, until they go
--- What has an entry in the list, or needs none.
TB.GONE = { tablet = "this window", cells = "its three boxes stand here one by one", flash = "the new frames always say it" }
TB.HEADS = { frames = "Classic: the frames", look = "Classic: how it looks", layout = "Classic: groups", cells = "Classic: more boxes", now = "Classic: buttons for right now", buffs = "Classic: buff buttons" }
TB.NAMES = { dress = "Dark colours", flash = "Flash when they are out of sight" }
local function old(o)
    local l = { key = "opt:" .. o.key, name = TB.NAMES[o.key] or first(o.label), tip = o.help }
    if o.kind == "toggle" then
        l.kind, l.get, l.set = "switch", function() return o.get(NS.DB()) and true or false end, function(on) o.set(NS.DB(), on) end
    elseif o.kind == "seg" then
        local now, n = o.get(NS.DB()), 0
        for i, v in ipairs(o.values) do if v == now then n = i end end
        l.kind, l.says, l.act = "choice", first(tostring(now)), function() o.set(NS.DB(), o.values[n % #o.values + 1]) end
    else
        l.kind, l.says = "step", first(tostring(o.show and o.show(NS.DB()) or o.get(NS.DB())))
        l.by = function(n) o.set(NS.DB(), math.max(o.min, math.min(o.max, math.floor((o.get(NS.DB()) + n * o.step) / o.step + 0.5) * o.step))) end
    end
    return l
end
--- Its rows: everything the options window has that no entry shows on classic. The number, the colour, the ring and the mouse light are classic's own there.
function TB.Classic(out)
    for _, s in ipairs(NS.CFG.Entries()) do
        local lines = {}
        if s.switch and TB.HEADS[s.key] and s.key ~= "frames" then
            lines[1] = { kind = "switch", key = "sec:" .. s.key, name = "On", tip = s.desc, get = function() return s.switch.get() and true or false end, set = function(on) s.switch.set(on) end }
        end
        for _, o in ipairs(s.options or {}) do
            local e = TB.ByOpt(o.key)
            if TB.HEADS[s.key] and o.key ~= "tablet" and not (e and (e.both or o.kind == "button")) then lines[#lines + 1] = old(o) end
        end
        if #lines > 0 then out[#out + 1] = head(TB.HEADS[s.key]) for _, l in ipairs(lines) do out[#out + 1] = l end end
    end
    return out
end
function TB.ByOpt(key) for _, e in ipairs(TB.CAT) do if e.opt == key then return e end end end

-- ------------------------------------------------------------------ what is shown
--- What you play: "heal", "damage" or "tank". Only the healing frames are built, so everybody heals here. When the other two stand, this follows your spec by itself
--- and each keeps its own settings (Arn's pick, 29 Dec); entries for them carry `damage` or `tank` as the healer's carry `heal`.
function TB.Role() return "heal" end
local function swOf(k) for _, s in ipairs(RD.SW) do if s.key == k then return s end end end
--- Is that switch (or cue) one you can use?
function TB.Mine(k)
    if CU.BY[k] then return CU.ForMe(k) end
    if k == "hellvoice" then return CU.ForMe("hell") end
    local s = swOf(k)
    return s ~= nil and RD.SwInList(s) and true or false
end
local function mine(e) local out = {} for _, k in ipairs(e.keys) do if TB.Mine(k) then out[#out + 1] = k end end return out end
--- Is that entry for you, now?
function TB.For(e)
    if not RD.Picked() and not e.both then return false end
    if e.heal and TB.Role() ~= "heal" then return false end
    if e.when and not e.when() then return false end
    if e.with and not TB.For(TB.BY[e.with]) then return false end
    if e.some and #e.some() == 0 then return false end
    return not e.keys or #mine(e) > 0
end
--- A switch that stands for several is on while any of them is.
function TB.On(e)
    if e.get and not e.pick then return e.get() and true or false end
    for _, k in ipairs(mine(e)) do if RD.Sw(k) or CU.BY[k] and CU.On(k) then return true end end
    return false
end
function TB.Set(e, on)
    if e.get and not e.pick then return e.set(on) end
    for _, k in ipairs(mine(e)) do if CU.BY[k] then CU.SetOn(k, on) else RD.SetSw(k, on) end end
    if e.keys[1] == "buffsound" and on and not RD.Sw("buffwatch") then RD.SetSw("buffwatch", true) end     -- (nothing is heard of a buff nobody watches)
end
local function picks(e) return type(e.pick) == "function" and e.pick() or e.pick end
--- An entry as lines of the page: itself, and what is open under it.
local function add(out, e)
    local l = { key = e.key, name = e.name, tip = e.tip, sub = e.sub and not e.rare or nil, lit = TB.lit == e.key }
    out[#out + 1] = l
    local under
    if e.pick then
        local now, list, says = e.get(), picks(e), nil
        for _, c in ipairs(list) do if c[1] == now then says = c[2] end end
        l.says = says or e.mix or "Mixed"
        opens(e.key, l)
        under = function()
            for _, c in ipairs(list) do
                out[#out + 1] = { kind = "option", key = e.key .. "=" .. tostring(c[1]), name = c[2], tip = c[3] or e.tip, chips = c[4], on = c[1] == now, act = function() return e.set(c[1]) end }
            end
        end
    elseif e.step then
        l.kind, l.says = "step", e.show(e.get())
        l.by = function(n)
            local s = e.step
            e.set(math.max(s[1], math.min(s[2], (math.floor(e.get() / s[3] + 0.5) + n) * s[3])))
        end
    elseif e.order then l.kind, l.words = "order", e.order()
    elseif e.keys or e.get then
        l.kind, l.get, l.set = "switch", function() return TB.On(e) end, function(on) return TB.Set(e, on) end
        l.says = e.lines and "List" or e.look and "Look" or nil                  -- (the name opens it, the knob turns it)
        if e.lines then opens(e.key, l) under = function() e.lines(out) end
        elseif e.look then
            opens(e.key, l)
            local keys = mine(e)
            local press = l.act
            l.act = function() press() TB.cue = TB.IsOpen(e.key) and keys[1] or nil end
            under = function()
                local now = same(keys, CU.Look)
                for _, o in ipairs(CU.LooksOf(keys[1])) do
                    out[#out + 1] = { kind = "option", key = e.key .. "=" .. o.id, name = #keys > 1 and (o.id == "heal" and "Picture of the heal" or o.id == "buff" and "Picture of the buff") or o.name, on = now == o.id, tip = o.id == "learn" and CU.LearnSays(keys[1]) or "The pretend people wear it.", act = function() for _, k in ipairs(keys) do CU.SetLook(k, o.id) end TB.cue = keys[1] end }
                end
            end
        end
    else
        l.kind, l.says = "choice", type(e.says) == "function" and e.says() or e.says
        if e.lines then opens(e.key, l) under = function() e.lines(out) end else l.act = e.act end
    end
    if under and l.open then
        local from = #out + 1
        under()
        for i = from, #out do out[i].tray = i == from and "first" or true end                       -- (what came out lies deep, under the line that opened it)
    end
end
--- The lines of a page, in order: by heading; what is rare UNDER the key "More settings", never between the lines you had.
function TB.Lines(page)
    if page == "clicks" then return TB.Binds() end
    if page == "find" then return TB.Found(TB.query) end
    local out, was, rare = {}, nil, {}
    local function stand(e)
        if e.head ~= was then out[#out + 1] = head(e.head) was = e.head end
        add(out, e)
    end
    for _, e in ipairs(TB.CAT) do
        if e.page == page and TB.For(e) then if e.rare then rare[#rare + 1] = e else stand(e) end end
    end
    if page == "frames" and not RD.Picked() then TB.Classic(out) end
    if #rare > 0 then
        local open = TB.more[page] and true or false
        out[#out + 1] = { kind = "more", key = "more", open = open, name = open and "Fewer settings" or "More settings (" .. #rare .. ")", tip = "Settings few people touch.",
                          act = function() TB.more[page] = not TB.more[page] or nil TB.open = nil end }
        was = nil
        for _, e in ipairs(open and rare or {}) do stand(e) end
    end
    if #out == 0 then out[1] = { kind = "note", name = "This page is for the new frames." } out[2] = { kind = "note", name = "Pick Simple, Normal or Everything under Frames." } end
    return out
end

-- ------------------------------------------------------------------ the search
--- The names a setting had before (people type what they know).
function TB.Old(e)
    local out = {}
    for _, k in ipairs(e.keys or {}) do for _, s in ipairs({ CU.BY[k] or false, swOf(k) or false }) do if s then out[#out + 1] = s.name end end end
    local o = e.opt and row(e.opt)
    if o then out[#out + 1] = o.label end
    return table.concat(out, " ")
end
--- How well an entry fits what was typed: every word must be the start of one of its words. Its name counts most, then other words for it, then what it says.
function TB.Fits(e, typed)
    local options = {}
    for _, c in ipairs(e.pick and picks(e) or {}) do options[#options + 1] = c[2] end
    local places = { { 9, e.name }, { 5, (e.also or "") .. " " .. TB.Old(e) }, { 2, (e.tip or "") .. " " .. e.head .. " " .. TB.PageWord(e.page) .. " " .. table.concat(options, " ") } }
    local score = 0
    for w in typed:lower():gmatch("[%w']+") do
        local best
        for _, p in ipairs(places) do
            local words = " " .. p[2]:lower():gsub("[^%w']+", " ") .. " "
            if not best and words:find(" " .. w, 1, true) then best = p[1] + (words:find(" " .. w .. " ", 1, true) and 0.5 or 0) end      -- (the whole word a little before the start of one)
        end
        if not best then return 0 end
        score = score + best
    end
    return score
end
function TB.Find(typed)
    local out = {}
    for i, e in ipairs(TB.CAT) do
        local n = TB.For(e) and TB.Fits(e, typed or "") or 0
        if n > 0 then out[#out + 1] = { e = e, n = n, i = i } end
    end
    table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.i < b.i end)
    return out
end
function TB.Found(typed)
    local out = {}
    for i, f in ipairs(TB.Find(typed)) do
        out[i] = { kind = "choice", key = f.e.key, name = f.e.name, next = true, says = TB.PageWord(f.e.page), tip = f.e.tip, act = function() TB.Go(f.e) end }
    end
    if #out == 0 then                                                   -- (a whole sentence: every word of it need not be a setting's)
        local Ask = BiSTheme and BiSTheme.Ask
        for _, f in ipairs(Ask and Ask.Seek and Ask.Seek(typed, 8) or {}) do
            local e = f.x.by == "BiSHealing" and TB.BY[f.x.e.key:sub(5)]
            if e then out[#out + 1] = { kind = "choice", key = e.key, name = e.name, next = true, says = TB.PageWord(e.page), tip = e.tip, act = function() TB.Go(e) end } end
        end
    end
    if #out == 0 then out[1] = { kind = "note", name = "Nothing found. Try another word." } end
    return out
end
--- To that setting: its page, lit, in sight.
function TB.Go(e)
    if e.opens then return TB.Show(e.opens) end                         -- (it has a page of its own)
    if e.rare then TB.more[e.page] = true end
    TB.Show(e.page)
    TB.lit = e.key
    TB.Paint(e.key)
    TB.Say(e.tip)
    return true
end

-- ------------------------------------------------------------------ one line that holds how yours is set (CU.Export carries it, with the cues)
function TB.Share()
    local t = { sw = {}, set = {}, tint = {}, order = RU.TotemOrder() }
    for _, s in ipairs(RD.SW) do if not CU.BY[s.key] and s.key ~= "hellvoice" then t.sw[s.key] = RD.Sw(s.key) end end
    for _, e in ipairs(TB.CAT) do
        if not e.own and not e.some and (e.step or e.pick or e.get and not e.keys) then
            local v = e.get()
            if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then t.set[e.key] = v end
        end
    end
    if YO.Own() then t.own = YO.Own() end
    for _, c in ipairs(TB.COLOURS) do local rgb, yes = YO.Tint(c[1]) if yes then t.tint[c[1]] = { rgb[1], rgb[2], rgb[3] } end end
    return t
end
--- Somebody else's line: only what we know, only in its own range. Answers how many settings it set, or nil + why.
function TB.Take(t)
    if type(t) ~= "table" then return 0 end
    if fight() then return nil, "after the fight" end
    local n, r = 0, radar()
    r.sw, r.simple = type(r.sw) == "table" and r.sw or {}, nil
    local sw, set, tint = type(t.sw) == "table" and t.sw or {}, type(t.set) == "table" and t.set or {}, type(t.tint) == "table" and t.tint or {}
    if type(t.own) == "table" then YO.Set("colour", "own", t.own) end
    for _, e in ipairs(TB.CAT) do
        local v = set[e.key]
        if v ~= nil and not e.own and not e.some then
            if e.step then
                if type(v) == "number" and v == v then e.set(math.max(e.step[1], math.min(e.step[2], v))) n = n + 1 end
            elseif e.pick then
                for _, c in ipairs(picks(e)) do if c[1] == v and not (e.key == "colour" and v == "own") then e.set(v) n = n + 1 end end
            elseif e.get and not e.keys and type(v) == "boolean" then e.set(v) n = n + 1 end
        end
    end
    for _, s in ipairs(RD.SW) do
        local v = sw[s.key]
        if type(v) == "boolean" and not CU.BY[s.key] and s.key ~= "hellvoice" then
            if s.key == "buffwatch" or s.key == "buffsound" or s.key == "selfrow" or s.key == "toprow" then RD.SetSw(s.key, v) else r.sw[s.key] = v end
            n = n + 1
        end
    end
    for _, c in ipairs(TB.COLOURS) do YO.SetTint(c[1], type(tint[c[1]]) == "table" and tint[c[1]] or nil, true) end
    if type(t.order) == "table" then r.bars = type(r.bars) == "table" and r.bars or {} r.bars.totems = { t.order[1], t.order[2], t.order[3], t.order[4] } end          -- (RU.TotemOrder takes only four true ones)
    YO.Again()
    RD.SwApply()
    return n
end

-- ------------------------------------------------------------------ the cue you opened, on a box of the pretend people
--- Its picture or its turning model, or its word.
function TB.CueShow()
    local party = TB.f and TB.f.party
    if not party then return nil end
    local key = TB.cue
    if not key and not party.cue then return nil end
    local c, b = party.cue, party.boxes[3]
    if not c then
        c = { face = CU.Face(b, key, 20) }
        c.back = b:CreateTexture(nil, "ARTWORK", nil, 2)
        c.word = b:CreateFontString(nil, "OVERLAY")
        c.back:SetColorTexture(RU.GROUND[1], RU.GROUND[2], RU.GROUND[3], 1)
        c.back:SetPoint("TOPLEFT", c.word, "TOPLEFT", -4, 2) c.back:SetPoint("BOTTOMRIGHT", c.word, "BOTTOMRIGHT", 4, -2)
        party.cue = c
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

-- ------------------------------------------------------------------ asked from anywhere
--[[ Arn, 30 Dec 2026: "if my cousin wants to change a setting in healing he can query from anywhewere, how do i show riptide on the frames, how can i make this bigger ...
  engine not individaul saved questions". The list above is handed to the family's register (BiSTheme/Ask.lua) as it describes itself: the phone's search line, Shell and the search
  up here find a setting by the words it carries. NO QUESTION IS WRITTEN DOWN ANYWHERE: a setting that is not found gets a better `tip` or `also`, and every line in every addon has it. ]]
local AK = {}
TB.Asked = AK
-- What a thing is also called by people, for a sentence typed anywhere (the window's own search keeps to `also`). Words for the thing itself, never a question.
AK.CALLED = {
    center = "move drag position place somewhere screen unlock lock locked stuck lost corner", groups = "per row column side beside spacing", width = "per row across narrow",
    cures = "cleanse dispel decurse remove poison disease magic curse", kicks = "interrupt kick stop cast", rez = "resurrect resurrection rez res dead raise revive", reslist = "resurrect rez order",
    reset = "start over again default defaults factory undo messed", setup = "start over again first time questions tutorial", export = "send share friend profile same look save layout backup", import = "import load friend profile same look string",
    sparks = "flying floating scrolling combat text pop damage heals numbers screen middle", sparkrow = "pop floating heals over people", sparksize = "numbers pop bigger", mouse = "wheel scroll left right middle click spell bind binds keybind keybinds cast casting",
    pad = "gamepad xbox playstation joystick", edges = "low health flash flashing glow", resbar = "resource hide", num = "percent deficit text", voice = "speak talk tts", cuesound = "volume heal alert ding", buffsound = "alert ding volume",
    hotlook = "hots hot icons riptide", timers = "duration left", eats = "consumables potion flask row", smartlit = "grey dark bright", colour = "class bars", sort = "first order myself own top healers melee ranged", ring = "myself own me find", vip = "first top pin",
    shown = "hide off disable gone", totems = "bar", pets = "hunter warlock", dim = "range alpha transparent far", groundhow = "transparent see through black", roll = "slide motion", bosstimes = "timer timers dbm", height = "taller thick",
}
local function chosen(e) local now = e.get() for _, c in ipairs(picks(e) or {}) do if c[1] == now then return c[2] end end return e.mix or "Mixed" end
function AK.Now(e)
    if e.pick then return chosen(e) elseif e.step then return e.show(e.get()) elseif e.keys or e.get then return TB.On(e) and "on" or "off" end
end
--- To where it stands, the window opened if it is not.
function AK.Go(e)
    if fight() then return { text = "Your settings open after the fight.", ink = "warn" } end
    if not (TB.f and TB.f:IsShown()) and not TB.Toggle(e.page) then return nil end
    TB.Go(e)
    return { text = "", gone = true }
end
local function done(e, was, back)
    if TB.f and TB.f:IsShown() then TB.Paint() end
    return { text = e.name .. ": " .. tostring(AK.Now(e)) .. ".", back = was ~= nil and function() back(was) if TB.f and TB.f:IsShown() then TB.Paint() end end or nil }
end
function AK.List()
    local out = {}
    for _, e in ipairs(TB.CAT) do
        if TB.For(e) then
            local x = { key = "set:" .. e.key, name = e.name, of = "Healing", page = TB.PageWord(e.page) .. " " .. e.head, where = TB.PageWord(e.page) .. ", " .. e.head, tip = e.tip,
                words = { TB.Old(e), e.also or "", AK.CALLED[e.key] or "" }, care = "free", about = function() local now = AK.Now(e) return "Healing, " .. TB.PageWord(e.page) .. (now and ", now " .. now or "") end,
                now = function() return AK.Now(e) end, go = function() return AK.Go(e) end, run = function() return AK.Go(e) end }
            if e.pick then
                local words = {}
                for i, c in ipairs(picks(e) or {}) do words[i] = c[2] end
                x.values = words
                if e.key ~= "colour" and #words > 0 then
                    x.takes, x.care = "choice", "press"
                    x.run = function(v) local was = e.get() for _, c in ipairs(picks(e)) do if c[2] == v then e.set(c[1]) return done(e, was, e.set) end end end
                end
            elseif e.step then
                x.amount = true
                x.by = function(n) local s, was = e.step, e.get() e.set(math.max(s[1], math.min(s[2], (math.floor(was / s[3] + 0.5) + n) * s[3]))) return done(e, was, e.set) end
            elseif (e.keys or e.get) and not e.lines then
                x.takes, x.care = "onoff", "press"
                x.sw = function() return TB.On(e) end
                x.run = function(v)
                    local was = {}                             -- (one line may be several switches: each goes back to what it was)
                    for _, k in ipairs(e.keys and not (e.get and not e.pick) and mine(e) or {}) do was[k] = CU.BY[k] and (CU.On(k) and true or false) or not CU.BY[k] and (RD.Sw(k) and true or false) end
                    local all = TB.On(e)
                    TB.Set(e, v == "on")
                    return done(e, all, function(o) if next(was) == nil then return TB.Set(e, o) end for k, on in pairs(was) do if CU.BY[k] then CU.SetOn(k, on) else RD.SetSw(k, on) end end end)
                end
            end
            out[#out + 1] = x
        end
    end
    return out
end
function AK.Sign()
    local Ask = BiSTheme and BiSTheme.Ask
    if not (Ask and Ask.Sign) then return false end
    Ask.Sign{ owner = "BiSHealing", order = 45, title = "the healing frames", called = "healing frame box boxes deck unitframes raidframes", root = "BiSHealing", go = function() if fight() or not TB.Door(nil, true) then return nil end return { text = "", gone = true } end, list = AK.List }
    if Ask.Hold then Ask.Hold("BiSHealing", function() return NS.DB() end) end
    return true
end
AK.ev = CreateFrame("Frame")
AK.ev:RegisterEvent("PLAYER_LOGIN")
AK.ev:SetScript("OnEvent", AK.Sign)
