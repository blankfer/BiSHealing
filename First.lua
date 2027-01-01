--[[ THE DECK INTRODUCES ITSELF (28 Dec 2026, Arn: "that's probably gonna be the best onboarding way for a fresh install" ... "The
  setting only names and health ... someone wants simple frames, it's the first thing they see and that's it, if they want to turn
  stuff on they can"; his picks of https://claude.ai/artifact/7g7q3TMtEC84XJPLcDGw36: a pretend party, only names and health to start,
  press and watch, "Set up my deck again").
  A fresh install gets the deck with names and health. Above it, through Ask.lua's line: "Keep it simple" (done) or "Show me more":
  one part at a time, No / Try it / Yes, and it rolls in on the pretend party. `/bish setup` = the same for anybody, any time.
  NOTHING IS SAVED BEFORE THE LAST PRESS: until then the answers lie over the switches (FI.trial, read through RD.Sw), so a pull, a
  ready check or a reload finds the deck as it was. FI.Pause puts the real group back before the lockdown, FI.Resume goes on after.
  In a group the people are the real ones. What cannot be shown yet (no interrupt learned, no tools) is asked later (AS.LIST). ]]
local _, NS = ...
local FI, RD, RU, FG, AS, ST = {}, NS.RD, NS.RU, NS.FG, NS.AS, NS.Studio
NS.FI = FI

local function combat() return InCombatLockdown and InCombatLockdown() and true or false end
local function radar()
    local d = NS.DB and NS.DB()
    if type(d) ~= "table" then return {} end
    d.radar = type(d.radar) == "table" and d.radar or {}
    return d.radar
end
local function grouped()
    local ok, yes = pcall(IsInGroup or function() end)
    return ok and NS.Plain(yes) and true or false
end
local function kick() return FG.KickSpell() end
local function cures() return NS.FA and NS.FA.Cures and #NS.FA.Cures() > 0 end

FI.TIMED = { "Riptide", "Light's Vigil", "Oath of Light", "Rejuvenation", "Regrowth" }     -- (what the time line counts)
function FI.Timed()
    for _, name in ipairs(FI.TIMED) do if NS.FM.BookIds and #NS.FM.BookIds(name) > 0 then return name end end
    return nil
end
--- The steps: the switches each one turns, the words, and (`can`) whether this character has something to show for it.
FI.STEPS = {
    { key = "pow", sw = { "resbar" }, words = function() return "Their mana, rage or energy under the health?" end },
    { key = "kick", sw = { "kicks", "cures", "cast" }, can = function() return kick() ~= nil or cures() end,
      words = function() return (not kick() and "Cure buttons" or cures() and "Kick and cure buttons" or "A kick button") .. " under the health?" end,
      tip = "It lights up when there is something to do." },
    { key = "time", sw = { "timeline" }, can = function() return FI.Timed() ~= nil end,
      words = function() return "The time left on your " .. (FI.Timed() or "heal") .. "?" end, tip = "Yellow: cast now, it still counts." },
    { key = "edge", sw = { "edges", "shield" }, words = function() return "A red edge when somebody is about to die?" end, tip = "Amber comes first." },
    { key = "target", sw = { "target" }, words = function() return "Your target, and who it is hitting?" end, tip = "Beside your tank, on top." },
    { key = "me", sw = { "fuel", "mana", "cc" }, words = function() return "Your own mana on top?" end, tip = "In a fight, against the boss's health." },
    { key = "arr" },
    { key = "mini", sw = { "tools", "totems", "timers", "ctimers", "cbtns" }, can = function() return FI.HasBars() end,
      words = function() return "Mini action bars, for what you press in a fight?" end, tip = "Under the deck, from your own spells." },
}
FI.SHOWN = 8                                                         -- seconds a pretend light stays
FI.BY = {}
for _, s in ipairs(FI.STEPS) do FI.BY[s.key] = s end
FI.REST = { "pets", "bb", "jmp", "handout", "eats", "shieldalarm", "rollin" }                    -- seen on a deck and asked by nobody here
FI.HOW = { { "rows", "Rows", "Each group side by side.", "tanks", false }, { "cols", "Columns", "Each group under each other.", "tanks", true },
           { "smart", "Smart", "Tanks on top, healers last.", "smart", false } }

--- Would the mini action bars hold anything?
function FI.HasBars()
    local was = FI.trial
    local lie = {}
    for k, v in pairs(was or {}) do lie[k] = v end
    for _, k in ipairs(FI.BY.mini.sw) do lie[k] = true end
    lie.eats, lie.handout = false, false
    FI.trial = lie
    local own = not FI.on and FI.Over()
    local ok, set = pcall(RU.Buttons)
    if own then FI.Under() end
    FI.trial = was
    return ok and #set > 0
end

-- ------------------------------------------------------------------ the answers over the switches
function FI.Over()
    if FI.real then return false end
    FI.real = { sw = RD.Sw, sort = RD.DeckSort }
    FI.mine = function(key)
        local v = FI.trial and FI.trial[key]
        if v ~= nil then return v end
        return FI.real.sw(key)
    end
    RD.Sw = FI.mine
    RD.DeckSort = function() return FI.trial and FI.trial.sort or FI.real.sort() end
    return true
end
function FI.Under()
    if not FI.real then return end
    RD.Sw, RD.DeckSort, FI.real = FI.real.sw, FI.real.sort, nil
end
--- Only names and health.
function FI.Bare()
    local t = { names = true, sort = "tanks", cols = false }
    for _, s in ipairs(FI.STEPS) do for _, k in ipairs(s.sw or {}) do t[k] = false end end
    for _, k in ipairs(FI.REST) do t[k] = false end
    return t
end

-- ------------------------------------------------------------------ the pretend party
FI.PEOPLE = {                                                           -- (the raid of the "how should people stand" step: Studio.lua's)
    { class = "SHAMAN",  role = "heal",   hp = 100, power = 74 },          -- you: your own name and class
    { name = "Gorrim",   class = "WARRIOR", role = "tank",   hp = 62, power = 45 },
    { name = "Tamsin",   class = "ROGUE",   role = "damage", hp = 88, power = 75 },
    { name = "Quill",    class = "HUNTER",  role = "damage", hp = 27, power = 55 },
    { name = "Maribeth", class = "PRIEST",  role = "heal",   hp = 94, power = 80 },
}
function FI.People(kind)
    local out = {}
    for i, p in ipairs(kind == "raid" and ST.PEOPLE or FI.PEOPLE) do
        local q = {}
        for k, v in pairs(p) do q[k] = v end
        q.word, q.inc = nil, nil
        out[i] = q
    end
    local ok, name = pcall(UnitName, "player")
    local okC, _, class = pcall(NS.UnitClass, "player")
    out[1].name = ok and NS.Plain(name) or "You"
    out[1].class = okC and NS.Plain(class) or out[1].class
    return out
end
--- The deck as the answers stand now, on the pretend people (or on your group).
function FI.Stage(new)
    local step = FI.STEPS[FI.step]
    if FI.group then RD.Arm() return true end
    local kind = step and step.key == "arr" and "raid" or "party"
    FI.Dark()
    if FI.kind ~= kind or not ST.by then
        FI.kind = kind
        ST.people = FI.People(kind)
        if not ST.Deck(kind, nil, true) then return false end
    else
        RD.Arm()
    end
    if new then FI.Demo(new) end
    return true
end
--- What only moves in a fight, shown for a moment: a cast to stop, something to cure, the time line running.
function FI.Demo(key)
    if FI.kind ~= "party" then return end
    if key == "kick" and kick() then ST.PretendKicks(true) RD.Look() end
    if key == "kick" and cures() then
        local sp = ST.BoxOf("party2")
        local c = sp and sp.cures and sp.cures[1]
        if c and c.placed and c.box:IsShown() then
            local p = FI.pic
            if not p then
                p = CreateFrame("Frame", nil, RD.conLayer)
                p:EnableMouse(false)
                FI.pic = p
            end
            p:ClearAllPoints()                                       -- (on the row, as big as the row: where the real one lights)
            p:SetAllPoints(c.box)
            p:SetFrameLevel(c.box:GetFrameLevel() + 3)
            NS.RU.CureLike(p, c)
            p:Show()
        end
    end
    if key == "time" and NS.EN.LineSet then
        for i, u in ipairs({ "player", "party1" }) do
            local sp = ST.BoxOf(u)
            if sp and sp.line then NS.EN.LineSet(sp, GetTime() + 6 + 6 * i, 18, 2.5, "rip") end
        end
    end
    FI.lit = (FI.lit or 0) + 1
    local mine = FI.lit
    if C_Timer and C_Timer.After then C_Timer.After(FI.SHOWN, function() if FI.on and FI.lit == mine then FI.Dark() end end) end
end
--- The moment is over: every pretend light out.
function FI.Dark()
    ST.kicking = nil
    ST.UnlightKicks()
    if FI.pic then FI.pic:Hide() end
    for _, sp in ipairs(RD.spokes or {}) do if sp.line and NS.EN.LineSet then NS.EN.LineSet(sp, nil) end end
end

-- ------------------------------------------------------------------ begin, pause, go on, done
function FI.Begin()
    if FI.on or combat() or not (RU.On() and RD.Active()) or ST.by then return false end
    FI.on, FI.waits, FI.group, FI.kind = true, nil, grouped(), nil
    if not FI.trial then FI.trial, FI.step, FI.asked = FI.Bare(), 0, {} end      -- (a new set-up knows nothing of the last one)
    FI.q = nil
    FI.Over()
    if not FI.Stage() then FI.Pause() FI.waits = nil return false end
    return true
end
--- The real people and the real switches back; what was answered so far is kept for FI.Begin.
function FI.Pause()
    if not FI.on then return false end
    FI.on, FI.waits, FI.q = nil, true, nil
    AS.Hide()
    FI.Dark()
    if ST.by then ST.Clear() end
    ST.people = nil
    FI.Under()
    RD.Arm()
    return true
end
function FI.Stop()
    FI.Pause()
    FI.trial, FI.step, FI.waits, FI.done = nil, nil, nil, nil
    AS.Look()
end
--- Saved, all at once. `simple` = names and health, and nobody asks again.
function FI.Save(simple)
    local r, t = radar(), FI.trial
    if simple then t = FI.Bare() end
    local later = {}
    if not simple then
        for _, s in ipairs(FI.STEPS) do if s.can and not FI.asked[s.key] then later[s.key] = true end end
        for _, k in ipairs(FI.REST) do t[k] = nil end                    -- (never asked: as they were)
        if r.setup == "open" then t.bb = false end
    end
    FI.trial, FI.step = nil, nil
    FI.Pause()
    FI.waits = nil
    if NS.TB and r.setup ~= "open" then NS.TB.KeepMix() end
    local apply = RD.SwApply
    RD.SwApply = function() end
    for k, v in pairs(t) do if k ~= "sort" then RD.SetSw(k, v) end end
    RD.SwApply = apply
    r.deckSort = t.sort ~= "tanks" and t.sort or nil
    r.setup, r.later = "done", next(later) and later or nil
    local kept = AS.Kept()
    for _, k in ipairs({ "ctimers", "cbtns" }) do if not later.mini then kept[k] = t[k] and "yes" or "no" end end
    if simple and NS.TB then                                  -- (the same as "Simple" in the settings)
        local mix = r.mix
        NS.TB.SetHowMuch("bare")
        r.simple, r.mix = nil, mix
    end
    RD.SwApply()
    AS.Look()
    return true
end
--- Somebody opens the settings, hides the deck or picks the old frames while the questions stand: they are over. What was answered stays; the rest is theirs to find. (31 Dec 2026, the bug hunt: the
--- presses were saved unseen, and the next answer wrote over them.)
function FI.Close()
    if FI.closing or not FI.Wants() then return false end
    FI.closing = true
    if radar().setup == "open" then
        FI.Save(next(FI.asked) == nil)
        radar().later = nil
    else FI.Stop() end                                        -- (asked for again by you: nothing was changed yet)
    FI.closing = nil
    return true
end

--- A fresh install (Core.lua NS.Forever10): the deck, bare, and the questions as soon as you stand still.
function FI.Fresh(db)
    RU.On()                                                             -- (reads which deck; it says no while the look is not picked)
    if RU.old then return false end
    if NS.CU then NS.CU.Stamp() end                                     -- before the switches: they would read as an old player's deck
    db.look = "radar"
    db.radar = type(db.radar) == "table" and db.radar or {}
    db.radar.sw = type(db.radar.sw) == "table" and db.radar.sw or {}
    for k, v in pairs(FI.Bare()) do if k ~= "sort" then db.radar.sw[k] = v end end
    db.radar.setup = "open"
    return true
end
--- /bish setup: again, from the first screen. Nothing changes before the last press.
function FI.Again()
    if combat() then return false end
    if FI.on then FI.Pause() end
    FI.trial, FI.step, FI.asked, FI.waits = nil, nil, {}, true
    return AS.Look()
end
--- Is there a set-up to go on with (Ask.lua asks at every look)?
function FI.Wants() return FI.on or FI.waits or radar().setup == "open" end

-- ------------------------------------------------------------------ what the line above the deck says
FI.asked = {}
local function set(step, v)
    for _, k in ipairs(step.sw) do FI.trial[k] = v end
end
--- Put it up, with what just came rolling in.
local function show(new)
    if NS.RO then NS.RO.fresh = new and true or nil end
    local ok = pcall(FI.Stage, new)
    if NS.RO then NS.RO.fresh = nil end
    FI.q = nil
    AS.Look()
    return ok
end
function FI.Next(new)
    if not (FI.trial and FI.step) then return false end                 -- (a press on a question whose set-up is over)
    FI.try = nil
    repeat FI.step = FI.step + 1 until not FI.STEPS[FI.step] or not FI.STEPS[FI.step].can or FI.STEPS[FI.step].can()
    show(new)
end
local function answer(step, v)
    if not FI.trial then return false end
    FI.asked[step.key] = true
    local was = FI.trial[step.sw[1]]
    set(step, v)
    FI.Next(v and not was and step.key or nil)
end
function FI.Question()
    if FI.q then return FI.q end
    local q, step = { key = "setup" }, FI.STEPS[FI.step]
    if FI.step == 0 then
        q.text = "Names and health. Click somebody to heal them."
        q.tip = FI.group and "This is your group." or "These people are pretend."
        q.buttons = { { "Show me more", function() FI.Next() end, true }, { "Keep it simple", function() FI.Save(true) end } }
        if radar().setup ~= "open" then q.buttons[3] = { "Leave it as it was", FI.Stop } end
    elseif not step then
        q.text = "That is your deck."
        q.tip = FI.group and "" or "The pretend party leaves now."
        q.buttons = { { "Done", function() FI.Save() end, true }, { "Again", function() FI.trial, FI.step, FI.asked = FI.Bare(), 0, {} show() end } }
    elseif step.key == "arr" then
        local now = FI.trial.sort == "smart" and "smart" or FI.trial.cols and "cols" or "rows"
        q.text = "How should a raid stand?"
        q.buttons = { { "Keep", function() FI.asked.arr = true FI.Next() end, true } }
        for i = #FI.HOW, 1, -1 do
            local h = FI.HOW[i]
            if h[1] == now then q.tip = h[3] end
            q.buttons[#q.buttons + 1] = { h[2], function() FI.trial.sort, FI.trial.cols = h[4], h[5] show() end, on = h[1] == now }
        end
    elseif FI.try then
        q.text = "Like this. Keep it?"
        q.tip = step.tip
        q.buttons = { { "Keep", function() answer(step, true) end, true }, { "Take it off", function() answer(step, false) end } }
    else
        q.text, q.tip = step.words(), step.tip
        q.buttons = { { "Yes", function() answer(step, true) end, true },
                      { "Try it", function() FI.try = true set(step, true) show(step.key) end }, { "No", function() answer(step, false) end } }
    end
    FI.q = q
    return q
end

-- ------------------------------------------------------------------ asked later: what there was nothing to show for
for i, key in ipairs({ "kick", "time", "mini" }) do
    local s = FI.BY[key]
    table.insert(AS.LIST, i, { key = "later_" .. key, words = s.words, icons = function() return {} end, tip = s.tip,
        free = function() local l = radar().later return type(l) == "table" and l[key] == true and s.can() end,
        done = function(yes)
            local r = radar()
            if r.later then r.later[key] = nil if not next(r.later) then r.later = nil end end
            local apply = RD.SwApply
            RD.SwApply = function() end
            for _, k in ipairs(s.sw) do RD.SetSw(k, yes) end
            RD.SwApply = apply
            RD.SwApply()
            if key == "mini" then for _, k in ipairs({ "ctimers", "cbtns" }) do AS.Kept()[k] = yes and "yes" or "no" end end
        end })
end

FI.events = CreateFrame("Frame")
for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "READY_CHECK" }) do pcall(FI.events.RegisterEvent, FI.events, e) end
FI.events:SetScript("OnEvent", function(_, event)
    if not FI.on or combat() then return end
    if event == "READY_CHECK" or grouped() ~= FI.group then FI.Pause() AS.Soon() end
end)
