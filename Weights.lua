--[[ WHAT YOUR SPEC LIKES (28 Dec 2026, Arn: "a brand new player ... we see our class, we see our spec, we give it weights ... so if they
  don't have add-ons [that] feed them the data, they still won't be totally helpless").
  No list of items: one short table says what each way of playing likes, and the item's own words say what it gives. So it works at any
  level and with an item nobody has seen yet. BiS>OS's raid lists win where they are installed (Consumes row, Bars.lua's asker).
  WT.Read(words) -> { heal = 40 } ...      what an item gives, out of the game's description (English; else the game's own stat names)
  WT.Score(gives, likes) -> number         how much that is worth to a way of playing
  WT.Pick(items, likes, skip) -> { ids }   the ones worth a button, in the row's order
  Checked by hiding the raid lists and letting the weights choose (dev/weights.py, 28 Dec): 70% of the lists' rows met with no list at
  all, the healers 80 to 100%; most of the rest is a better or an equal item. ]]
local _, NS = ...
local WT = {}
NS.WT = WT

-- a point of each, in the same coin; percent for crit; mana = given back at once, maxmana = a bigger bar, mp5 = every five seconds
WT.LIKES = {
    heal = { heal = 1, mp5 = 3, mana = 0.05, maxmana = 0.03, spi = 0.8, int = 0.7, crit = 9, sta = 0.1, health = 0.01, life = 0.01 },
    spell = { spell = 1, mp5 = 1.2, mana = 0.04, maxmana = 0.012, int = 0.5, spi = 0.2, crit = 9, sta = 0.1, health = 0.01, life = 0.01 },
    str = { str = 2, ap = 1, agi = 1.1, crit = 14, weapon = 4, phys = 4, rage = 0.5, sta = 0.2, health = 0.015, life = 0.01, armor = 0.005 },
    agi = { agi = 2.2, ap = 1, str = 1, crit = 14, weapon = 4, phys = 4, energy = 0.4, poison = 0.5, sta = 0.2, health = 0.015, life = 0.01 },
    tank = { sta = 2, health = 0.1, armor = 0.06, agi = 1, str = 1, ap = 0.3, crit = 3, weapon = 3, rage = 0.4, life = 0.02 },
}
local L = WT.LIKES
local function with(base, more)
    local t = {}
    for k, v in pairs(base) do t[k] = v end
    for k, v in pairs(more) do t[k] = v end
    return t
end
-- class -> the three talent trees, left to right (NS.SPEC.Mine's second answer)
WT.SPECS = {
    WARRIOR = { L.str, L.str, L.tank },
    PALADIN = { L.heal, with(L.tank, { spell = 0.8, holy = 0.8, mp5 = 1, mana = 0.03, int = 0.3, rage = 0 }), with(L.str, { spell = 0.5, holy = 0.6, mana = 0.03, mp5 = 0.5, rage = 0 }) },
    HUNTER = { with(L.agi, { mana = 0.03, mp5 = 2, int = 0.4, energy = 0, poison = 0, str = 0 }) },
    ROGUE = { L.agi, L.agi, L.agi },
    PRIEST = { L.heal, L.heal, with(L.spell, { shadow = 1 }) },
    SHAMAN = { with(L.spell, { nature = 1, fire = 0.6 }), with(L.str, { spell = 0.4, nature = 0.5, mana = 0.03, mp5 = 1.5, int = 0.4, rage = 0 }), L.heal },
    MAGE = { with(L.spell, { fire = 0.5, frost = 0.8 }), with(L.spell, { fire = 1 }), with(L.spell, { frost = 1 }) },
    WARLOCK = { with(L.spell, { shadow = 1, fire = 0.6 }) },
    DRUID = { with(L.spell, { nature = 1 }), with(L.agi, { str = 2, mana = 0.02, mp5 = 0.5, poison = 0, rage = 0.4 }), L.heal },
}
WT.LEAST = 4                                          -- worth less than this: no button
WT.MANY = { potion = 3, rune = 2, elixir = 5 }                  -- so many of these at most; one of every other kind
WT.ORDER = { "potion", "rune", "weapon", "food", "water", "bandage", "elixir", "flask" }

--- What you like: by class and talent tree (1..3); a class with no answer for the tree yet = its first.
function WT.Likes(class, tree)
    local s = WT.SPECS[class or ""]
    return s and (s[tree or 1] or s[1]) or nil
end

local STAT = { str = "strength", agi = "agility", sta = "stamina", spi = "spirit", int = "intellect", ap = "attack power", armor = "armor" }
local SCHOOL = { fire = true, frost = true, shadow = true, nature = true, holy = true, arcane = true }
-- the game's own names of the plain stats, for a client that is not in English
local OWN = { str = "ITEM_MOD_STRENGTH_SHORT", agi = "ITEM_MOD_AGILITY_SHORT", sta = "ITEM_MOD_STAMINA_SHORT", spi = "ITEM_MOD_SPIRIT_SHORT",
    int = "ITEM_MOD_INTELLECT_SHORT", ap = "ITEM_MOD_ATTACK_POWER_SHORT", spell = "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT", heal = "ITEM_MOD_SPELL_HEALING_DONE_SHORT" }

local function near(text, word)                       -- the number after a word, else the one before it
    local a, b = text:find(word, 1, true)
    if not a then return nil end
    return tonumber(text:sub(b + 1, b + 30):match("^[^%d%.]-(%d+)")) or tonumber(text:sub(math.max(1, a - 12), a - 1):match("(%d+)%D-$"))
end

--- What an item gives, from its words. An empty table = nothing it knows.
function WT.Read(words)
    local out = {}
    if type(words) ~= "string" then return out end
    local locale = GetLocale and GetLocale() or "enUS"
    if locale ~= "enUS" and locale ~= "enGB" then
        for k, g in pairs(OWN) do
            local w = _G[g]
            if type(w) == "string" and w ~= "" then out[k] = near(words, w) end
        end
        return out
    end
    local t = words:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("(%d),(%d)", "%1%2")
    local fed = t:find("well fed", 1, true)
    if fed then t = t:sub(fed) end                    -- (what a meal gives you, not the health while you eat it)
    t = t:gsub("but decreases.-%.", "%."):gsub("at the cost of.-%.", "%."):gsub("while in [^%.]*%.", "%."):gsub("[^%.]*against [^%.]*%.", "%.")
    local function add(k, n) n = tonumber(n) if n and n > 0 and not out[k] then out[k] = n end end
    for k, w in pairs(STAT) do add(k, t:match(w .. "[%a ]- by (%d+)") or t:match("(%d+) " .. w)) end
    add("crit", t:match("critical[%a ]- by (%d+)%%") or t:match("critically hit by (%d+)") or t:match("critical[%a ]-by (%d+)%%"))
    add("heal", t:match("healing[%a ]- by up to (%d+)") or t:match("(%d+) healing power") or t:match("healing[%a ]- by (%d+)"))
    local school, n = t:match("spell (%a+) damage by up to (%d+)")
    if not school then school, n = t:match("(%a+) spell damage by up to (%d+)") end
    if not school then school, n = t:match("(%a+) spells[%a ]- by up to (%d+)") end
    if school and SCHOOL[school] then add(school, n)
    else add("spell", t:match("spell damage[%a ]- by up to (%d+)") or t:match("spell damage by (%d+)") or t:match("(%d+) spell damage") or t:match("magical spells[%a ]- by up to (%d+)")) end
    add("mp5", t:match("(%d+) mana[%a ]- every 5 sec"))
    if not out.mp5 then
        add("water", not fed and t:match("restores (%d+) mana over"))
        if not out.water then add("mana", not fed and (t:match("restores (%d+) mana") or t:match("restores (%d+) to %d+ mana"))) end
    end
    add("maxmana", t:match("maximum mana by (%d+)"))
    add("health", t:match("maximum health by (%d+)") or t:match("(%d+) maximum health"))
    if not t:find("while eating", 1, true) then add("life", t:match("restores (%d+) health") or t:match("restores (%d+) to %d+ health") or t:match("restores (%d+) life")) end
    add("bandage", t:match("^heals (%d+) damage"))
    add("energy", t:match("restores (%d+) energy"))
    if t:find("increases rage by", 1, true) then out.rage = tonumber(t:match("increases rage by (%d+)")) or 1 end      -- (a warrior's, whatever the number)
    add("weapon", t:match("weapon damage by (%d+)") or t:match("damage of a blunt weapon by (%d+)"))
    add("phys", t:match("physical damage by (%d+)"))
    if t:find("^coats a weapon with poison") then out.poison = tonumber(t:match("(%d+) nature damage")) or 20 end
    return out
end

--- What that is worth, and the stat that gives most of it.
function WT.Score(gives, likes, skip)
    local sum, top, best = 0, 0, nil
    local other, mine = false, false                  -- (crit goes with the stat beside it: a healer has nothing of a Mongoose)
    for k in pairs(gives) do if k ~= "crit" then other, mine = true, mine or (likes[k] or 0) > 0 end end
    for k, n in pairs(gives) do
        local v = n * (likes[k] or 0)
        if k == "crit" and other and not mine then v = 0 end
        if skip and skip[k] then v = 0 end
        sum = sum + v
        if v > top or (v == top and v > 0 and k < best) then top, best = v, k end
    end
    return sum, best
end

--- What kind of thing it is: by the game's item class, and by what it does.
function WT.Kind(class, sub, words, gives)
    local w = type(words) == "string" and words:lower() or ""
    if gives.water then return "water" end
    if gives.bandage then return "bandage" end
    if gives.weapon or gives.poison or w:find("target weapon", 1, true) or w:find("^imbue") then return "weapon" end
    if class == 0 and sub == 3 then return "flask" end
    if class == 0 and sub == 5 and w:find("well fed", 1, true) then return "food" end
    if class == 0 and sub == 1 then return "potion" end
    if gives.mana or gives.energy or gives.life then return "rune" end
    if class == 0 or class == 12 or class == 7 then return "elixir" end
    return nil
end

--- The ones worth a button, in the row's order. items = { { id, class, sub, words }, ... }; skip = { int = true } when somebody already
--- gives you that stat and the two do not add up. Of two that do the same, the better one.
function WT.Pick(items, likes, skip)
    if not likes then return {} end
    local by, mana = {}, (likes.mana or 0) > 0
    for _, it in ipairs(items) do
        local g = WT.Read(it.words)
        local kind = WT.Kind(it.class, it.sub, it.words, g)
        local s, what = WT.Score(g, likes, skip)
        if kind == "water" then s, what = mana and g.water or 0, "water" elseif kind == "bandage" then s, what = g.bandage, "bandage" end
        local not_yours = (g.rage and (likes.rage or 0) == 0) or (g.energy and (likes.energy or 0) == 0)      -- (rage for a rogue)
        if kind and s >= WT.LEAST and what and not not_yours then
            by[kind] = by[kind] or {}
            table.insert(by[kind], { id = it.id, s = s, what = what, kind = kind })
        end
    end
    local out = {}
    for at, kind in ipairs(WT.ORDER) do
        local list, seen, n = by[kind] or {}, {}, 0
        table.sort(list, function(a, b) if a.s ~= b.s then return a.s > b.s end return a.id < b.id end)
        for _, r in ipairs(list) do
            if n < (WT.MANY[kind] or 1) and not seen[r.what] then
                seen[r.what], n = true, n + 1
                r.rank = at * 1e6 - r.s                -- (its place, whatever else comes or goes)
                out[#out + 1] = r
            end
        end
    end
    return out
end
