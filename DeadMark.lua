--[[ BiSHealing / DeadMark.lua (NS.DM) - DEAD, AT A GLANCE (6 Dec 2026).

  Arn, 6 Dec: "when ive ran dungeons i always miss people that are dead, can you make something eye catchy that indicates
  dead but not too overwhelming" - "maybe a big icon that shows the ressurection spell for the class". He picked C of
  https://claude.ai/artifact/2Ux8YVo5t9tdkmXq7Nb4hp : a dead person's box carries your res spell's icon in the middle of the
  health bar, DIM (grey, still plainly seen) - and BRIGHT with a red ring (and the box's red outline) only when you could
  res them right now. Red = click it now, as everywhere on the deck. Someone else already ressing: dim, their name under it.

  THE CLICK IS THE BOX'S OWN (Mouse.lua FM.ApplyTo, 20 Oct): out of a fight every click on a dead box already resurrects
  with FM.ResSpell (Ancestral Spirit, Resurrection, Redemption, Revive - never Rebirth by itself). So nothing clickable is
  added on the bar; "can res now" = the box's clicks res (`sp.heal.__res`), they are in reach, nobody else is on it.

  IN A FIGHT (Arn: "in combat druid sees rebirth with the clickable botton on the bottom clicking row where earthshock on
  cure pips live hidden until its someone is dead"): a druid who knows Rebirth sees Rebirth's icon, bright while it is
  ready (our own clock: his cast, seeded out of a fight - the client's cooldown carries the GCD), and a secure Rebirth
  button sits in the box's icon row between the kick and the cures. A secure button keeps its click while unseen, so it is
  always there; its FACE shows only on a dead person, and its macro ([@unit,help,dead]) casts nothing on the living.
  Dead can be SECRET in a fight: then the client draws the face from the answer (SetAlphaFromBoolean), nothing is read.

  SWITCH: "Res icon" (rez), off until ticked (new extras start off), listed only when you have a res.
  COST: one look per paint of a box (EN.PaintStatus), a handful of calls; a one-second look again only while a mark shows
  out of a fight (range and a rival's res fire no event); in a fight, a paint where only the hidden answer can have changed
  hands that answer over and stops. Off: three events heard (the fight's edges, a new book), answered at once. ]]
local _, NS = ...
local RD, EN = NS.RD, NS.EN
if not (RD and EN) then return end
local DM = {}
NS.DM = DM

DM.REBIRTH = "Rebirth"
DM.REBIRTH_CD = 1800                -- 30 min when the client has not said (dev/BUFFS.md section 10)
DM.ICON_MAX, DM.ICON_MIN = 40, 12
DM.DIM = 0.55                       -- the dim icon's alpha (grey and darker, never hidden)
DM.EVERY = 1                        -- seconds between looks while a mark shows out of a fight
DM.FONT = "Fonts\\ARIALN.TTF"

table.insert(RD.SW, (function()
    local at
    for i, s in ipairs(RD.SW) do if s.group == "CLASS ROW" then at = i end end
    return (at or #RD.SW) + 1
end)(), { key = "rez", group = "DEAD", name = "Res icon", off = true,
    tip = "A dead person's box shows your res spell's icon, dim. It lights up with a red ring when you can res them right now (out of a fight, in reach, nobody else on it) - click the box. Druids in a fight: Rebirth's icon, and a Rebirth button in the box's bottom row." })
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.rez = true

local function plain(v) if NS.Plain then return NS.Plain(v) end return v end
local function secret(v) return NS.Secret and NS.Secret(v) or false end
local function combat() return InCombatLockdown and InCombatLockdown() and true or false end
local function now() return (GetTime and GetTime()) or 0 end
local function knows(spell)
    local FM = NS.FM
    return spell and FM and FM.BookIds and #FM.BookIds(spell) > 0 or false
end
local function tex(spell)
    if not (spell and C_Spell and C_Spell.GetSpellTexture) then return nil end
    local ok, t = pcall(NS.SpellPic, spell)
    return ok and t or nil
end

--- What you know, kept: read again when the book changes (SPELLS_CHANGED) and at every deck layout - never per paint,
--- which in a fight comes with every health change.
function DM.Learn()
    DM.spell = NS.FM and NS.FM.ResSpell and NS.FM.ResSpell() or nil
    DM.reb = knows(DM.REBIRTH)
    DM.learned = true
    DM.texOf = {}
end
--- Your res out of a fight (the box's own click), else nil.
function DM.Spell() if not DM.learned then DM.Learn() end return DM.spell end
function DM.Rebirth() if not DM.learned then DM.Learn() end return DM.reb end
function DM.On() return RD.Sw("rez") and RD.Deck and RD.Deck() and (DM.Spell() ~= nil or DM.Rebirth()) or false end
local function icon(spell)
    if not DM.learned then DM.Learn() end
    local t = DM.texOf[spell]
    if t == nil then t = tex(spell) or false DM.texOf[spell] = t end
    return t or nil
end

local forMe = RD.SwForMe
function RD.SwForMe(s)
    if s and s.key == "rez" then return DM.Spell() ~= nil or DM.Rebirth() end
    return forMe(s)
end

-- ------------------------------------------------------------------ Rebirth's clock

--- Is Rebirth ready? Our clock (your cast); out of a fight the client's plain answer seeds it.
function DM.RebirthReady()
    if DM.readyAt and now() < DM.readyAt then return false end
    return true
end
function DM.Seed()
    if combat() or not (C_Spell and C_Spell.GetSpellCooldown and DM.Rebirth()) then return end
    local ok, cd = pcall(C_Spell.GetSpellCooldown, DM.REBIRTH)
    if not ok or type(cd) ~= "table" then return end
    local st, dur = plain(cd.startTime), plain(cd.duration)
    if type(st) ~= "number" or type(dur) ~= "number" then return end
    if dur > 1.5 and st > 0 then DM.readyAt = st + dur          -- a real cooldown (the GCD is never one)
    elseif dur == 0 then DM.readyAt = nil end                    -- the client says ready: ends our clock early
end
function DM.OnCast(name)
    if name ~= DM.REBIRTH then return end
    DM.readyAt = now() + DM.REBIRTH_CD
    DM.Seed()                                                    -- (out of a fight the client's own length wins)
    DM.PaintAll()
end

-- ------------------------------------------------------------------ the mark on the box

function DM.Mark(sp)
    local e = sp and sp.en
    if not e then return nil end
    if e.dead then return e.dead end
    local m = CreateFrame("Frame", nil, e.box)
    local lvl = e.bar.GetFrameLevel and e.bar:GetFrameLevel()
    if type(lvl) == "number" and m.SetFrameLevel then m:SetFrameLevel(lvl + 5) end   -- over the bar, its bands, the word
    m:SetPoint("CENTER", e.bar, "CENTER", 0, 0)
    m.icon = m:CreateTexture(nil, "ARTWORK")
    m.icon:SetAllPoints(m)
    if m.icon.SetTexCoord then m.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    m.who = m:CreateFontString(nil, "OVERLAY")
    m.who:SetFont(DM.FONT, 10, "OUTLINE")
    m.who:SetPoint("BOTTOMRIGHT", e.bar, "BOTTOMRIGHT", -2, 2)
    m.who:SetJustifyH("RIGHT")
    m:Hide()
    e.dead = m
    return m
end

--- Dead? true / false, or the secret answer itself (second value true) - never tested when secret.
function DM.Dead(unit)
    if not (unit and UnitIsDeadOrGhost) then return false end
    local ok, d = pcall(UnitIsDeadOrGhost, unit)
    if not ok then return false end
    if secret(d) then return d, true end
    return plain(d) == true
end

local function hideMark(sp)
    local m = sp.en and sp.en.dead
    if m and m:IsShown() then
        m:Hide()
        m.state = nil
        if RD.AttnSet then RD.AttnSet(m, nil) end
    end
    if sp.deckPlate and RD.AttnSet then RD.AttnSet(sp.deckPlate, nil) end
    local r = sp.rezBtn
    if r and r.face then r.face:SetAlpha(0) end
end

--- One box: the mark, its light, the Rebirth button's face. Answers "lit" / "dim" / nil (no mark).
--- Where the mark stands: the middle of the bar, or (the ruler's boxes) at its left, who is ressing behind it.
function DM.Stand(m, e, at, key)
    m.at = key or nil
    m:ClearAllPoints()
    m.who:ClearAllPoints()
    if not at then
        m:SetPoint("CENTER", e.bar, "CENTER", 0, 0)
        m.who:SetFont(DM.FONT, 10, "OUTLINE")
        m.who:SetPoint("BOTTOMRIGHT", e.bar, "BOTTOMRIGHT", -2, 2)
        return
    end
    m:SetPoint("LEFT", e.bar, "LEFT", at.x, at.y)
    m.who:SetFont(NS.RU.FONT, at.least, "")
    m.who:SetPoint("LEFT", m, "RIGHT", 4 * at.m.u, 0)
end
function DM.Paint(sp)
    local e = sp and sp.en
    if not e then return nil end
    local unit = sp.unit
    if not (DM.On() and unit and e.box:IsShown()) then hideMark(sp) return nil end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not (okP and plain(isPlayer) == true) then hideMark(sp) return nil end   -- a dead mob or pet: no res for it
    if NS.IsPlayer and NS.IsPlayer(unit) then hideMark(sp) return nil end       -- you cannot res yourself: the word DEAD (30 Dec 2026, his own box)
    local dead, hidden = DM.Dead(unit)
    if not hidden and not dead then hideMark(sp) return nil end          -- (a hidden answer may not be tested)
    local fight = combat()
    local reb = DM.Rebirth()
    local spell = (fight and reb) and DM.REBIRTH or (DM.Spell() or (reb and DM.REBIRTH) or nil)
    if not spell then hideMark(sp) return nil end
    local m = DM.Mark(sp)
    local by, lit = nil, false
    if fight then
        lit = spell == DM.REBIRTH and DM.RebirthReady()
        -- A FIGHT'S PAINT, AGAIN (every health change of everyone, the answer often hidden): nothing changed but the
        -- answer - only it is handed over. The rest was set by the first paint of this fight.
        local key = unit .. spell .. (lit and "1" or "0")
        if hidden and m.fightKey == key and m:IsShown() then
            if m.SetAlphaFromBoolean then pcall(m.SetAlphaFromBoolean, m, dead, 1, 0) end
            local r = sp.rezBtn
            if r and r.face and r.face.SetAlphaFromBoolean then pcall(r.face.SetAlphaFromBoolean, r.face, dead, 1, 0) end
            return m.state
        end
        m.fightKey = hidden and key or nil                   -- (a plain answer always paints in full)
    else
        m.fightKey = nil
        by = NS.FN and NS.FN.ResBy and NS.FN.ResBy(unit) or nil     -- a claim, a res coming or landed (14 Dec)
        local clicks = sp.heal and sp.heal.__res and true or false
        local okR, r = pcall(C_Spell and C_Spell.IsSpellInRange or IsSpellInRange, spell, unit)
        r = okR and plain(r) or nil
        lit = clicks and not by and (r == true or r == 1)
    end
    -- the size: the bar's height, a little in from its edges
    local h = e.bar.GetHeight and e.bar:GetHeight()
    if type(h) ~= "number" or h <= 0 then h = DM.ICON_MAX + 4 end
    local s = math.max(DM.ICON_MIN, math.min(DM.ICON_MAX, h - 4))
    local at = sp.ru and NS.RU.At(sp, true) or nil
    if at then s = at.pic end
    if m.size ~= s then m:SetSize(s, s) m.size = s end
    if m.at ~= (at and sp.ru) then DM.Stand(m, e, at, at and sp.ru) end
    local t = icon(spell)
    if t ~= m.tex then m.icon:SetTexture(t) m.tex = t end
    if m.icon.SetDesaturated then m.icon:SetDesaturated(not lit) end
    m.icon:SetAlpha(lit and 1 or DM.DIM)
    m.who:SetText(by == true and "rez" or by or "")
    if RD.AttnSet then RD.AttnSet(m, lit and "red" or nil) end
    if sp.deckPlate and RD.AttnSet then RD.AttnSet(sp.deckPlate, (lit and not hidden) and "red" or nil) end
    -- shown: plainly dead, or the client draws it from the hidden answer
    if hidden then
        if m.SetAlphaFromBoolean then pcall(m.SetAlphaFromBoolean, m, dead, 1, 0) else m:SetAlpha(0) end
    else
        m:SetAlpha(1)
    end
    m:Show()
    -- the DEAD word steps aside for the icon (the word comes back when the mark goes: its cache is cleared)
    if sp.ru and not hidden then NS.RU.Fill(e.bg, NS.RU.DEAD) end
    -- ITS DARK GROUND GOES WITH IT, and `false` = "paint again": with nil a revived person's box looked settled and kept a black
    -- patch and the grey of the dead (29 Dec 2026, his raid pictures)
    if e.status and e.status.word == "DEAD" then
        e.status:Hide()
        if e.status.ruBack then e.status.ruBack:Hide() end
        e.status.word = false
    end
    if e.res then e.res:Hide() end                                       -- (this mark says who is ressing)
    -- the Rebirth button's face, the same way
    local r = sp.rezBtn
    if r and r.face then
        if r.icon.SetDesaturated then r.icon:SetDesaturated(not DM.RebirthReady()) end
        if hidden then
            if r.face.SetAlphaFromBoolean then pcall(r.face.SetAlphaFromBoolean, r.face, dead, 1, 0) else r.face:SetAlpha(0) end
        else
            r.face:SetAlpha(1)
        end
    end
    m.state = lit and "lit" or "dim"
    if not fight then DM.Again() end
    return m.state
end

function DM.PaintAll()
    for _, sp in ipairs(RD.spokes or {}) do
        if sp.en then DM.Paint(sp) end
    end
end

--- Out of a fight, while a mark shows: look again in a second (range, a rival's res, they stood up).
function DM.Again()
    if DM.armed or not (C_Timer and C_Timer.After) then return false end
    DM.armed = true
    C_Timer.After(DM.EVERY, function()
        DM.armed = nil
        if combat() then return end
        for _, sp in ipairs(RD.spokes or {}) do
            local m = sp.en and sp.en.dead
            if m and m:IsShown() then DM.Paint(sp) end
        end
    end)
    return true
end

-- ------------------------------------------------------------------ the Rebirth button in the icon row

--- The box's Rebirth button, sized and armed for this layout (out of a fight), or nil when it has no place: not a druid
--- who knows Rebirth, the switch off, nobody in the box. Radar's layout places it between the kick and the cures.
function DM.RowButton(sp, size, lvl)
    if not combat() and RD.Sw("rez") then DM.Learn() end         -- (a layout: what you know, read again)
    local r = sp and sp.rezBtn
    local want = not combat() and DM.On() and DM.Rebirth() and sp and sp.unit and size and size > 0 and not (NS.IsPlayer and NS.IsPlayer(sp.unit))
    if not want then
        if r and not combat() then r:Hide() r:SetAttribute("*type1", nil) r:SetAttribute("*macrotext1", nil) end
        return nil
    end
    if not r then
        r = CreateFrame("Button", nil, RD.frame, "SecureActionButtonTemplate")
        if r.RegisterForClicks then r:RegisterForClicks("AnyDown") end
        r.face = CreateFrame("Frame", nil, r)
        r.face:SetAllPoints(r)
        r.icon = r.face:CreateTexture(nil, "ARTWORK")
        r.icon:SetAllPoints(r.face)
        if r.icon.SetTexCoord then r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        r.icon:SetTexture(tex(DM.REBIRTH))
        r.face:SetAlpha(0)
        sp.rezBtn = r
    end
    r:SetSize(size, size)
    if type(lvl) == "number" then r:SetFrameLevel(lvl + RD.ROW_UP + 1) end      -- the kick's and the cures' own level
    local macro = "/cast [@" .. sp.unit .. ",help,dead] " .. DM.REBIRTH
    if r.macro ~= macro then
        r:SetAttribute("*type1", "macro")
        r:SetAttribute("*macrotext1", macro)
        r.macro = macro
    end
    r:Show()
    return r
end

--- The dead have no use for their mana: its row goes quiet under the Rebirth button, seen only with the button's face (30 Dec
--- 2026, Arn's own screenshot: the picture lay on the "%"). On the row's level, under every sign, cast and cure. Out of a fight.
function DM.Quiet(r, foot)
    if not (r and r.face) or combat() then return false end
    if not foot then if r.quiet then r.quiet:Hide() end return false end
    local q = r.quiet
    if not q then
        q = CreateFrame("Frame", nil, r.face)
        q.tex = q:CreateTexture(nil, "BACKGROUND")
        q.tex:SetAllPoints(q)
        r.quiet = q
    end
    q:ClearAllPoints()
    q:SetAllPoints(foot)
    local lvl = foot.GetFrameLevel and foot:GetFrameLevel()
    if type(lvl) == "number" then q:SetFrameLevel(lvl + 1) end
    NS.RU.Fill(q.tex, NS.RU.FOOT)
    q:Show()
    return true
end

-- ------------------------------------------------------------------ hooks and events

local paintStatus = EN.PaintStatus
function EN.PaintStatus(sp)
    local w = paintStatus(sp)
    if DM.On() or (sp and sp.en and sp.en.dead and sp.en.dead:IsShown()) then DM.Paint(sp) end
    return w
end

local onCast = RD.OnCast
function RD.OnCast(unit, spellID, ...)
    local r = onCast(unit, spellID, ...)
    if DM.On() and DM.Rebirth() and (NS.IsPlayer and NS.IsPlayer(unit)) == true then
        local id = plain(spellID)
        if type(id) == "number" and C_Spell and C_Spell.GetSpellName then
            local ok, name = pcall(C_Spell.GetSpellName, id)
            if ok then DM.OnCast(plain(name)) end
        end
    end
    return r
end

-- the fight's edges (and a new book): heard always, answered at once while the switch is off
DM.events = CreateFrame("Frame")
pcall(DM.events.RegisterEvent, DM.events, "PLAYER_REGEN_ENABLED")
pcall(DM.events.RegisterEvent, DM.events, "PLAYER_REGEN_DISABLED")
pcall(DM.events.RegisterEvent, DM.events, "SPELLS_CHANGED")
DM.events:SetScript("OnEvent", function(_, e)
    if e == "SPELLS_CHANGED" then DM.learned = nil return end
    if not DM.On() then return end
    if e == "PLAYER_REGEN_ENABLED" then DM.Seed() end
    DM.PaintAll()                                                -- (a fight: the druid's Rebirth icon; after: the res)
end)
