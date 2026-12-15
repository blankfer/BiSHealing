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
  `layout` too); a sound row under them: click = hear
  it, right-click = the options' sound id drawer. ]]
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
      tip = "A red band across the top of the deck while your watched buff is not on you - mid-fight too: the game covers it while the buff is up. Looks only: recast with the shield button or your key." },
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

--- The sound row under "Sound when it drops": click = hear it, right-click = the options' drawer to type another.
function SA.Word() return ("Sound: %s"):format(tostring(FS.File and FS.File() or "?")) end
RD.SW_AFTER = RD.SW_AFTER or {}
RD.SW_AFTER.buffsound = function(p, y, font)
    local c = RD.PHOS or { 0.3, 1, 0.6 }        -- the switch rows' own wash -- art
    local row = CreateFrame("Button", nil, p)
    row:SetPoint("TOPLEFT", p, "TOPLEFT", 4, y)
    row:SetSize((RD.SW_W or 200) - 8, RD.SW_ROW_H or 18)
    if row.RegisterForClicks then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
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
    row.text:SetFont(font, 10, "")
    row.text:SetPoint("LEFT", row, "LEFT", 24, 0)
    row.text:SetTextColor(1, 1, 1, 1)
    row.text:SetText(SA.Word())
    row:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            local CFG = NS.CFG
            if CFG and CFG.Open and CFG.Drawer then CFG.Open() CFG.Drawer(true) end
        elseif FS.Play then
            FS.Play()
        end
    end)
    local function lit(self, on) self.wash:SetShown(on) self.bar:SetShown(on) end
    row:SetScript("OnEnter", function(self)
        lit(self, true)
        self.text:SetText(SA.Word())
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("SOUND")
            GameTooltip:AddLine("Click to hear it. Right-click to type another sound id (the options window's drawer).", 1, 1, 1, true)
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
        if p and p.soundRow then p.soundRow.text:SetText(SA.Word()) end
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
        t:SetColorTexture(SA.COVER[1], SA.COVER[2], SA.COVER[3], SA.COVER[4])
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
    if not SA.Want() then return "shield alarm: nothing to watch here (deck off, or no watched buff you know)" end
    return ("shield alarm: on, %s"):format(SA.band and SA.band:IsShown() and "the band is up" or "laid out at the next deck layout")
end
