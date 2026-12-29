--[[ BiSHealing :: ShieldAlarm.lua (NS.SA) - THE SHIELD ALARM, AND THE REMINDERS ON THE DECK (15 Dec 2026).

  Arn, 15 Dec, after our raid logs showed his Water Shield EMPTY about 40% of boss time (12 and 13 Dec: 104 and 59 heal
  crits landed with no shield to pay an orb; an orb = 2% of max mana, the recast costs nothing): "can you add that [the
  options' reminders] to the new one so i can turn it on here and make it remind me more prominently". His pick B of
  https://claude.ai/artifact/7aHVXZggZ9LkaWFNYLWg8Y: a band the deck's full width over the boxes.

  THE BAND. Your own buffs are secret in a fight, so the addon never asks whether the shield is up. The GAME draws it:
  under, a red band with the buff's name, pulsing (the client's own animation - no Lua per frame); over it, the client's
  aura button for that buff (an AuraContainer slot filtered to the book's ids for it, sized to the whole band in its
  creation - FA.Placed), dressed in one black texture. Shield up = the button stands = black over the red. The last orb
  gone = the client takes the button away = the red shows, the moment the drop sound plays. The same road as the BiS>
  now shield button (SelfBuff.lua FS.MakeBadge), wider. Looks only: no mouse, nothing to click near the boxes.
  Built and sized out of a fight only (the deck lays out only then); a new width or a new rank builds a new container.

  THE REMINDERS GROUP in BiS>Deck's DECK tab: "Watch my buff" and "Sound when it drops" are the options window's own
  two settings (selfBuffs.none / buffQuiet - one truth, RD.Sw / RD.SetSw wrapped, like Cues.lua's), kept out of the
  presets (`layout`, so BARE / LEAN / FULL never turn a reminder off); "Shield alarm" (`shieldalarm`, off until ticked,
  `layout` too); a sound row under them: a click opens
  the sound pop-out (the game's own sounds + a box for any id). ]]
local ADDON, NS = ...
NS = NS or {}
local RD, FS = NS.RD, NS.FS
if not (RD and FS) then return end

local SA = {}
NS.SA = SA

SA.H = 16                                   -- the band's height
SA.GAP = 3                                  -- between the band and the boxes
SA.RED = RD.ATTN_RED or { 1.00, 0.15, 0.15, 1 }      -- the deck's red -- art
SA.COVER = { 0, 0, 0, 1 }                   -- the game's cover: the deck's black
SA.WORD = { 1, 1, 1, 1 }
SA.PULSE_LOW, SA.PULSE_SECONDS = 0.35, 0.6  -- FS.MakeBadge's breath
SA.FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
SA.made = 0

local function fight() return (InCombatLockdown and InCombatLockdown()) and true or false end

--------------------------------------------------------------------
-- the switches
--------------------------------------------------------------------
local at
for i, s in ipairs(RD.SW) do if s.group == "BOSS" then at = i end end
local REM = {
    { key = "buffwatch", group = "REMINDERS", name = "Watch my buff", layout = true,
      tip = "Your own buff (Water Shield, Inner Fire...): named in the header when it is not on you, and its button on the deck. Off: nothing is watched - no word, no sound, no alarm. The same setting as the options window's \"watch my buff\"." },
    { key = "buffsound", group = "REMINDERS", name = "Sound when it drops", layout = true,
      tip = "A sound the moment your buff falls off - the game plays it, so it works mid-fight. The same setting as the options window's." },
    { key = "shieldalarm", group = "REMINDERS", name = "Shield alarm", off = true, layout = true,
      tip = "A red band across the top of the deck while your watched buff is not on you - mid-fight too: the game covers it while the buff is up. It steps aside while \"Missing buffs roll in\" is on: that is the big one." },
}
for k, s in ipairs(REM) do table.insert(RD.SW, (at or #RD.SW) + k, s) end
RD.SW_OFF = RD.SW_OFF or {}
RD.SW_OFF.shieldalarm = true

--- Watch my buff, quietly (the slash command's road prints a report; a tick in the panel should not).
function SA.SetWatch(on)
    if FS.SetWatching then FS.SetWatching(on and true or false) end
end
--- Sound when it drops, quietly: the same field the options' row and /bish buffsound write.
function SA.SetSound(on)
    local d = NS.DB and NS.DB()
    if type(d) ~= "table" then return end
    d.buffQuiet = not on
    if FS.Sounds then FS.Sounds() end
    if NS.FK and NS.FK.Save then NS.FK.Save(d.binds or {}) end      -- the options' road: it outlives a restart
end

local sw, setSw = RD.Sw, RD.SetSw
RD.Sw = function(key)
    if key == "buffwatch" then return FS.Watching() and true or false end
    if key == "buffsound" then return not (FS.Quiet and FS.Quiet()) end
    return sw(key)
end
RD.SetSw = function(key, on)
    if key == "buffwatch" then SA.SetWatch(on) return RD.SwApply() end
    if key == "buffsound" then SA.SetSound(on) return RD.SwApply() end
    return setSw(key, on)
end

--- THE SOUND PICKER (Arn, 15 Dec: "I want to be able to change the sounds from here, make a pop out with some already
--- selected and a box to type if they know the number"). The row under "Sound when it drops" opens a pop-out beside it:
--- the game's own sounds (FILE ids - the client's aura sound takes only those; names out of the community listfile,
--- 15 Dec) - a click picks one and plays it - and a box for any number. The same field /bish buffsound writes.
SA.SOUNDS = {
    { id = 567474, name = "Countdown tick" },        -- sound/interface/ui_battlegroundcountdown_timer.ogg (Arn's pick, 23 Sep)
    { id = 567458, name = "Alarm clock 3" },         -- sound/interface/alarmclockwarning3.ogg (heard 23 Sep)
    { id = 567399, name = "Alarm clock 2" },         -- sound/interface/alarmclockwarning2.ogg
    { id = 567436, name = "Alarm clock 1" },         -- sound/interface/alarmclockwarning1.ogg
    { id = 567397, name = "Raid warning" },          -- sound/interface/raidwarning.ogg
    { id = 567409, name = "Ready check" },           -- sound/interface/readycheck.ogg
    { id = 567488, name = "PvP warning" },           -- sound/interface/pvpwarning.ogg
    { id = 567416, name = "Map ping" },              -- sound/interface/mapping.ogg
}
SA.PICK_W, SA.PICK_ROW = 170, 16
function SA.NameOf(id)
    for _, s in ipairs(SA.SOUNDS) do if s.id == id then return s.name end end
    return nil
end
function SA.Word()
    local f = FS.File and FS.File()
    local n = SA.NameOf(f)
    return n and ("Sound: %s"):format(n) or ("Sound: %s"):format(tostring(f or "?"))
end
--- Keep a sound (a file id): the same two fields /bish buffsound writes, the client's sounds registered again, and play it.
function SA.SetFile(id)
    id = tonumber(id)
    local d = NS.DB and NS.DB()
    if not id or id <= 0 or type(d) ~= "table" then return false end
    d.buffSound, d.buffQuiet = id, false
    if FS.Sounds then FS.Sounds() end
    if NS.FK and NS.FK.Save then NS.FK.Save(d.binds or {}) end      -- it outlives a restart
    if FS.Play then FS.Play(id) end
    if RD.PaintSwitches then RD.PaintSwitches() end
    if SA.pick and SA.pick:IsShown() then SA.PaintPick() end
    return true
end

local function lit(self, on) self.wash:SetShown(on) self.bar:SetShown(on) end
local function hoverRow(parent, w, h, font, size)
    local c = RD.PHOS or { 0.3, 1, 0.6 }        -- the switch rows' own wash -- art
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(w, h)
    row.wash = row:CreateTexture(nil, "BACKGROUND")
    row.wash:SetAllPoints(row)
    row.wash:SetColorTexture(c[1], c[2], c[3], 0.14)
    row.wash:Hide()
    row.bar = row:CreateTexture(nil, "ARTWORK")
    row.bar:SetPoint("TOPLEFT", row, "TOPLEFT")
    row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT")
    row.bar:SetWidth(2)
    row.bar:SetColorTexture(1, 0.31, 0.66, 1)   -- the rows' hover bar (RD.BuildSortRow) -- art
    row.bar:Hide()
    row.text = row:CreateFontString(nil, "OVERLAY")
    row.text:SetFont(font, size or 10, "")
    row.text:SetTextColor(1, 1, 1, 1)
    return row
end

--- The pop-out, built on first need, a child of the switches panel (it goes when the window goes).
function SA.BuildPick(p, font)
    if SA.pick then return SA.pick end
    local w, rh = SA.PICK_W, SA.PICK_ROW
    local f = CreateFrame("Frame", nil, p)
    f:SetSize(w, 22 + #SA.SOUNDS * rh + 30)
    if f.SetFrameStrata then f:SetFrameStrata("DIALOG") end
    if f.EnableMouse then f:EnableMouse(true) end              -- clicks on it never fall through to the deck
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints(f)
    f.bg:SetColorTexture(0, 0, 0, 0.95)
    f.edge = {}
    local ec = RD.PHOS or { 0.3, 1, 0.6 }       -- the panel's own edge -- art
    for i, pt in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 },
                          { "TOPLEFT", "BOTTOMLEFT", 1, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 } }) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetPoint(pt[1], f, pt[1])
        t:SetPoint(pt[2], f, pt[2])
        if pt[3] == 1 then t:SetWidth(1) else t:SetHeight(1) end
        t:SetColorTexture(ec[1], ec[2], ec[3], 0.6)
        f.edge[i] = t
    end
    f.title = f:CreateFontString(nil, "OVERLAY")
    f.title:SetFont(font, 9, "")
    f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -6)
    f.title:SetTextColor(ec[1], ec[2], ec[3], 1)
    f.title:SetText("PICK A SOUND - CLICK TO HEAR IT")
    f.rows = {}
    for i, snd in ipairs(SA.SOUNDS) do
        local row = hoverRow(f, w - 8, rh, font, 10)
        row:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -20 - (i - 1) * rh)
        row.text:SetPoint("LEFT", row, "LEFT", 16, 0)
        row.text:SetText(snd.name)
        row.num = row:CreateFontString(nil, "OVERLAY")
        row.num:SetFont(font, 9, "")
        row.num:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row.num:SetTextColor(0.6, 0.6, 0.6, 1)  -- the id, quiet -- art
        row.num:SetText(tostring(snd.id))
        row.dot = row:CreateTexture(nil, "OVERLAY")
        row.dot:SetSize(6, 6)
        row.dot:SetPoint("LEFT", row, "LEFT", 5, 0)
        row.dot:SetColorTexture(ec[1], ec[2], ec[3], 1)
        row.id = snd.id
        row:SetScript("OnClick", function() SA.SetFile(snd.id) end)
        row:SetScript("OnEnter", function(self) lit(self, true) end)
        row:SetScript("OnLeave", function(self) lit(self, false) end)
        f.rows[i] = row
    end
    -- the box for any number, and its OK
    local y = -20 - #SA.SOUNDS * rh - 6
    f.cap = f:CreateFontString(nil, "OVERLAY")
    f.cap:SetFont(font, 9, "")
    f.cap:SetPoint("TOPLEFT", f, "TOPLEFT", 8, y - 4)
    f.cap:SetTextColor(0.7, 0.7, 0.7, 1)        -- quiet caption -- art
    f.cap:SetText("ID")
    local box = CreateFrame("EditBox", nil, f)
    box:SetSize(80, 16)
    box:SetPoint("TOPLEFT", f, "TOPLEFT", 26, y)
    if box.SetFont then box:SetFont(font, 10, "") end
    if box.SetAutoFocus then box:SetAutoFocus(false) end
    if box.SetNumeric then box:SetNumeric(true) end
    if box.SetMaxLetters then box:SetMaxLetters(9) end
    box.bg = box:CreateTexture(nil, "BACKGROUND")
    box.bg:SetAllPoints(box)
    box.bg:SetColorTexture(1, 1, 1, 0.08)
    local function take()
        local ok = SA.SetFile(box:GetText())
        if ok then box:SetText("") if box.ClearFocus then box:ClearFocus() end end
        f.say:SetText(ok and "" or "a number, like 567458")
    end
    box:SetScript("OnEnterPressed", take)
    box:SetScript("OnEscapePressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
    f.box = box
    local okb = hoverRow(f, 40, 16, font, 10)
    okb:SetPoint("LEFT", box, "RIGHT", 6, 0)
    okb.text:SetPoint("CENTER", okb, "CENTER", 0, 0)
    okb.text:SetText("USE")
    okb:SetScript("OnClick", take)
    okb:SetScript("OnEnter", function(self) lit(self, true) end)
    okb:SetScript("OnLeave", function(self) lit(self, false) end)
    f.ok = okb
    f.say = f:CreateFontString(nil, "OVERLAY")
    f.say:SetFont(font, 8, "")
    f.say:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -18, -2)
    f.say:SetTextColor(1, 0.7, 0.28, 1)         -- the amber hint -- art
    f.say:SetText("")
    f:Hide()
    SA.pick = f
    return f
end
--- The chosen one marked (a dot, the name bright); the others dim.
function SA.PaintPick()
    local f = SA.pick
    if not f then return end
    local now = FS.File and FS.File()
    for _, row in ipairs(f.rows) do
        local on = row.id == now
        row.dot:SetShown(on)
        row.text:SetTextColor(1, 1, 1, on and 1 or 0.7)
    end
end
function SA.TogglePick(row)
    local p = row and row:GetParent()
    local f = SA.BuildPick(p, SA.FONT)
    if f:IsShown() then f:Hide() return false end
    if f:GetParent() ~= p then f:SetParent(p) end                        -- (the tablet's line, or the old panel's)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", row, "TOPRIGHT", 4, 0)
    f.say:SetText("")
    SA.PaintPick()
    f:Show()
    return true
end

--- The sound row under "Sound when it drops": a click opens the pop-out beside it.
RD.SW_AFTER = RD.SW_AFTER or {}
RD.SW_AFTER.buffsound = function(p, y, font)
    local row = hoverRow(p, (RD.SW_W or 200) - 8, RD.SW_ROW_H or 18, font, 10)
    row:SetPoint("TOPLEFT", p, "TOPLEFT", 4, y)
    row.text:SetPoint("LEFT", row, "LEFT", 24, 0)
    row.text:SetText(SA.Word() .. "  >")
    row:SetScript("OnClick", function(self) SA.TogglePick(self) end)
    row:SetScript("OnEnter", function(self)
        lit(self, true)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("SOUND")
            GameTooltip:AddLine("Click: pick from the game's sounds, or type a sound id.", 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self) lit(self, false) if GameTooltip then GameTooltip:Hide() end end)
    p.soundRow = row
    return y - (RD.SW_ROW_H or 18), row
end
local paint = RD.PaintSwitches
if paint then
    function RD.PaintSwitches(...)
        local p = RD.swPanel
        if p and p.soundRow then p.soundRow.text:SetText(SA.Word() .. "  >") end
        return paint(...)
    end
end

--------------------------------------------------------------------
-- the band
--------------------------------------------------------------------
--- Wanted now: the switch on, the deck showing, a watched buff this character knows, and the game drawing auras.
function SA.Want()
    if not RD.Sw("shieldalarm") then return false end
    if not (RD.Deck and RD.Deck()) then return false end
    if NS.RI and NS.RI.Stands() then return false end          -- (the big one says it: never twice)
    local FA = NS.FA
    if not (FA and FA.Available and FA.Available() and FA.AddSlot) then return false end
    return FS.Target() ~= nil
end
--- The room the deck keeps for it over the boxes (0 = none).
function RD.ShieldBandH()
    if SA.failed or not SA.Want() then return 0 end
    return SA.H + SA.GAP
end

function SA.Make()
    local parent = RD.conLayer or RD.frame
    if not parent then return nil end
    local b = CreateFrame("Frame", nil, parent)
    if b.EnableMouse then b:EnableMouse(false) end
    -- the red and its word on a child that breathes: the cover (the container) is NOT under it, so it never fades
    local under = CreateFrame("Frame", nil, b)
    under:SetAllPoints(b)
    under.red = under:CreateTexture(nil, "ARTWORK")
    under.red:SetAllPoints(under)
    under.red:SetColorTexture(SA.RED[1], SA.RED[2], SA.RED[3], SA.RED[4])
    under.word = under:CreateFontString(nil, "OVERLAY")
    under.word:SetFont(SA.FONT, 10, "OUTLINE")
    under.word:SetPoint("CENTER", under, "CENTER", 0, 0)
    under.word:SetTextColor(SA.WORD[1], SA.WORD[2], SA.WORD[3], SA.WORD[4])
    if under.CreateAnimationGroup then
        local ok, pulse = pcall(under.CreateAnimationGroup, under)
        if ok and pulse then
            local fade = pulse:CreateAnimation("Alpha")
            fade:SetFromAlpha(1)
            fade:SetToAlpha(SA.PULSE_LOW)
            fade:SetDuration(SA.PULSE_SECONDS)
            if fade.SetSmoothing then fade:SetSmoothing("IN_OUT") end
            pulse:SetLooping("BOUNCE")
            pulse:Play()
            under.pulse = pulse
        end
    end
    b.under = under
    SA.band = b
    return b
end

--- The client's button, dressed as the cover: one black texture the band's size, no mouse, no border.
function SA.Dress(button)
    if not button then return end
    pcall(function()
        local t = button:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints(button)
        local c = NS.RU and NS.RU.On() and NS.RU.GROUND or SA.COVER      -- (the new deck: its own dark ground, no black)
        t:SetColorTexture(c[1], c[2], c[3], 1)
        SA.coverTex = t
    end)
    for _, m in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouse" }) do
        if button[m] then pcall(button[m], button, false) end
    end
    for _, k in ipairs({ "Border", "border" }) do
        local part = button[k]
        if type(part) == "table" and part.Hide then pcall(part.Hide, part) end
    end
    SA.button = button
end

--- Take the old cover down (a new width or a new rank builds a new one).
function SA.Drop()
    local c = SA.container
    if c then
        if c.SetEnabled then pcall(c.SetEnabled, c, false) end
        if c.Hide then pcall(c.Hide, c) end
    end
    SA.container, SA.button, SA.coverTex, SA.sig = nil, nil, nil, nil
end

--- Build the cover over the band for these spell ids, `w` x SA.H. Answers true, or false (then no band at all: a red the
--- game never covers would cry "missing" for ever).
function SA.Cover(b, ids, w)
    local FA = NS.FA
    SA.Drop()
    local lvl = b.GetFrameLevel and b:GetFrameLevel() or 1
    if type(lvl) ~= "number" then lvl = 1 end
    local ok, container = pcall(CreateFrame, "AuraContainer", nil, b, "CustomAuraContainerTemplate")
    if not ok or not container then
        SA.failed = "the client refused to build an AuraContainer"
        return false
    end
    container:SetSize(1, 1)
    container:SetPoint("CENTER", b, "CENTER")
    if container.SetFrameLevel then container:SetFrameLevel(lvl + 10) end
    container:SetUnit("player")
    local want = {}
    for _, id in ipairs(ids) do want[id] = true end
    SA.made = SA.made + 1
    local slot = FA.AddSlot(container, "BiSHealAlarm" .. SA.made, "HELPFUL", {
        candidateFilters = { includeSpellIDs = want },
        initializeFrame = FA.Placed(SA.Dress, { w, SA.H }, "CENTER", b, 0, 0),
    })
    if not slot then
        pcall(container.SetEnabled, container, false)
        SA.failed = "the client would not let the cover be placed"
        return false
    end
    if container.SetEnabled then container:SetEnabled(true) end
    if container.UpdateAllAuras then pcall(container.UpdateAllAuras, container) end   -- a buff already on you
    SA.container = container
    return true
end

--- Hide it (another look, the switch off).
function SA.Hide()
    if SA.band then SA.band:Hide() end
end

--- From the deck's layout (out of a fight): the band at (x, top) the boxes' width.
function RD.ShieldBand(x, top, w)
    if fight() then return false end
    if SA.failed or not SA.Want() then SA.Hide() return false end
    local name, ids = FS.Target()
    local b = SA.band or SA.Make()
    if not b then return false end
    local parent = RD.conLayer or RD.frame
    if b.GetParent and b:GetParent() ~= parent and b.SetParent then b:SetParent(parent) end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -top)
    b:SetSize(w, SA.H)
    if parent.GetFrameLevel then b:SetFrameLevel(parent:GetFrameLevel() + 2) end
    b.under.word:SetText(name:upper())
    local sorted = {}
    for i, id in ipairs(ids) do sorted[i] = id end
    table.sort(sorted)
    local sig = name .. ":" .. table.concat(sorted, ",") .. ":" .. math.floor(w + 0.5)
    if sig ~= SA.sig or not SA.container then
        if not SA.Cover(b, ids, w) then b:Hide() return false end
        SA.sig = sig
    end
    b:Show()
    return true
end

-- the deck clears its parts before every layout, and on another look: the band goes with them (the layout puts it back)
local clear = RD.DeckClear
function RD.DeckClear(...)
    SA.Hide()
    return clear(...)
end

--- For /bish buff and the tests: one line.
function SA.Report()
    if SA.failed then return "shield alarm: " .. SA.failed end
    if not RD.Sw("shieldalarm") then return "shield alarm: off (BiS>Deck, REMINDERS)" end
    if NS.RI and NS.RI.Stands() then return "shield alarm: \"Missing buffs roll in\" says it, big" end
    if not SA.Want() then return "shield alarm: nothing to watch here (deck off, or no watched buff you know)" end
    return ("shield alarm: on, %s"):format(SA.band and SA.band:IsShown() and "the band is up" or "laid out at the next deck layout")
end
