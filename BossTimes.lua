--[[ BiSHealing / BossTimes.lua (NS.BT) - WHAT THE BOSS DOES NEXT (27 Dec 2026).

  Arn: "can we make it learn mechanics we have not teached it?" - "yes build the boss learning and swap those four signs".
  The game will not let an addon pick a debuff on a friend by its spell (Blizzard's CanApplyIdentityCandidateFilters), so
  "don't cure", "no heals land", "healed for less" and "heal past a line" cannot be drawn when they happen. But a boss keeps
  its times, and a combat log names everything: dev/bosslearn.py reads the raid nights, learns each boss by itself, tries
  every pull against the others, and writes BossBook.lua - only what came true at least 85 of 100 times.

  IN THE FIGHT: the pull (ENCOUNTER_START) starts the clock. BT.SHOW seconds before something lands, a line over the deck
  says what, on whom, and counts down. Two lines at most. `clock` rows keep their pace by themselves. `school` + `many` rows
  are also HEARD: so many people of yours hit by that school at once (UNIT_COMBAT names person and school, plainly) sets the
  clock again. A row that lost its place says nothing until it finds it again: quiet is better than wrong.
  THE FOUR SIGNS, SAID IN WORDS: the boss's debuffs off Debuffs.lua, for BT.NOTE seconds at the pull and at a ready check
  after a wipe. "Don't cure" stays up all fight when your own cures would take it off.

  The steps (BT.New, BT.Hit, BT.Pass) are the same as `play` in dev/bosslearn.py: change both, or the proof is worth nothing.
  ON THE TANK (27 Dec, Arn's pick): the last BT.BOX seconds of a hit on the tank also stand on the main tank's box, on the
  notification row under the health: its picture, its word, the seconds.
  Nothing takes a click, nothing is said in chat, no secret is read. COST: between pulls nothing runs. In a known fight one
  look each 0.1 s; UNIT_COMBAT only for a boss with a heard row. Switch "What the boss does next", on. ]]
local _, NS = ...
local RD = NS.RD
if not RD then return end
local BT = {}
NS.BT = BT

BT.SHOW, BT.NOW = 6, 1.5             -- seconds ahead it is said; how long "now" stands
BT.NEAR, BT.MISS, BT.HALF, BT.BURST = 3, 4, 0.5, 1      -- as in dev/bosslearn.py
BT.NOTE, BT.EVERY, BT.MAX = 10, 0.1, 2
BT.BOX = 3                           -- the last seconds of a hit on the tank, on the tank's own box
BT.H, BT.GAP, BT.MIN_W, BT.MAX_W = 20, 2, 200, 420
BT.FONT = "Fonts\\ARIALN.TTF"
BT.PLATE = { 0.05, 0.06, 0.07, 0.92 }
BT.COL = { next = { 1.00, 0.76, 0.30, 1 }, now = { 1.00, 0.35, 0.31, 1 }, note = { 0.37, 0.69, 1.00, 1 } }      -- art
BT.WHO = { all = "everyone", tank = "the tank", some = "a few of you", one = "one of you" }

table.insert(RD.SW, (function()
    local at
    for i, s in ipairs(RD.SW) do if s.key == "bossdebuff" then at = i end end
    return (at or #RD.SW) + 1
end)(), { key = "bosstimes", group = "BOSS", name = "What the boss does next",
    tip = "A line over the deck a few seconds before a boss does something big: what, on whom, and the seconds. The last 3 seconds of a hit on the tank also show on the tank's box. Learned from raid logs, and only what kept its time. Also says at the pull what not to cure and where heals land weaker." })
if RD.SW_PRESETS and RD.SW_PRESETS.full then RD.SW_PRESETS.full.bosstimes = true end

local function secret(v) return NS.Secret and NS.Secret(v) or false end
local function plain(v) if v == nil or secret(v) then return nil end return v end
function BT.On() return RD.Sw("bosstimes") and RD.On() and true or false end      -- (over the deck: on classic, or with the deck hidden, there is none)

-- ------------------------------------------------------------------ the clock of one row (dev/bosslearn.py: play)

function BT.New(row) return { row = row, due = row.first } end
--- So many were hit at once at `t`: its clock is set again. false = that was something else.
function BT.Hit(st, t)
    local row = st.row
    if not row.every then return false end
    if st.last and t - st.last < BT.HALF * row.every then return false end
    if not st.last and st.due and t < st.due - math.max(BT.NEAR, BT.HALF * st.due) then return false end
    st.last, st.due = t, t + row.every
    return true
end
--- Time went by: a row BT.MISS late goes on by its own pace, or keeps quiet until it is heard.
function BT.Pass(st, t)
    while st.due and t > st.due + BT.MISS do
        st.last = st.due
        st.due = st.row.clock and st.row.every and st.due + st.row.every or nil
    end
    return st.due
end
--- `unit` was hit by a school at `t`: the moment it began, once enough different people were hit within BT.BURST.
function BT.Heard(st, unit, t)
    local seen = st.seen
    if not seen then seen = {} st.seen = seen end
    seen[unit] = t
    local n, from = 0, t
    for u, at in pairs(seen) do
        if t - at > BT.BURST then seen[u] = nil
        else n = n + 1 if at < from then from = at end end
    end
    if n < st.row.many then return nil end
    local again = st.burst and t - st.burst <= BT.BURST
    st.burst = t
    if again then return nil end
    return from
end

-- ------------------------------------------------------------------ what to say

local function spellName(id, fallback)
    local ok, n = pcall(function() return C_Spell.GetSpellName(id) end)
    n = ok and plain(n) or nil
    return type(n) == "string" and n ~= "" and n or fallback or "?"
end
local function icon(id)
    local ok, t = pcall(function() return C_Spell.GetSpellTexture(id) end)
    return ok and t or 134400
end

--- The boss's debuffs a healer must know about, as words: { id, text, keep }. By what the logs saw, and by our own list's
--- "where" for a boss nobody has a log of yet.
function BT.Care(id, name)
    local out, had, list = {}, {}, NS.DD and NS.DD.LIST or {}
    local mine = NS.DC and NS.DC.MyTypes and NS.DC.MyTypes() or {}
    local function add(spell)
        local r = list[spell]
        if not r or had[spell] then return end
        had[spell] = true
        local n = spellName(spell, r.name)
        if r.act == "nodispel" then
            if r.dtype and mine[r.dtype] then out[#out + 1] = { id = spell, text = "Don't cure " .. n, keep = true } end
        elseif r.act == "reduce" then
            out[#out + 1] = { id = spell, text = ("%s: heals %d%% weaker"):format(n, math.floor((r.cut or 0) * 100 + 0.5)) }
        elseif r.act == "noheal" then out[#out + 1] = { id = spell, text = n .. ": no heals land" }
        elseif r.act == "past" then
            out[#out + 1] = { id = spell, text = ("%s: heal past %d%%"):format(n, math.floor((r.pct or 0) * 100 + 0.5)) }
        end
    end
    local e = NS.BOSSBOOK and NS.BOSSBOOK.bosses[id]
    for _, s in ipairs(e and e.care or {}) do add(s) end
    if type(name) == "string" and name ~= "" then
        local more = {}
        for s, r in pairs(list) do if r.where and r.where:find(name, 1, true) == 1 then more[#more + 1] = s end end
        table.sort(more)
        for _, s in ipairs(more) do add(s) end
    end
    return out
end

--- What stands over the deck now: { id, text, who, left, tone }, the soonest first.
function BT.Lines(t)
    local out = {}
    for _, st in ipairs(BT.rows or {}) do
        local due = BT.Pass(st, t)
        local left = due and due - t
        -- a heard hit moves `due` on at once: "now" still stands for its moment
        if st.last and t - st.last <= BT.NOW and t >= st.last then left = 0 end
        if left and left <= BT.SHOW and left >= -BT.NOW then
            out[#out + 1] = { id = st.row.id, text = spellName(st.row.id, st.row.name), who = BT.WHO[st.row.who], left = math.max(0, left),
                             tank = st.row.who == "tank" or nil }
        end
    end
    table.sort(out, function(a, b) if a.left ~= b.left then return a.left < b.left end return a.id < b.id end)
    while #out > BT.MAX do out[#out] = nil end
    for _, c in ipairs(BT.care or {}) do
        if #out < BT.MAX and (c.keep or t < BT.NOTE) then out[#out + 1] = { id = c.id, text = c.text, note = true } end
    end
    return out
end

-- ------------------------------------------------------------------ the lines over the deck

local function host()
    if RD.Active and RD.Active() and RD.frame and RD.frame:IsShown() then return RD.frame end
    return nil
end
local function line(i)
    local l = BT.win.lines[i]
    if l then return l end
    l = CreateFrame("Frame", nil, BT.win)
    l:SetHeight(BT.H)
    l.bg = l:CreateTexture(nil, "BACKGROUND")
    l.bg:SetAllPoints(l)
    l.bg:SetColorTexture(BT.PLATE[1], BT.PLATE[2], BT.PLATE[3], BT.PLATE[4])
    l.bar = l:CreateTexture(nil, "ARTWORK")
    l.bar:SetPoint("TOPLEFT", l, "TOPLEFT") l.bar:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT")
    l.bar:SetWidth(3)
    l.icon = l:CreateTexture(nil, "ARTWORK")
    l.icon:SetSize(BT.H - 4, BT.H - 4)
    l.icon:SetPoint("LEFT", l, "LEFT", 6, 0)
    l.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    l.secs = l:CreateFontString(nil, "OVERLAY")
    l.secs:SetFont(BT.FONT, 15, "")
    l.secs:SetPoint("RIGHT", l, "RIGHT", -6, 0)
    l.text = l:CreateFontString(nil, "OVERLAY")
    l.text:SetFont(BT.FONT, 13, "")
    l.text:SetTextColor(1, 1, 1, 1)
    l.text:SetPoint("LEFT", l.icon, "RIGHT", 5, 0)
    l.text:SetPoint("RIGHT", l.secs, "LEFT", -5, 0)
    l.text:SetJustifyH("LEFT")
    l.text:SetWordWrap(false)
    BT.win.lines[i] = l
    return l
end
--- The deck's top edge (your mana's strip hangs over its frame) and its foot; nil with no deck on the screen.
function BT.Head()
    local h = host()
    if not h then return nil end
    -- the mana strip hangs over the deck's frame, the black box under it (Arn, 27 Dec, a picture: the line lay on his mana)
    local function shown(x) return x and x.IsShown and x:IsShown() and x or h end
    local head, foot = shown(NS.EN and NS.EN.rail), shown(RD.bbRail)
    if head == h and NS.RU and NS.RU.On() then head = shown(NS.RU.strip) end      -- (no mana strip: its row still stands there)
    head = NS.TP and head ~= h and NS.TP.Head() or head                            -- (your charges stand over it)
    return head, foot, h
end
--- The window: over the deck's top edge, under its foot when the screen ends there, high on the screen with no deck.
function BT.Place()
    local w, h = BT.win, host()
    if not w then
        w = CreateFrame("Frame", nil, UIParent)
        w.lines = {}
        w:SetFrameStrata("MEDIUM")
        w:EnableMouse(false)
        w:SetSize(BT.MIN_W, BT.H)
        w:Hide()
        BT.win = w
    end
    w:ClearAllPoints()
    BT.under = false
    if h then
        local head, foot = BT.Head()
        local need = BT.MAX * (BT.H + BT.GAP)
        local ok, top, wide = pcall(function() return head:GetTop() * head:GetEffectiveScale(), h:GetWidth() end)
        local okS, screen = pcall(function() return UIParent:GetHeight() * UIParent:GetEffectiveScale() end)
        top = ok and plain(top) or nil
        wide = ok and plain(wide) or nil
        screen = okS and plain(screen) or nil
        local okC, scale = pcall(function() return h:GetEffectiveScale() / UIParent:GetEffectiveScale() end)
        if okC and plain(scale) and scale > 0 then w:SetScale(scale) end
        BT.under = (top and screen and top + need * (plain(scale) or 1) > screen) and true or false
        w:SetWidth(math.max(BT.MIN_W, math.min(BT.MAX_W, wide or BT.MIN_W)))
        if BT.under then w:SetPoint("TOPLEFT", foot, "BOTTOMLEFT", 0, -BT.GAP - 1)
        else
            local room = NS.RI and NS.RI.Room and NS.RI.Room() or 0      -- (a missing buff's letters stand there: over them)
            w:SetPoint("BOTTOMLEFT", head, "TOPLEFT", 0, BT.GAP + 1 + room / (okC and plain(scale) and scale > 0 and scale or 1))
        end
    else
        w:SetScale(1)
        w:SetWidth(BT.MIN_W + 40)
        w:SetPoint("TOP", UIParent, "TOP", 0, -140)
    end
    return w
end
function BT.Paint(lines)
    local w = BT.win
    if not w then return 0 end
    for i, d in ipairs(lines) do
        local l = line(i)
        if l.at ~= i or l.under ~= BT.under then
            l.at, l.under = i, BT.under
            l:ClearAllPoints()
            local y = (i - 1) * (BT.H + BT.GAP)
            if BT.under then l:SetPoint("TOPLEFT", w, "TOPLEFT", 0, -y) l:SetPoint("TOPRIGHT", w, "TOPRIGHT", 0, -y)
            else l:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 0, y) l:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, y) end
        end
        if l.id ~= d.id then l.id = d.id l.icon:SetTexture(icon(d.id)) end
        local text = d.who and (d.text .. "  |cffa9adb8" .. d.who .. "|r") or d.text
        if l.said ~= text then l.said = text l.text:SetText(text) end
        local s = d.left and math.ceil(d.left)
        local secs = not s and "" or s > 0 and tostring(s) or "now"
        if l.left ~= secs then l.left = secs l.secs:SetText(secs) end
        local tone = d.note and "note" or (s and s <= 2) and "now" or "next"
        if l.tone ~= tone then
            local c = BT.COL[tone]
            l.tone = tone
            l.bar:SetColorTexture(c[1], c[2], c[3], c[4])
            l.secs:SetTextColor(c[1], c[2], c[3], c[4])
        end
        l:Show()
    end
    for i = #lines + 1, #w.lines do w.lines[i]:Hide() end
    w:SetShown(#lines > 0)
    return #lines
end

--- The main tank's box: the first the deck lifts to the top (nobody lifted: none).
function BT.TankBox()
    local i = host() and RD.Deck and RD.Deck() and (RD.deckTanks or 0) > 0 and RD.conOrder and RD.conOrder[1]
    local sp = i and RD.spokes and RD.spokes[i]
    return sp and sp.unit and sp.en and sp or nil
end
BT.words = {}                        -- spell -> what SG.Note writes
function BT.NoteOf(d)
    local n = BT.words[d.id]
    if not n then
        local name = d.text:upper()
        -- its last word alone, big ("Wild Slash" = SLASH 2): the line over the deck says it in full
        n = { icon = icon(d.id), words = { (name:match("(%S+)$") or name) .. " #", "#" }, col = BT.COL.now, count = true }
        BT.words[d.id] = n
    end
    return n
end
--- The hit that lands on the tank next, on the tank's box. One text a second, nothing the rest of the time.
function BT.Box(lines)
    local hit
    for _, d in ipairs(lines) do if d.tank and d.left <= BT.BOX then hit = d break end end
    local sp = hit and BT.TankBox() or nil
    local on = BT.onBox
    if on and on.sp ~= sp then NS.SG.Note(on.sp, "boss", nil) BT.onBox, on = nil, nil end
    if not sp then return false end
    local n = math.ceil(hit.left)
    n = n > 0 and n or "!"
    if on and on.id == hit.id and on.n == n and on.g == sp.sgGeo then return true end
    NS.SG.Note(sp, "boss", BT.NoteOf(hit), n)
    BT.onBox = { sp = sp, id = hit.id, n = n, g = sp.sgGeo }
    return true
end

-- ------------------------------------------------------------------ a pull

function BT.Now() return GetTime() - (BT.from or GetTime()) end
function BT.Tick()
    local t = BT.Now()
    local lines = BT.Lines(t)
    BT.Paint(lines)
    BT.Box(lines)
    if BT.untilAt and t >= BT.untilAt then BT.Stop() return 0 end
    if #lines == 0 and not BT.ears and t >= BT.NOTE then           -- every row had its say: nothing runs for the rest of the fight
        for _, st in ipairs(BT.rows or {}) do if st.due then return 0 end end
        BT.Stop()
    end
    return #lines
end
BT.drive = CreateFrame("Frame")
BT.drive:Hide()
BT.drive:SetScript("OnUpdate", function(self, dt)
    self.acc = (self.acc or 0) + (dt or 0)
    if self.acc < BT.EVERY then return end
    self.acc = 0
    BT.Tick()
end)
local function run(rows, care, untilAt)
    BT.Stop()
    if #rows == 0 and #care == 0 then return false end
    BT.rows, BT.care, BT.from, BT.untilAt, BT.running = {}, care, GetTime(), untilAt, true
    for i, r in ipairs(rows) do BT.rows[i] = BT.New(r) end
    BT.Place()
    BT.Tick()
    BT.drive.acc = 0
    BT.drive:Show()
    return true
end
function BT.Start(id, name)
    if not BT.On() then return false end
    local e = NS.BOSSBOOK and NS.BOSSBOOK.bosses[id]
    local care = BT.Care(id, name)
    local keep = false
    for _, c in ipairs(care) do keep = keep or c.keep end
    local rows = e or {}
    if not run(rows, care, #rows == 0 and not keep and BT.NOTE or nil) then return false end
    for _, st in ipairs(BT.rows) do
        if st.row.many then BT.ears = pcall(BT.ev.RegisterEvent, BT.ev, "UNIT_COMBAT") break end
    end
    return true
end
function BT.Stop()
    BT.drive:Hide()
    if BT.ears then BT.ev:UnregisterEvent("UNIT_COMBAT") BT.ears = nil end
    BT.rows, BT.care, BT.running, BT.untilAt = nil, nil, nil, nil
    if BT.win then BT.win:Hide() end
    BT.Box({})
end

--- A ready check after a wipe: what this boss does first, and what to know, before the pull.
function BT.Ready()
    local b = BT.wiped
    if not (b and BT.On()) or BT.pulled then return false end
    local e, care = NS.BOSSBOOK and NS.BOSSBOOK.bosses[b.id], {}
    for _, c in ipairs(BT.Care(b.id, b.name)) do care[#care + 1] = { id = c.id, text = c.text } end
    for _, r in ipairs(e or {}) do
        care[#care + 1] = { id = r.id, text = ("%s after %d s%s"):format(spellName(r.id, r.name), r.first, r.every and (", every %d s"):format(r.every) or "") }
    end
    return run({}, care, BT.NOTE)
end

-- your own group only (a raid by raidN alone: you and your party come under two names there)
local RAID, PARTY = {}, { player = true, party1 = true, party2 = true, party3 = true, party4 = true }
for i = 1, 40 do RAID["raid" .. i] = true end
local function mine(unit)
    local ok, raid = pcall(IsInRaid)
    return ((ok and plain(raid)) and RAID or PARTY)[unit]
end
BT.ev = CreateFrame("Frame")
BT.ev:SetScript("OnEvent", function(_, event, a, b, _, _, school, success)
    if event == "UNIT_COMBAT" then
        if secret(a) or not BT.rows or plain(b) ~= "WOUND" then return end
        school = plain(school)
        if type(school) ~= "number" then return end
        local own, t
        for _, st in ipairs(BT.rows) do
            if st.row.many and st.row.school == school then
                if own == nil then own, t = mine(a) or false, BT.Now() end
                local from = own and BT.Heard(st, a, t)
                if from then BT.Pass(st, from) BT.Hit(st, from) end
            end
        end
    elseif event == "ENCOUNTER_START" then
        BT.pulled = { id = plain(a), name = plain(b) }
        BT.Start(BT.pulled.id or 0, BT.pulled.name)
    elseif event == "ENCOUNTER_END" then
        BT.wiped = plain(school) ~= 1 and BT.pulled or nil           -- (id, name, difficulty, size, success)
        BT.pulled = nil
        BT.Stop()
    elseif event == "READY_CHECK" then BT.Ready()
    elseif event == "PLAYER_ENTERING_WORLD" then BT.pulled, BT.wiped = nil, nil BT.Stop() end
end)
for _, e in ipairs({ "ENCOUNTER_START", "ENCOUNTER_END", "READY_CHECK", "PLAYER_ENTERING_WORLD" }) do pcall(BT.ev.RegisterEvent, BT.ev, e) end

if RD.SwApply then
    local swApply = RD.SwApply
    function RD.SwApply(...)
        local r = swApply(...)
        if BT.running and not BT.On() then BT.Stop() end
        return r
    end
end

--- /bish bosstimes test: a made-up boss for half a minute, to see the lines out of a raid.
BT.TEST = { { id = 1292328, name = "Ruinous Blight", who = "all", first = 6, every = 11, clock = true },
            { id = 1250494, name = "Wild Slash", who = "tank", first = 9 } }
function BT.Test()
    return run(BT.TEST, { { id = 1271351, text = "Don't cure " .. spellName(1271351, "Lunar Mark") } }, 26)
end
--- The book in words: a boss a line.
function BT.Say()
    local P, n, w = NS.Print or print, 0, 0
    local ids = {}
    for id, e in pairs(NS.BOSSBOOK and NS.BOSSBOOK.bosses or {}) do if #e > 0 then ids[#ids + 1] = id w = w + #e end end
    table.sort(ids)
    P("what the bosses do, learned from %d pulls: %d warnings for %d bosses", NS.BOSSBOOK and NS.BOSSBOOK.pulls or 0, w, #ids)
    for _, id in ipairs(ids) do
        local e, out = NS.BOSSBOOK.bosses[id], {}
        for _, r in ipairs(e) do
            out[#out + 1] = ("%s %ds%s"):format(r.name, r.first, r.every and ("/" .. math.floor(r.every + 0.5) .. "s") or "")
            n = n + 1
        end
        P("  %s: %s", e.name, table.concat(out, ", "))
    end
    return n
end
