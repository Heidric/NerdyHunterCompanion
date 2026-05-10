local NHC = NerdyHunterCompanion
local M = {}

local frame
local bar
local currentSpell
local startTime
local endTime

local function isTrackedSpell(name)
    if not name then
        return false
    end

    if NHC.db.castbar.trackAllPlayerCasts then
        return true
    end

    return NHC:ContainsName(NHC.spells.castedShots, name)
end

local function refreshCast()
    local name, _, _, _, startMS, endMS = UnitCastingInfo("player")
    if not name then
        name, _, _, _, startMS, endMS = UnitChannelInfo("player")
    end

    if name and isTrackedSpell(name) and startMS and endMS then
        currentSpell = name
        startTime = startMS / 1000
        endTime = endMS / 1000
        bar.title:SetText(name)
        bar:SetBarColor(0.65, 0.35, 0.95, 0.95)
        bar:Show()
    else
        currentSpell = nil
        if NHC.db.locked then
            bar:Hide()
        else
            bar.title:SetText("Castbar")
            bar:SetBarValue(0, 1, "idle")
            bar:Show()
        end
    end
end

local function onUpdate()
    if not currentSpell then
        return
    end

    local now = GetTime()
    local duration = endTime - startTime
    local elapsed = now - startTime
    local remaining = endTime - now

    if remaining <= 0 then
        bar:SetBarValue(0, duration, "0.0s")
    else
        local reverseRemaining = duration - elapsed
        bar:SetBarValue(reverseRemaining, duration, NHC:FormatTime(remaining) .. "s")
    end
end

local function onEvent(_, event, unit)
    if unit and unit ~= "player" then
        return
    end

    if event == "UNIT_SPELLCAST_DELAYED" then
        refreshCast()
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        refreshCast()
    elseif event == "UNIT_SPELLCAST_STOP"
        or event == "UNIT_SPELLCAST_CHANNEL_STOP"
        or event == "UNIT_SPELLCAST_FAILED"
        or event == "UNIT_SPELLCAST_INTERRUPTED"
    then
        refreshCast()
    elseif event == "PLAYER_ENTERING_WORLD" then
        refreshCast()
    end
end

function M:OnEnable()
    if not frame then
        frame = CreateFrame("Frame")
        bar = NHC:CreateBarFrame("Castbar", "Castbar", { point = "CENTER", x = 0, y = -92, w = 230, h = 20 })
    end

    frame:SetScript("OnEvent", onEvent)
    frame:SetScript("OnUpdate", onUpdate)
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("UNIT_SPELLCAST_START")
    frame:RegisterEvent("UNIT_SPELLCAST_DELAYED")
    frame:RegisterEvent("UNIT_SPELLCAST_STOP")
    frame:RegisterEvent("UNIT_SPELLCAST_FAILED")
    frame:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
    frame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    frame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")

    refreshCast()
end

function M:OnDisable()
    currentSpell = nil
    if frame then
        frame:SetScript("OnEvent", nil)
        frame:SetScript("OnUpdate", nil)
        frame:UnregisterAllEvents()
    end
    if bar then bar:Hide() end
end

function M:OnLock()
    refreshCast()
end

function M:OnUnlock()
    if bar then
        bar.title:SetText("Castbar")
        bar:SetBarValue(0, 1, "idle")
        bar:Show()
    end
end

function M:OnResetFrames()
    if bar then
        NHC:RestoreFramePosition(bar, "Castbar", { point = "CENTER", x = 0, y = -92, w = 230, h = 20 })
    end
end

function M:Test()
    if not bar then return end
    currentSpell = "Aimed Shot"
    startTime = GetTime()
    endTime = startTime + 2.5
    bar.title:SetText("Aimed Shot")
    bar:Show()
end

NHC:RegisterModule("Castbar", M)
