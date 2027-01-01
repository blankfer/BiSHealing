--[[
  BiS Healing :: StudioGallery.lua - THE PICTURES FOR THE PAGE (31 Dec 2026).

  Arn: "after the bug hunt is done stage the studio to take pictures of all the things for curseforge". As BiS>OS has them since 25 Dec: what is
  shown stands large in front of a painting out of focus, with a few words beside it. BiS Studio (private, _bisdev/studio) builds the painting, lifts
  the deck or the window over it and makes it as big as its place allows (`set.fit`); this file says what stands there. The stages are Studio.lua's
  own: the real deck, the real windows, people who do not exist, nothing saved. In the game: /studio only gallery
]]
local _, NS = ...
local ST = NS and NS.Studio
if not ST then return end

local WORDS = "BiS> Healing"
local function deck() return NS.RD.frame end
local function window() return NS.TB and NS.TB.f end

--- A shaman of sixty, for the pages that show spells (this character may know none).
ST.BOOKS.GALLERY = {
    ["Healing Wave"] = ST.BOOKS.SHAMAN["Healing Wave"], ["Lesser Healing Wave"] = ST.BOOKS.SHAMAN["Lesser Healing Wave"],
    ["Chain Heal"] = ST.BOOKS.SHAMAN["Chain Heal"], ["Riptide"] = ST.BOOKS.SHAMAN["Riptide"], ["Ancestral Spirit"] = ST.BOOKS.SHAMAN["Ancestral Spirit"],
    ["Cure Poison"] = ST.BOOKS.SHAMAN["Cure Poison"], ["Cure Disease"] = ST.BOOKS.SHAMAN["Cure Disease"], ["Nature's Swiftness"] = { 16188 },
    ["Mana Tide Totem"] = ST.BOOKS.SHAMAN["Mana Tide Totem"], ["Earth Shock"] = ST.BOOKS.SHAMAN["Earth Shock"],
    ["Water Breathing"] = ST.BOOKS.SHAMAN["Water Breathing"], ["Water Walking"] = ST.BOOKS.SHAMAN["Water Walking"],
}
ST.BINDS = { left = "Healing Wave(Rank 10)", right = "Chain Heal(Rank 3)", middle = "Nature's Swiftness+Healing Wave(Rank 10)", wheelup = "Lesser Healing Wave(Rank 6)", wheeldown = "Riptide",
    ["shift-left"] = "Healing Wave(Rank 1)", ["shift-right"] = "Chain Heal(Rank 1)", ["ctrl-left"] = "Cure Poison", ["ctrl-right"] = "Cure Disease", ["alt-left"] = "Ancestral Spirit(Rank 5)" }

--- The one window on a page, over the pretend shaman's deck. What it reads is put back by ST.Clear, its page by ST.PageBack.
local function page(key, more)
    local f, why = ST.Class("SHAMAN")
    if not f then return nil, why end
    NS.asBook = ST.Book("GALLERY")
    NS.FM.BookChanged()
    if more then more() end
    local TB = NS.TB
    if not ST.pageWas then ST.pageWas = { TB.page, TB.more } end
    TB.more, TB.mod, TB.got, TB.open, TB.cue = {}, "", nil, nil, nil
    if not TB.Show(key) then return nil, "no glass in the game" end
    return TB.f
end
function ST.PageBack()
    local was, TB = ST.pageWas, NS.TB
    if not (was and TB) then return end
    ST.pageWas = nil
    TB.Close()
    TB.page, TB.more, TB.got = was[1], was[2], nil
end

--- A spell's picture by its number: the game gives none by name for a spell this character does not know (31 Dec: a page of red question marks).
function ST.PageIcon(cast)
    local _, _, heal = NS.FM.Front(cast)
    local ids = ST.BOOKS.GALLERY[NS.FM.Split(heal or cast)]
    local ok, tex = pcall(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture or function() end, ids and ids[1])
    return ok and ids and tex or nil
end
--- Your mana on a picture: the studio's character may have none at all, and then the deck says 0% and frames every mana button in red.
ST.MANA = 72
function ST.PaintMana()
    local g, s, C = NS.RD.gauge, NS.RU and NS.RU.strip, NS.RU and NS.RU.MANA
    if not g then return false end
    for _, b in pairs({ g.mana, g.ruler, s and s.trail }) do b:SetMinMaxValues(0, 100) b:SetValue(ST.MANA) end
    if C then g.mana:SetStatusBarColor(C[1], C[2], C[3], 1) end
    if s and s.on and s.pct.on then s.pct:SetText(ST.MANA .. "%") end
    return true
end

local function binds()
    local FM = NS.FM
    ST.Swap(NS.TB, "Icon", ST.PageIcon)
    ST.Swap(FM, "Get", function(mod, key) return ST.BINDS[(mod or "") .. key] end)
    for _, k in ipairs({ "Set", "Clear" }) do ST.Swap(FM, k, function() return nil, "studio" end) end
end
ST.CARRIED = { [20503] = 0, [11832] = 412, [19950] = 0, [18820] = 0, [19395] = 0, [17064] = 64 }          -- (id = seconds it still cools down)
local function trinkets()
    local TR = NS.TR
    ST.Swap(TR, "Worn", function(slot) return ST.WORN[slot] end)
    ST.Swap(TR, "Owned", function() return { 20503, 11832, 19950, 18820, 19395, 17064 } end)
    ST.Swap(TR, "List", function(slot) return slot == 13 and { 20503, 19395, 17064 } or { 19950, 18820, 11832 } end)
    ST.Swap(TR, "Name", function(id) return ST.ITEMS[id] end)
    ST.Swap(TR, "Icon", function(id) return ST.ItemIcon(id) end)
    ST.Swap(TR, "Where", function(id) return ST.CARRIED[id] and "bag" or nil, 0, id end)
    ST.Swap(TR, "Left", function(id) return ST.CARRIED[id] or 0 end)
    ST.Swap(TR, "Set", function() return 1 end)
    ST.Swap(TR, "HasSet", function(n) return n <= 3 end)
    for _, k in ipairs({ "Check", "Equip", "Pick", "SetIn", "Move" }) do ST.Swap(TR, k, function() return false end) end
end

--- { id, painting, the words, the line under them, the caption, the stage, where the words stand, what is lifted }
--- Only the deck itself: no bar for a buff this character lacks, and the mini action bars only on the picture that is about them (`bars`).
local function onDeck(stage, bars)
    return { hold = deck, stage = function()
        if NS.RI then ST.Swap(NS.RI, "Want", function() return false end) end
        if NS.TP then ST.Swap(NS.TP, "On", function() return false end) end
        ST.Swap(NS.RD, "PaintMana", ST.PaintMana)
        ST.Swap(NS.RD, "AttnCurve", function() return nil end)
        if not bars then
            local sw = {}
            for k, v in pairs(ST.SW) do sw[k] = v end
            sw.tools, sw.totems, sw.timers = false, false, false
            ST.Swap(ST, "SW", sw)
        end
        local f, why = stage()
        if f then NS.RD.PaintMana() NS.RD.PaintQuiet() end                  -- (the deck stood before: what it said of your real mana goes)
        return f, why
    end }
end
ST.GALLERY = {
    { "01-party", "road", "Heal the box, not the face", "Health, mana, what is on its way. One click on a box and the heal goes there.",
      "The deck with a party: health in class colours, mana beside the name, heals on their way, and a click on any box heals that person.",
      onDeck(function() return ST.Deck("party", { resbar = true }) end) },
    { "02-raid", "camp", "Names you can read", "Tanks first, healers last. Twenty or forty, it stays in order and leaves no gaps.",
      "The deck in a raid of twenty: tanks on top, every name readable, and a red edge on whoever is about to die.",
      onDeck(function() ST.Swap(ST, "sort", "smart") return ST.Deck("raid", { resbar = true, tanktgt = true }) end), "right" },
    { "03-cure", "fire", "It lights, you press", "Somebody needs a cure, a cast needs stopping: the bar under them turns into the button.",
      "When somebody can be cured, or the one they fight is casting, the whole bar under them becomes the button for it.",
      onDeck(function() return ST.Lit("party", "one", true) end) },
    { "04-next-hit", "snow", "Who gets hit next", "The line counts down to the boss's next hit. The green mark is when to start your heal.",
      "A line over the boxes counts to the boss's next hit, with a mark for the moment to start your heal.",
      onDeck(function() return ST.Tempo("party", "swing") end), "right" },
    { "05-hots", "herbs", "Every heal, with its time", "How long it still runs, on the person who has it.",
      "Your heals over time on the boxes of the people who have them, each with the time it still runs. Here a druid's.",
      onDeck(function() return ST.Class("DRUID") end) },
    { "06-bars", "totems", "Your buttons, right there", "Totems, trinkets, mana and what to do in trouble, right under the boxes.",
      "The mini action bars: your totems, your trinkets and your mana buttons under the boxes, each with its time.",
      onDeck(function() return ST.ShamanDeck() end, true), "right" },
    { "07-clicks", "orc", "Drag a spell to a click", "Seven places, and again with Shift, Ctrl and Alt. Your own list for friend and foe.",
      "Your clicks: drag a spell from the drawer onto a mouse button. Nature's Swiftness can go in front of a heal.",
      { stage = function() return page("clicks", binds) end, hold = window } },
    { "08-trinkets", "hoard", "Trinkets that take turns", "Put them in order. Out of a fight the first one that is ready goes on.",
      "Your trinkets in the order you want them, for both places, with five sets to keep. Out of a fight the first ready one goes on.",
      { stage = function() return page("trinkets", trinkets) end, hold = window }, "right" },
    { "09-numbers", "fly", "Your heals, where they land", "The number pops under the person who got it. Big ones get a star.",
      "Combat text under the people themselves: your heal, the hit they took, and the one that missed.",
      onDeck(function() return ST.Sparks("party") end) },
    { "10-battleground", "ship", "Who everybody is on", "In a battleground each box says who that person fights, and how hurt the enemy is.",
      "In a battleground: whom each of your people fights, the enemy most of them are on in gold, and who of yours is being jumped.",
      onDeck(function() ST.Swap(ST, "FOE", { name = "Skarn", hp = 64, foe = true }) return ST.Whom("party") end), "right" },
    { "11-window", "camp", "One window for all of it", "Say how much you want to see. Type a word and the setting comes to you.",
      "Everything in one window: how the deck looks, what it shows, your clicks, your buffs, the sounds. And a search.",
      { stage = function() return page("frames") end, hold = window } },
}

local shots = ST.Shots
--- The old list, then the page's pictures.
function ST.Shots()
    local out = shots()
    for _, g in ipairs(ST.GALLERY) do
        local how = g[6]
        out[#out + 1] = { id = "gallery-" .. g[1], title = g[3], caption = g[5], files = { "StudioGallery.lua", "Studio.lua" }, wait = ST.WAIT, Stage = how.stage,
            Clear = function() ST.PageBack() ST.Clear() NS.RD.PaintMana() end,
            set = { art = g[2], head = g[3], sub = g[4], side = g[7], brand = WORDS, icon = "tablet", fit = true, hold = how.hold } }
    end
    return out
end
