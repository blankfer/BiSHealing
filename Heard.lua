--[[
  BiSHealing / Forever :: Heard.lua (NS.HR) - SOUNDS BY HAND (2 Jan 2027).

  Arn, 2 Jan: "drag and drop what we want to shop and then we can drag and drop the sounds on top of them, one of the will be voice
  {name} {spell}"; "search bar so we can look for all buffs and debuffs"; "if we drag and drop and item itll try and identidfy what
  buff or debuff it does". This file is what stands behind that page, whatever the page looks like: no window in here.

  ONE ENTRY = one buff or debuff, and what is heard when it lands (or goes): a CLIP, the SPELL said, the NAME of who has it. One of
  each, the words in the order they were put.

  WHO MAKES THE NOISE
  - The clip: the GAME (C_UnitAuras.AddAuraSound, per spell number and person). It hears what it hides from us, so a clip works in the
    middle of a fight. It can only be set up outside one (HR.Shut), and it cannot wait for anything: so the clip is always first.
  - The words: your computer's voice. We have to know that it landed and on whom. Three ways: the game tells us (UNIT_AURA with a plain spell
    number: outside fights, and the few it never hides); YOU cast it (your own casts stay open in a fight: HR.Mine); or one of ours works it
    out (Hellfire by its fire ticks, the best next heal: Cues.lua asks HR.Words). Anybody else's buff in a fight: the clip, no words.
    HR.Fight(name) says which, so the page never promises more.
  Nothing here looks at a hidden value: one that comes is left alone.

  ONE PLACE (Arn, 2 Jan: "fold in a lot of other settings, so there's no more duplicates"). What is no buff stands beside them as a MOMENT
  (HR.MOMENTS: your best next heal, a buff of yours is gone, three Chain Heal crits). What was picked on the old pages comes over once
  (HR.Fold); from then on the cues make no sound of their own. The old cues window writes through (HR.FromCue) until it goes.

  COST: no entry = no event, no sound set up, and the books stay two strings. The search reads the names of 8,815 spells once, HR.SLICE a
  frame, and only when somebody opens it.
]]
local _, NS = ...
NS = NS or {}
local HR = {}
NS.HR = HR

HR.MOST = 24                                                  -- entries
HR.SET = 1500                                                 -- sounds handed to the game at most (numbers of a spell x people)
HR.SLICE = 300                                                -- names read per frame while the search fills
HR.EVERY = 5                                                  -- seconds before the same spell on the same person is said again (the game's own most for clips)
HR.WHO = { { "all", "Everybody" }, { "me", "Only me" }, { "tank", "Tanks" } }
HR.WHEN = { { "on", "When it lands" }, { "off", "When it is gone" } }
HR.ids = {}                                                   -- what the game gave back for each sound set up

local function fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function plain(v) if v == nil or (NS.Secret and NS.Secret(v)) then return nil end return v end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return nil end
    return plain(a), plain(b), plain(c)
end
local function nameOf(id) return (ask(C_Spell and C_Spell.GetSpellName or GetSpellInfo, id)) end
function HR.Icon(id) return (ask(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture, id)) end

-- ------------------------------------------------------------------ the books
--- Every buff and debuff the game shows: { number = "buff" or "debuff" }, and the numbers in order. Unfolded once, when first asked.
function HR.Book()
    if HR.book then return HR.book, HR.nums end
    local book, nums, at = {}, {}, 0
    for _, part in ipairs((NS.AuraBook or {}).steps or {}) do
        for step, bad in part:gmatch("(%d+)(!?)") do
            at = at + tonumber(step)
            book[at] = bad == "!" and "debuff" or "buff"
            nums[#nums + 1] = at
        end
    end
    HR.book, HR.nums = book, nums
    return book, nums
end
--- The names, read a slice at a time: true when all are there. `all` = in one go.
function HR.Fill(all)
    if HR.full then return true end
    local book, nums = HR.Book()
    HR.by, HR.list, HR.at = HR.by or {}, HR.list or {}, HR.at or 0
    local last = all and #nums or math.min(#nums, HR.at + HR.SLICE)
    for i = HR.at + 1, last do
        local id = nums[i]
        local n = nameOf(id)
        if type(n) == "string" and n ~= "" then
            local e = HR.by[n]
            if not e then
                e = { name = n, low = n:lower(), id = id, ids = {}, kind = book[id] }
                HR.by[n] = e
                HR.list[#HR.list + 1] = e
            end
            e.ids[#e.ids + 1] = id
        end
    end
    HR.at = last
    HR.full = last >= #nums
    return HR.full
end
--- What is typed, found among the names: whole beginnings first, then beginnings of a word, then anywhere. At most `most`.
function HR.Find(typed, most, kind)
    local q = type(typed) == "string" and typed:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    local out = {}
    if q == "" then return out end
    for _, e in ipairs(HR.list or {}) do
        if not kind or e.kind == kind then
            local at = e.low:find(q, 1, true)
            if at then out[#out + 1] = { e = e, rank = at == 1 and (#e.low == #q and 0 or 1) or e.low:sub(at - 1, at - 1) == " " and 2 or 3 } end
        end
    end
    table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.e.low < b.e.low end)
    for i = 1, #out do out[i] = i <= (most or 24) and out[i].e or nil end
    return out
end
--- One spell by its number, with every number that wears the same name.
function HR.Spell(id)
    id = tonumber(id)
    local n = id and nameOf(id)
    if type(n) ~= "string" then return nil end
    HR.Fill(true)
    local e = HR.by[n]
    if e then return e end
    -- the game keeps it locked, or it is new: then it is known by this number alone
    return { name = n, low = n:lower(), id = id, ids = { id }, alone = true }
end
--- The same without reading every name first: for a list that only shows it. Its other numbers come with HR.Add.
function HR.Short(id)
    local n = nameOf(id)
    if type(n) ~= "string" then return nil end
    return HR.by and HR.by[n] or { name = n, low = n:lower(), id = id, ids = { id }, kind = HR.Book()[id], short = true }
end
--- The items whose buff is not their own spell (a trinket that sets something off): { item = buff }.
function HR.Items()
    if HR.items then return HR.items end
    local t, at = {}, 0
    for _, part in ipairs((NS.AuraBook or {}).items or {}) do for item, buff in part:gmatch("(%d+)=(%d+)") do t[tonumber(item)] = tonumber(buff) end end
    HR.items = t
    return t
end
function HR.BuffOfItem(item)
    local buff = HR.Items()[item]
    if buff then return buff end
    local _, sid = ask(C_Item and C_Item.GetItemSpell or GetItemSpell, item)
    return sid and HR.Book()[sid] and sid or nil
end
--- An item dropped on the frame: the buff or debuff it gives, or nil and why.
function HR.OfItem(item)
    item = tonumber(item)
    if not item then return nil, "That is no item." end
    local buff = HR.BuffOfItem(item)
    if not buff then return nil, "That leaves no buff or debuff." end
    return HR.Spell(buff)
end
--- Whatever is on the cursor (an item, a spell out of your book, a macro is nothing): its buff, or nil and why.
function HR.OfCursor()
    if not GetCursorInfo then return nil end
    local kind, a, _, b = GetCursorInfo()
    if kind == "item" then return HR.OfItem(a) end
    if kind == "spell" then return HR.Spell(b or a) end
    return nil, kind and "Drop a spell or an item here." or nil
end
--- A clip by its file number: { shelf, name, file, seconds }.
function HR.Clip(file)
    if not HR.clips then HR.clips = {} for _, c in ipairs(NS.SoundBook or {}) do HR.clips[c[3]] = c end end
    return HR.clips[tonumber(file) or 0]
end
--- The clips of one shelf, or those a typed word fits.
function HR.Clips(shelf, typed)
    local q, out = type(typed) == "string" and typed:lower():gsub("^%s+", ""):gsub("%s+$", "") or "", {}
    for _, c in ipairs(NS.SoundBook or {}) do
        if q ~= "" then if (c[2] .. " " .. c[1]):lower():find(q, 1, true) then out[#out + 1] = c end
        elseif not shelf or c[1] == shelf then out[#out + 1] = c end
    end
    return out
end
function HR.Shelves()
    local out, had = {}, {}
    for _, c in ipairs(NS.SoundBook or {}) do if not had[c[1]] then had[c[1]] = true out[#out + 1] = c[1] end end
    return out
end
function HR.Play(file)
    file = tonumber(file)
    if not (file and PlaySoundFile) then return false end
    local ok, played = pcall(PlaySoundFile, file, "Master")
    return ok and played and true or false
end

-- ------------------------------------------------------------------ moments: what is no buff
--- cues = the cues (Cues.lua) that tell of it; ids = the game plays it, for these spells; you = always about you, nobody to pick.
HR.MOMENTS = {
    { key = "next", name = "Your best next heal", cues = { "rip", "oath", "vigil", "swift" }, tip = "When somebody new is marked for it." },
    { key = "crit", name = "Your next spell will crit", cues = { "crit" }, you = true, tip = "The Revelation weapon enchant." },
    { key = "bounce3", name = "Chain Heal: three crits", you = true, sw = "bsound", spell = "Chain Heal", tip = "All three people it healed." },
    { key = "bounce1", name = "Chain Heal: only one", you = true, sw = "bsound", spell = "Chain Heal", tip = "It found nobody else to jump to." },
    { key = "gone", name = "A buff of yours is gone", you = true, mute = true, tip = "One of the buffs you watch. In the middle of a fight too." },
    { key = "reduce", name = "Heals land weaker", mute = true, ids = true, tip = "Mortal Strike and the like, on anybody." },
    { key = "noheal", name = "No heals land", mute = true, ids = true, tip = "Veil of Darkness and the like." },
}
HR.MOMENT, HR.ICONS = {}, { next = "Chain Heal", crit = 136048, bounce3 = "Chain Heal", bounce1 = "Chain Heal", gone = "Water Shield", reduce = 132355, noheal = 136224 }
for _, m in ipairs(HR.MOMENTS) do HR.MOMENT[m.key] = m end
local function momentOf(name) return type(name) == "string" and HR.MOMENT[name:match("^#(.+)$") or ""] or nil end
HR.MomentOf = momentOf
--- Those of this character.
function HR.Moments()
    local out, CU, RD = {}, NS.CU, NS.RD
    for _, m in ipairs(HR.MOMENTS) do
        local yes = true
        if m.cues then
            yes = false
            for _, k in ipairs(m.cues) do if CU and CU.ForMe(k) then yes = true end end
        elseif m.sw then yes = (NS.FK and NS.FK.MyClass and NS.FK.MyClass() or CU and CU.MyClass and CU.MyClass()) == "SHAMAN"
        elseif m.ids then yes = next(HR.MomentIds(m.key)) ~= nil end
        if yes then out[#out + 1] = m end
    end
    return out
end
function HR.MomentIds(key) local DC = NS.DC return DC and DC.Ids and DC.Ids(key, nil, true) or {} end
--- What it is called on the page.
function HR.Word(name) local m = momentOf(name) return m and m.name or name end

-- ------------------------------------------------------------------ what you made
--- { order = { names }, by = { name = { id, ids, kind, clip, words = { "name", "spell" }, when, who } } }
function HR.DB()
    local d = NS.DB and NS.DB() or {}
    d.radar = type(d.radar) == "table" and d.radar or {}
    local h = d.radar.heard
    if type(h) ~= "table" then h = { v = 1 } d.radar.heard = h end
    h.order, h.by = type(h.order) == "table" and h.order or {}, type(h.by) == "table" and h.by or {}
    return h
end
function HR.Get(name)
    local e = name and HR.DB().by[name] or nil
    if e and name == "#gone" then local FS = NS.FS e.clip = FS and not FS.Quiet() and tonumber(FS.File()) or nil end       -- (SelfBuff.lua keeps and plays that one)
    return e
end
--- The names you made, in your order; what lost its entry is skipped. A moment's name starts with "#".
function HR.All()
    local h, out = HR.DB(), {}
    for _, n in ipairs(h.order) do if h.by[n] then out[#out + 1] = n end end
    return out
end
local function changed() HR.Listen() HR.Arm() return true end
--- A buff or debuff on the frame (an entry of HR.Find / Spell / OfItem), or a moment ({ key } of HR.MOMENTS). Already there = it stays as it is.
function HR.Add(e)
    if type(e) ~= "table" or type(e.name) ~= "string" then return nil end
    if e.short then e = HR.Spell(e.id) or e end
    if e.key and HR.MOMENT[e.key] == e then e = { name = "#" .. e.key, moment = e.key } end
    local h = HR.DB()
    if h.by[e.name] then return HR.Get(e.name) end
    if #HR.All() >= HR.MOST then return nil, HR.MOST .. " is the most: take one off first." end
    local now = { words = {}, when = "on", who = "all" }
    if e.moment then
        now.moment = e.moment
        for _, k in ipairs(HR.MOMENT[e.moment].cues or {}) do if NS.CU and NS.CU.ForMe(k) then NS.CU.DB().on[k] = true end end
        if HR.MOMENT[e.moment].sw and NS.RD then NS.RD.SetSw(HR.MOMENT[e.moment].sw, true) end
        if e.moment == "gone" and NS.RD and not NS.RD.Sw("buffwatch") then NS.RD.SetSw("buffwatch", true) end       -- (nothing is heard of a buff nobody watches)
    else
        now.id, now.ids, now.kind = e.id, {}, e.kind
        for i, id in ipairs(e.ids or { e.id }) do now.ids[i] = id end
        now.cue = HR.CueOf(e)
        if now.cue then                                       -- (one of ours finds it out by itself: it must be looking)
            NS.CU.DB().on[now.cue] = true
            now.words = HR.CueWords(now.cue)
        end
    end
    h.by[e.name] = now
    h.order[#h.order + 1] = e.name
    changed()
    return now
end
function HR.Drop(name)
    local h = HR.DB()
    if not h.by[name] then return false end
    if name == "#gone" then HR.GoneClip(nil) end
    h.by[name] = nil
    for i = #h.order, 1, -1 do if h.order[i] == name then table.remove(h.order, i) end end
    return changed()
end
--- What is heard, in order: { { "clip", file }, { "name" }, { "spell" } }.
function HR.Pieces(name)
    local e, out = HR.Get(name), {}
    if not e then return out end
    if e.clip then out[1] = { "clip", e.clip } end
    for _, w in ipairs(e.words or {}) do out[#out + 1] = { w } end
    return out
end
--- A piece put on it: "clip" with its file (it takes the other clip's place), or a word ("name", "spell") at a place among the pieces.
function HR.Put(name, what, v)
    local e = HR.Get(name)
    if not e then return nil, "First a buff or debuff, then what it says." end
    if what == "clip" then
        v = tonumber(v)
        if not v or v < 1 then return nil, "No sound by that number." end
        if name == "#gone" then HR.GoneClip(v) return true end
        e.clip = v
        return changed()
    end
    if what ~= "name" and what ~= "spell" then return nil end
    local m = momentOf(name)
    if m and m.mute then return nil, "The game tells nobody who it was: this one takes a sound, no words." end
    if m and m.you and what == "name" then return nil, "This one is always about you." end
    HR.Out(name, what, true)
    local at = math.max(1, math.min(#e.words + 1, (tonumber(v) or #e.words + 9) - (e.clip and 1 or 0)))
    table.insert(e.words, at, what)
    return changed()
end
function HR.Out(name, what, quiet)
    local e = HR.Get(name)
    if not e then return false end
    local had = false
    if what == "clip" and name == "#gone" then HR.GoneClip(nil) return e.clip ~= nil
    elseif what == "clip" then had, e.clip = e.clip ~= nil, nil
    else for i = #e.words, 1, -1 do if e.words[i] == what then table.remove(e.words, i) had = true end end end
    if had and not quiet then changed() end
    return had
end
local function pick(list, v) for _, o in ipairs(list) do if o[1] == v then return true end end return false end
--- "A buff of yours is gone" is kept and handed to the game by SelfBuff.lua: its two fields, and its own door.
function HR.GoneClip(file)
    local FS = NS.FS
    local d = NS.DB and NS.DB() or nil
    if type(d) ~= "table" or not FS then return false end
    if file then d.buffSound, d.buffQuiet = file, false else d.buffQuiet = true end
    if FS.Sounds then FS.Sounds() end
    if NS.FK and NS.FK.Save then NS.FK.Save(d.binds or {}) end
    return true
end
function HR.SetWho(name, v) local e = HR.Get(name) if not (e and pick(HR.WHO, v)) then return false end e.who = v return changed() end
function HR.SetWhen(name, v) local e = HR.Get(name) if not (e and pick(HR.WHEN, v)) then return false end e.when = v return changed() end

-- ------------------------------------------------------------------ the clips: set up with the game
--- May the sounds be set up now? (The game refuses in a fight, and while chat is shut.)
function HR.Shut() return NS.FS and NS.FS.SoundsShut and NS.FS.SoundsShut() or fight() end
--- Who is listened for: you, then the group, by their place in it.
function HR.People(who)
    if who == "me" then return { "player" } end
    local out, n = {}, 0
    if IsInRaid and IsInRaid() then
        n = GetNumGroupMembers and GetNumGroupMembers() or 0
        for i = 1, n do out[i] = "raid" .. i end
    else
        out[1] = "player"
        n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
        for i = 1, n do out[i + 1] = "party" .. i end
    end
    if who ~= "tank" then return out end
    local tanks = {}
    for _, u in ipairs(out) do
        local role = ask(UnitGroupRolesAssigned, u)
        if role == "TANK" or ask(GetPartyAssignment, "MAINTANK", u) == true then tanks[#tanks + 1] = u end
    end
    return tanks
end
--- Every sound to hand over: { { unit, number, file, "on" or "off" } }, and whether some did not fit.
function HR.Plan()
    local out, cut = {}, false
    for _, n in ipairs(HR.All()) do
        local e = HR.Get(n)
        local m = momentOf(n)
        local ids = e.ids
        if m then ids = nil if m.ids then ids = {} for id in pairs(HR.MomentIds(m.key)) do ids[#ids + 1] = id end table.sort(ids) end end
        if e.clip and ids and not e.cue then                  -- (a cue of ours plays its own)
            for _, u in ipairs(HR.People(e.who)) do
                for _, id in ipairs(ids) do
                    if #out >= HR.SET then cut = true else out[#out + 1] = { u, id, e.clip, e.when } end
                end
            end
        end
    end
    return out, cut
end
function HR.Sign(plan)
    local t = {}
    for i, p in ipairs(plan) do t[i] = table.concat(p, ":") end
    return table.concat(t, ",")
end
--- Hand them over, when something changed and the game allows it. The old ones go only when the new ones may come: a refusal leaves you with
--- what you had. Answers how many stand, or nil and why.
function HR.Arm()
    local plan, cut = HR.Plan()
    local sign = HR.Sign(plan)
    HR.cut = cut
    if sign == (HR.sign or "") then HR.later = nil return #HR.ids end
    if HR.Shut() then
        -- the events below come at the end of a fight, but chat may stay shut a moment longer: then it is asked again
        if not HR.later and C_Timer and C_Timer.After then C_Timer.After(10, function() if HR.later then HR.later = nil HR.Arm() end end) end
        HR.later = true
        return nil, "after the fight"
    end
    HR.later = nil
    local U, T = C_UnitAuras, Enum and Enum.UnitAuraSoundTrigger
    if not (U and U.AddAuraSound and T) then return nil, "this game cannot" end
    for _, id in ipairs(HR.ids) do pcall(U.RemoveAuraSound, id) end
    HR.ids, HR.sign, HR.refused = {}, sign, 0
    for _, p in ipairs(plan) do
        local ok, id = pcall(U.AddAuraSound, p[4] == "off" and T.Removed or T.Added,
            { unitToken = p[1], spellID = p[2], soundFileID = p[3], outputChannel = "Master", throttleSeconds = HR.EVERY })
        if ok and plain(id) then HR.ids[#HR.ids + 1] = id else HR.refused = HR.refused + 1 end
    end
    return #HR.ids
end

-- ------------------------------------------------------------------ the words
--- The cue (Cues.lua) that stands for this spell: it hears more than we do.
function HR.CueOf(e)
    local CU = NS.CU
    if not (CU and CU.LIST and e) then return nil end
    for _, q in ipairs(CU.LIST) do
        if q.kind == "square" and type(q.spell) == "number" then
            for _, id in ipairs(e.ids or {}) do if id == q.spell then return q.key end end
        end
    end
end
--- What is said for this entry about this person: "Halvard, Hellfire".
function HR.Said(name, unit, cue)
    local e, out, m = HR.Get(name), {}, momentOf(name)
    if not e then return nil end
    local q = NS.CU and NS.CU.BY and NS.CU.BY[cue or m and m.cues and HR.MyCue(m) or ""]
    for _, w in ipairs(e.words or {}) do
        if w == "spell" then out[#out + 1] = m and (q and q.say or m.spell) or name
        else out[#out + 1] = NS.CU and NS.CU.First(unit) or nil end
    end
    return out[1] and table.concat(out, ", ") or nil
end
HR.told = {}
--- The cue a moment speaks for on this character, when nobody says which.
function HR.MyCue(m) for _, k in ipairs(m.cues or {}) do if NS.CU and NS.CU.ForMe(k) then return k end end end
--- Say it. The clip (it plays at the same moment) is let out first. `force` = the Hear it key.
function HR.Say(name, unit, force, cue)
    local e = HR.Get(name)
    local words = e and HR.Said(name, unit, cue)
    if not words or not (C_VoiceChat and C_VoiceChat.SpeakText) then return false end
    local k = name .. ":" .. tostring(unit)
    local now = GetTime and GetTime() or 0
    if not force and HR.told[k] and now - HR.told[k] < HR.EVERY then return false end
    HR.told[k] = now
    local V = NS.CU and NS.CU.VOICE or { rate = 0, volume = 100 }
    local function go() HR.last = words pcall(C_VoiceChat.SpeakText, 0, words, V.rate, V.volume) end
    local clip = e.clip and HR.Clip(e.clip)
    if clip and C_Timer and C_Timer.After then C_Timer.After(math.min(5, clip[4]), go) else go() end
    return true
end
--- The key on the page: the whole of it once, as it will be.
function HR.Hear(name)
    local e = HR.Get(name)
    if not e then return false end
    local a = e.clip and HR.Play(e.clip)
    return HR.Say(name, "Halvard", true) or a or false
end
--- Is this one of those you picked for it? Any word for a person the game knows.
function HR.For(who, unit)
    if who == "me" then return NS.IsPlayer ~= nil and NS.IsPlayer(unit) == true end
    if who == "tank" then return ask(UnitGroupRolesAssigned, unit) == "TANK" or ask(GetPartyAssignment, "MAINTANK", unit) == true end
    return true
end
--- One of ours found it out (a cue by its key, a Chain Heal's end): clip and words, as you made them. false = you want nothing for it.
function HR.Words(key, unit)
    for _, n in ipairs(HR.All()) do
        local e, m = HR.Get(n), momentOf(n)
        local mine = e.cue == key or m and m.key == key
        for _, k in ipairs(m and m.cues or {}) do mine = mine or k == key end
        if mine then
            if not (m and m.you) and not HR.For(e.who, unit) then return false end
            local a = e.clip and HR.Play(e.clip)
            return HR.Say(n, unit, true, NS.CU and NS.CU.BY[key] and key) or a or false
        end
    end
    return false
end
--- What a fight leaves of it: "all" = clip and words, "mine" = words only when you cast it, "clip" = only the clip, "none" = nothing.
function HR.Fight(name)
    local e, m = HR.Get(name), momentOf(name)
    if not e then return "none" end
    local words = e.words and e.words[1]
    if e.cue or m then return "all" end
    if not words then return e.clip and "all" or "none" end
    for _, id in ipairs(e.ids or {}) do if NS.DK and NS.DK.Shown and NS.DK.Shown(id) == true then return "all" end end
    if e.when ~= "off" and NS.FS and #NS.FS.SpellIds(name) > 0 then return "mine" end
    return e.clip and "clip" or "none"
end

-- ------------------------------------------------------------------ what the old pages had
--- The sound kits that could be picked there, by the file each one plays.
HR.KIT = { ["kit:8959"] = 567397, ["kit:8960"] = 567409, ["kit:3090"] = 569222, ["kit:1506"] = 7948300, ["kit:6161"] = 562760 }
function HR.Folded() return HR.DB().folded == 1 end
function HR.CueWords(key)
    local v = NS.CU.Voice(key)
    return v == "spell" and { "spell" } or v == "name" and { "spell", "name" } or {}
end
--- The entry of a cue made again from what the old settings say: nothing to hear there = none.
function HR.FromCue(key)
    if not HR.Folded() or not (NS.CU and NS.CU.BY[key]) then return false end
    return HR.Carry(key)
end
function HR.Carry(key)
    local CU, h = NS.CU, HR.DB()
    local q, clip, words = CU.BY[key], HR.KIT[CU.Sound(key)], HR.CueWords(key)
    local name
    for _, m in ipairs(HR.MOMENTS) do for _, k in ipairs(m.cues or {}) do if k == key then name = "#" .. m.key end end end
    if not name and q.kind == "square" then name = nameOf(q.spell) end
    if not name or not CU.ForMe(key) then return false end
    if not CU.On(key) or not (clip or words[1]) then
        if h.by[name] then HR.Drop(name) end
        return false
    end
    local e = h.by[name]
    if not e then
        e = { when = "on", who = "all" }
        if name:sub(1, 1) == "#" then e.moment = name:sub(2) else e.id, e.ids, e.cue = q.spell, { q.spell }, key end
        h.by[name] = e
        h.order[#h.order + 1] = name
    end
    e.clip, e.words = clip, words
    return changed()
end
--- Once per character: what was heard until now stands on the page, and sounds the same.
function HR.Fold()
    local h, CU, RD, FS = HR.DB(), NS.CU, NS.RD, NS.FS
    if h.folded == 1 or not CU then return false end
    h.folded = 1
    for _, q in ipairs(CU.LIST) do if CU.On(q.key) then HR.Carry(q.key) end end
    local function put(key, clip)
        if h.by["#" .. key] then return end
        h.by["#" .. key] = { moment = key, clip = clip, words = {}, when = "on", who = "all" }
        h.order[#h.order + 1] = "#" .. key
    end
    if FS and FS.Quiet and not FS.Quiet() then put("gone") end
    if RD and RD.Sw("bsound") and (CU.MyClass and CU.MyClass()) == "SHAMAN" then put("bounce3", 567439) put("bounce1", 567459) end
    return true
end

-- ------------------------------------------------------------------ the ear
HR.on = {}                                                    -- person -> { instance = name }: what stands on them that we were told of
local function index()
    local t = {}
    for _, n in ipairs(HR.All()) do
        local e = HR.Get(n)
        if e.words and e.words[1] and not e.cue then for _, id in ipairs(e.ids or {}) do t[id] = n end end
    end
    HR.watch, HR.cast = t, {}
    for _, n in pairs(t) do HR.cast[n] = n end
    return next(t) ~= nil
end
function HR.Wanted(name, unit)
    local e = HR.Get(name)
    if not e then return false end
    for _, u in ipairs(HR.People(e.who)) do if u == unit then return true end end
    return false
end
--- UNIT_AURA. Only what just came or went; a whole new list (a loading screen, somebody walking in) is news about nothing.
function HR.Aura(unit, info)
    if type(unit) ~= "string" or not HR.watch then return end
    local hid = NS.Secret or function() return false end
    if hid(info) or type(info) ~= "table" or hid(info.isFullUpdate) or hid(info.addedAuras) or hid(info.removedAuraInstanceIDs) then return end
    if info.isFullUpdate then HR.on[unit] = nil return end
    if NS.CU and NS.CU.Quiet and NS.CU.Quiet() then return end
    for _, a in ipairs(type(info.addedAuras) == "table" and info.addedAuras or {}) do
        local id, inst = plain(a.spellId), plain(a.auraInstanceID)
        local n = id and HR.watch[id]
        if n then
            if inst then HR.on[unit] = HR.on[unit] or {} HR.on[unit][inst] = n end
            if HR.Get(n).when ~= "off" and HR.Wanted(n, unit) and not HR.Get(n).cue then HR.Say(n, unit) end
        end
    end
    local on = HR.on[unit]
    if on then
        for _, inst in ipairs(type(info.removedAuraInstanceIDs) == "table" and info.removedAuraInstanceIDs or {}) do
            inst = plain(inst)
            local n = inst and on[inst]
            if n then
                on[inst] = nil
                if HR.Get(n) and HR.Get(n).when == "off" and HR.Wanted(n, unit) then HR.Say(n, unit) end
            end
        end
    end
end
--- YOUR OWN CAST (UNIT_SPELLCAST_SUCCEEDED, you): the game hides buffs in a fight, never what you cast yourself. On whom: the box you clicked, the
--- one under the mouse, or the name the game said you aimed at (Radar.lua, RD.CastTarget). Nobody found = nothing is said, never a guess.
function HR.Mine(id)
    id = plain(id)
    if not id or not HR.watch then return false end
    local n = HR.watch[id] or HR.cast[nameOf(id) or ""]
    local e = n and HR.Get(n)
    if not e or e.when == "off" or not fight() then return false end      -- (outside one the game tells that it landed: that is surer)
    local sp = NS.RD and NS.RD.CastTarget and NS.RD.CastTarget()
    local unit = sp and sp.unit
    if type(unit) ~= "string" then return false end
    for _, u in ipairs(HR.People(e.who)) do
        if u == unit or ask(UnitIsUnit, u, unit) == true then return HR.Say(n, u) end
    end
    return false
end
--- Listening costs something, so only while there is something to hear.
function HR.Listen()
    local words = index()
    local any = #HR.All() > 0
    if not any and not HR.f then return end
    if not HR.f then
        HR.f = CreateFrame("Frame")
        HR.f:SetScript("OnEvent", function(_, event, a, b, c)
            if event == "UNIT_AURA" then
                if type(a) == "string" and not (NS.Secret and NS.Secret(a)) and (a == "player" or a:match("^party%d$") or a:match("^raid%d+$")) then HR.Aura(a, b) end
            elseif event == "UNIT_SPELLCAST_SUCCEEDED" then HR.Mine(c)
            else HR.Arm() end
        end)
    end
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PLAYER_REGEN_ENABLED", "ENCOUNTER_END", "PLAYER_ENTERING_WORLD" }) do
        NS.Hear(HR.f, e, any)
    end
    NS.Hear(HR.f, "UNIT_AURA", words)
    NS.Hear(HR.f, "UNIT_SPELLCAST_SUCCEEDED", words, "player")
    if not words then HR.on = {} end
end
--- At login.
function HR.Start() HR.Fold() HR.Listen() return HR.Arm() end
