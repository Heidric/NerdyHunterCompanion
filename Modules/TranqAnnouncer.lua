local NHC = NerdyHunterCompanion
local M = {}

local frame
local lastAnnounce = 0

local function getChannel()
    local channel = NHC.db.tranq.channel or "SMART"
    if channel == "OFF" then
        return nil
    elseif channel == "SMART" then
        return NHC:GetSmartChannel()
    end
    return channel
end

local function announce(message)
    local now = GetTime()
    if now - lastAnnounce < 0.75 then
        return
    end
    lastAnnounce = now

    local channel = getChannel()
    if channel then
        SendChatMessage(message, channel)
    end
end

local function onCombatLog(...)
    local timestamp, subEvent, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellId, spellName = ...
    if sourceGUID ~= NHC:GetPlayerGUID() then
        return
    end

    if spellId ~= 19801 and spellName ~= NHC.spells.tranqShot then
        return
    end

    local target = destName or "target"
    if subEvent == "SPELL_CAST_SUCCESS" then
        announce("Tranq Shot fired on " .. target .. ".")
    elseif subEvent == "SPELL_MISSED" then
        local missType = select(12, ...)
        announce("Tranq Shot missed " .. target .. " (" .. tostring(missType or "miss") .. ").")
    elseif subEvent == "SPELL_DISPEL" then
        local extraSpellName = select(13, ...)
        announce("Tranq Shot removed " .. tostring(extraSpellName or "an effect") .. " from " .. target .. ".")
    end
end

local function onEvent(_, event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        onCombatLog(...)
    end
end

function M:OnEnable()
    if not frame then
        frame = CreateFrame("Frame")
    end

    frame:SetScript("OnEvent", onEvent)
    frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
end

function M:OnDisable()
    if frame then
        frame:SetScript("OnEvent", nil)
        frame:UnregisterAllEvents()
    end
end

NHC:RegisterModule("TranqAnnouncer", M)
