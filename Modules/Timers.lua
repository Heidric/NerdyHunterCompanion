local NHC = NerdyHunterCompanion
local M = {}

local frame
local rangedBar
local meleeBar

local playerGUID
local autoshotName
local raptorStrikeName
local swordSpecName

local bitBand = bit and bit.band
local combatLogFilterMe = COMBATLOG_FILTER_ME

local ranged = {
    modeActive = false,
    active = false,
    startAt = 0,
    duration = 2.0,
    nextAt = 0,
    lastSpellcastResetAt = 0,
}

local melee = {
    modeActive = false,
    active = false,
    startAt = 0,
    duration = 2.0,
    nextAt = 0,
}

local resetMeleeSpells = {}
local resetAutoShotSpells = {}
local swordSpecProcPending = false

local function now()
    return GetTime()
end

local function getPlayerGUID()
    playerGUID = playerGUID or UnitGUID("player")
    return playerGUID
end

local function isCombatLogUnitPlayer(guid, flags)
    if guid and guid == getPlayerGUID() then
        return true
    end

    if bitBand and combatLogFilterMe and flags then
        return bitBand(flags, combatLogFilterMe) == combatLogFilterMe
    end

    return false
end

local function refreshSpellNames()
    autoshotName = NHC.spells and NHC.spells.autoShot or NHC:GetSpellName("AutoShot")
    raptorStrikeName = NHC:GetSpellName("RaptorStrike")
    swordSpecName = GetSpellInfo(12281) or "Sword Specialization"

    resetMeleeSpells = {}
    resetMeleeSpells[raptorStrikeName] = true

    resetAutoShotSpells = {}
end

local function getRangedDuration()
    local speed = UnitRangedDamage("player")
    if not speed or speed <= 0 then
        speed = ranged.duration or 2.0
    end
    return speed
end

local function getMeleeDuration()
    local mainSpeed = UnitAttackSpeed("player")
    if not mainSpeed or mainSpeed <= 0 then
        mainSpeed = melee.duration or 2.0
    end
    return mainSpeed
end

local function startRangedSwing(startTime, source)
    local resetAt = startTime or now()
    local resetSource = source or "unknown"

    if resetSource == "combatlog" and ranged.lastSpellcastResetAt > 0 then
        local fallbackWindow = NHC.db.timers.rangedCombatLogFallbackWindow or 0.75
        if resetAt - ranged.lastSpellcastResetAt <= fallbackWindow then
            NHC:Debug("Ignored ranged combat-log fallback after Auto Shot spellcast.")
            return
        end
    end

    ranged.duration = getRangedDuration()
    ranged.startAt = resetAt
    ranged.nextAt = ranged.startAt + ranged.duration
    ranged.active = true
    ranged.modeActive = true

    if resetSource == "spellcast" then
        ranged.lastSpellcastResetAt = resetAt
    end

    if rangedBar then rangedBar:Show() end
    NHC:Debug("Ranged swing reset from " .. resetSource .. ": " .. NHC:FormatTime(ranged.duration))
end

local function startMeleeSwing(startTime, source)
    melee.duration = getMeleeDuration()
    melee.startAt = startTime or now()
    melee.nextAt = melee.startAt + melee.duration
    melee.active = true
    melee.modeActive = true
    if meleeBar then meleeBar:Show() end
    NHC:Debug("Melee swing reset from " .. tostring(source or "unknown") .. ": " .. NHC:FormatTime(melee.duration))
end

local function stopRangedMode()
    ranged.modeActive = false
end

local function stopMeleeMode()
    melee.modeActive = false
end

local function clearRangedCycle()
    ranged.modeActive = false
    ranged.active = false
    ranged.nextAt = 0
    ranged.lastSpellcastResetAt = 0
end

local function clearMeleeCycle()
    melee.modeActive = false
    melee.active = false
    melee.nextAt = 0
end

local function updateActiveDurations()
    local t = now()

    if ranged.active then
        local remaining = math.max(0, ranged.nextAt - t)
        ranged.duration = getRangedDuration()
        ranged.nextAt = t + math.min(remaining, ranged.duration)
    else
        ranged.duration = getRangedDuration()
    end

    if melee.active then
        local remaining = math.max(0, melee.nextAt - t)
        melee.duration = getMeleeDuration()
        melee.nextAt = t + math.min(remaining, melee.duration)
    else
        melee.duration = getMeleeDuration()
    end
end

local function showOrHideBar(bar, shouldShow)
    if not bar then
        return
    end

    if shouldShow or not NHC.db.locked then
        bar:Show()
    else
        bar:Hide()
    end
end

local function getRemaining(state, currentTime)
    if not state.active then
        return 0
    end
    return math.max(0, state.nextAt - currentTime)
end

local function isCycleFresh(state, currentTime)
    return state.active and state.nextAt > 0 and (state.nextAt - currentTime) > 0
end

local function renderRanged(currentTime)
    if not rangedBar then
        return
    end

    local shouldShow = NHC.db.timers.rangedVisible
        and (ranged.active or ranged.modeActive or not NHC.db.locked)

    if NHC.db.timers.hideOutOfCombat
        and NHC.db.locked
        and not UnitAffectingCombat("player")
        and not ranged.modeActive
        and not isCycleFresh(ranged, currentTime)
    then
        shouldShow = false
    end

    if not shouldShow then
        showOrHideBar(rangedBar, false)
        return
    end

    local remaining = getRemaining(ranged, currentTime)
    local label
    if ranged.active then
        label = remaining <= 0 and "READY" or (NHC:FormatTime(remaining) .. "s")
    elseif ranged.modeActive then
        label = "WAIT"
    else
        label = "READY"
    end

    rangedBar:SetBarColor(0.15, 0.55, 0.95, 0.92)
    rangedBar.title:SetText("Ranged Auto")
    rangedBar:SetBarValue(remaining, ranged.duration, label)
    showOrHideBar(rangedBar, true)
end

local function renderMelee(currentTime)
    if not meleeBar then
        return
    end

    local shouldShow = NHC.db.timers.meleeVisible
        and (melee.active or melee.modeActive or not NHC.db.locked)

    if NHC.db.timers.hideOutOfCombat
        and NHC.db.locked
        and not UnitAffectingCombat("player")
        and not melee.modeActive
        and not isCycleFresh(melee, currentTime)
    then
        shouldShow = false
    end

    if not shouldShow then
        showOrHideBar(meleeBar, false)
        return
    end

    local remaining = getRemaining(melee, currentTime)
    local rangedRemaining = getRemaining(ranged, currentTime)
    local label

    if melee.active then
        label = remaining <= 0 and "READY" or (NHC:FormatTime(remaining) .. "s")
    elseif melee.modeActive then
        label = "WAIT"
    else
        label = "READY"
    end

    if ranged.active and melee.active then
        if remaining <= NHC.db.timers.meleeWeaveReadyWindow and rangedRemaining >= NHC.db.timers.meleeWeaveSafetyWindow then
            meleeBar:SetBarColor(0.1, 0.85, 0.2, 0.95)
            label = remaining <= 0 and "WEAVE READY" or ("WEAVE " .. NHC:FormatTime(remaining) .. "s")
        elseif rangedRemaining <= 0.45 then
            meleeBar:SetBarColor(0.95, 0.25, 0.15, 0.95)
            label = rangedRemaining <= 0 and "RANGED READY" or ("RANGED " .. NHC:FormatTime(rangedRemaining) .. "s")
        else
            meleeBar:SetBarColor(0.9, 0.6, 0.15, 0.92)
        end
    else
        meleeBar:SetBarColor(0.9, 0.6, 0.15, 0.92)
    end

    meleeBar.title:SetText("Melee Auto")
    meleeBar:SetBarValue(remaining, melee.duration, label)
    showOrHideBar(meleeBar, true)
end

local function onUpdate()
    local currentTime = now()
    renderRanged(currentTime)
    renderMelee(currentTime)
end

local function handlePlayerMeleeSwing(isOffHand)
    if isOffHand then
        NHC:Debug("Ignored off-hand swing.")
        return
    end

    if swordSpecProcPending then
        swordSpecProcPending = false
        NHC:Debug("Ignored extra attack swing.")
        return
    end

    startMeleeSwing(now(), "swing")
end

local function applyParryHaste()
    if not melee.active or not melee.duration then
        return
    end

    local currentTime = now()
    melee.duration = melee.duration * 0.6
    melee.nextAt = melee.startAt + melee.duration

    if melee.nextAt < currentTime then
        melee.nextAt = currentTime
    end

    NHC:Debug("Applied parry haste to melee timer.")
end

local function readCombatLog(...)
    local timestamp = select(1, ...)
    local subEvent = select(2, ...)
    local sourceGUID
    local sourceName
    local sourceFlags
    local destGUID
    local destName
    local destFlags
    local suffixIndex

    if type(select(3, ...)) == "boolean" then
        sourceGUID = select(4, ...)
        sourceName = select(5, ...)
        sourceFlags = select(6, ...)
        destGUID = select(8, ...)
        destName = select(9, ...)
        destFlags = select(10, ...)
        suffixIndex = 12
    else
        sourceGUID = select(3, ...)
        sourceName = select(4, ...)
        sourceFlags = select(5, ...)
        destGUID = select(6, ...)
        destName = select(7, ...)
        destFlags = select(8, ...)
        suffixIndex = 9
    end

    return {
        timestamp = timestamp,
        subEvent = subEvent,
        sourceGUID = sourceGUID,
        sourceName = sourceName,
        sourceFlags = sourceFlags,
        destGUID = destGUID,
        destName = destName,
        destFlags = destFlags,
        suffixIndex = suffixIndex,
    }
end

local function onCombatLog(...)
    local entry = readCombatLog(...)
    local subEvent = entry.subEvent

    if not subEvent then
        return
    end

    if subEvent == "SPELL_EXTRA_ATTACKS" then
        local spellName = select(entry.suffixIndex + 1, ...)
        if spellName == swordSpecName and isCombatLogUnitPlayer(entry.sourceGUID, entry.sourceFlags) then
            swordSpecProcPending = true
        end
        return
    end

    if subEvent == "SWING_DAMAGE" then
        if isCombatLogUnitPlayer(entry.sourceGUID, entry.sourceFlags) then
            local isOffHand = select(entry.suffixIndex + 9, ...)
            handlePlayerMeleeSwing(isOffHand == true)
        end
        return
    end

    if subEvent == "SWING_MISSED" then
        local missType = select(entry.suffixIndex, ...)
        local isOffHand = select(entry.suffixIndex + 1, ...)

        if isCombatLogUnitPlayer(entry.sourceGUID, entry.sourceFlags) then
            handlePlayerMeleeSwing(isOffHand == true)
        elseif isCombatLogUnitPlayer(entry.destGUID, entry.destFlags) and missType == "PARRY" then
            applyParryHaste()
        end
        return
    end

    if subEvent == "RANGE_DAMAGE" or subEvent == "RANGE_MISSED" then
        if isCombatLogUnitPlayer(entry.sourceGUID, entry.sourceFlags) then
            local spellId = select(entry.suffixIndex, ...)
            local spellName = select(entry.suffixIndex + 1, ...)
            if spellId == 75 or spellName == autoshotName then
                startRangedSwing(now(), "combatlog")
            end
        end
    end
end

local function onSpellSucceeded(unit, spellName, spellRank, spellLineId, spellId)
    if unit ~= "player" then
        return
    end

    if spellName == autoshotName or spellId == 75 then
        startRangedSwing(now(), "spellcast")
        return
    end

    if resetMeleeSpells[spellName] or spellId == 2973 then
        startMeleeSwing(now(), "spellcast")
        return
    end

    if resetAutoShotSpells[spellName] then
        startRangedSwing(now(), "spellcast-reset")
    end
end

local function onEvent(_, event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        onCombatLog(...)
    elseif event == "START_AUTOREPEAT_SPELL" then
        ranged.modeActive = true
        ranged.duration = getRangedDuration()
        NHC:Debug("Ranged auto mode started.")
    elseif event == "STOP_AUTOREPEAT_SPELL" then
        stopRangedMode()
        NHC:Debug("Ranged auto mode stopped.")
    elseif event == "PLAYER_ENTER_COMBAT" then
        melee.modeActive = true
        melee.duration = getMeleeDuration()
        NHC:Debug("Melee mode started.")
    elseif event == "PLAYER_LEAVE_COMBAT" then
        stopMeleeMode()
        NHC:Debug("Melee mode stopped.")
    elseif event == "UNIT_ATTACK" or event == "UNIT_ATTACK_SPEED" then
        local unit = ...
        if unit == "player" then
            updateActiveDurations()
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        onSpellSucceeded(...)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if NHC.db.timers.hideOutOfCombat then
            clearMeleeCycle()
            clearRangedCycle()
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        playerGUID = UnitGUID("player")
        updateActiveDurations()
    end
end

function M:OnEnable()
    refreshSpellNames()
    playerGUID = UnitGUID("player")

    if not frame then
        frame = CreateFrame("Frame")
        rangedBar = NHC:CreateBarFrame("RangedAutoTimer", "Ranged Auto", { point = "CENTER", x = 0, y = -120, w = 230, h = 18 })
        meleeBar = NHC:CreateBarFrame("MeleeAutoTimer", "Melee Auto", { point = "CENTER", x = 0, y = -145, w = 230, h = 18 })
    end

    frame:SetScript("OnEvent", onEvent)
    frame:SetScript("OnUpdate", onUpdate)
    frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    frame:RegisterEvent("START_AUTOREPEAT_SPELL")
    frame:RegisterEvent("STOP_AUTOREPEAT_SPELL")
    frame:RegisterEvent("PLAYER_ENTER_COMBAT")
    frame:RegisterEvent("PLAYER_LEAVE_COMBAT")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("UNIT_ATTACK")
    frame:RegisterEvent("UNIT_ATTACK_SPEED")
    frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")

    updateActiveDurations()
    rangedBar:Show()
    meleeBar:Show()
end

function M:OnDisable()
    if frame then
        frame:SetScript("OnEvent", nil)
        frame:SetScript("OnUpdate", nil)
        frame:UnregisterAllEvents()
    end
    if rangedBar then rangedBar:Hide() end
    if meleeBar then meleeBar:Hide() end
end

function M:OnLock()
    onUpdate()
end

function M:OnUnlock()
    if rangedBar then rangedBar:Show() end
    if meleeBar then meleeBar:Show() end
end

function M:OnResetFrames()
    if rangedBar then
        NHC:RestoreFramePosition(rangedBar, "RangedAutoTimer", { point = "CENTER", x = 0, y = -120, w = 230, h = 18 })
    end
    if meleeBar then
        NHC:RestoreFramePosition(meleeBar, "MeleeAutoTimer", { point = "CENTER", x = 0, y = -145, w = 230, h = 18 })
    end
end

function M:GetRangedRemaining()
    if not ranged.active then
        return false, 0
    end
    return true, math.max(0, ranged.nextAt - now())
end

function M:GetMeleeRemaining()
    if not melee.active then
        return false, 0
    end
    return true, math.max(0, melee.nextAt - now())
end

function M:IsMeleeWeaveReady()
    if not ranged.active or not melee.active then
        return false
    end

    local currentTime = now()
    local meleeRemaining = melee.nextAt - currentTime
    local rangedRemaining = ranged.nextAt - currentTime
    return meleeRemaining <= NHC.db.timers.meleeWeaveReadyWindow
        and rangedRemaining >= NHC.db.timers.meleeWeaveSafetyWindow
end

function NHC:GetRangedAutoRemaining()
    local module = self:GetModule("Timers")
    if module and module.GetRangedRemaining then
        return module:GetRangedRemaining()
    end
    return false, 0
end

function NHC:GetMeleeAutoRemaining()
    local module = self:GetModule("Timers")
    if module and module.GetMeleeRemaining then
        return module:GetMeleeRemaining()
    end
    return false, 0
end

function NHC:IsMeleeWeaveReady()
    local module = self:GetModule("Timers")
    return module and module.IsMeleeWeaveReady and module:IsMeleeWeaveReady() or false
end

function M:Test()
    refreshSpellNames()
    startRangedSwing(now(), "test")
    startMeleeSwing(now(), "test")
    melee.nextAt = now() + 0.35
    if rangedBar then rangedBar:Show() end
    if meleeBar then meleeBar:Show() end
end

NHC:RegisterModule("Timers", M)
