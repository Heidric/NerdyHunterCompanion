local NHC = NerdyHunterCompanion
local M = {}

local frame
local timerGroup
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

local function clamp(value, minValue, maxValue)
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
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

local function getTimerSettings()
    return NHC.db and NHC.db.timers or NHC.defaults.timers
end

local function getColor(color, fallback)
    if type(color) == "table" then
        return color[1] or fallback[1], color[2] or fallback[2], color[3] or fallback[3], color[4] or fallback[4]
    end
    return fallback[1], fallback[2], fallback[3], fallback[4]
end

local function startRangedSwing(startTime, source)
    local resetAt = startTime or now()
    local resetSource = source or "unknown"

    if resetSource == "combatlog" and ranged.lastSpellcastResetAt > 0 then
        local fallbackWindow = getTimerSettings().rangedCombatLogFallbackWindow or 0.75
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

local function applyTimerLayout()
    if not timerGroup or not rangedBar or not meleeBar or not NHC.db then
        return
    end

    local cfg = getTimerSettings()
    local width = clamp(cfg.width or 230, 90, 600)
    local height = clamp(cfg.height or 18, 8, 80)
    local spacing = clamp(cfg.spacing or 6, 0, 80)
    local layout = cfg.layout or "STACKED"

    timerGroup:SetScale(cfg.scale or 1)
    timerGroup:SetAlpha(cfg.alpha or 1)
    timerGroup:SetFrameStrata("HIGH")

    rangedBar:ClearAllPoints()
    meleeBar:ClearAllPoints()
    rangedBar:SetWidth(width)
    rangedBar:SetHeight(height)
    meleeBar:SetWidth(width)
    meleeBar:SetHeight(height)

    if layout == "CENTERED" then
        timerGroup:SetWidth(width * 2 + spacing)
        timerGroup:SetHeight(height)
        rangedBar:SetPoint("RIGHT", timerGroup, "CENTER", -spacing / 2, 0)
        meleeBar:SetPoint("LEFT", timerGroup, "CENTER", spacing / 2, 0)
        rangedBar:SetFillDirection("RIGHT_TO_LEFT")
        meleeBar:SetFillDirection("LEFT_TO_RIGHT")
    elseif layout == "ROW" then
        timerGroup:SetWidth(width * 2 + spacing)
        timerGroup:SetHeight(height)
        rangedBar:SetPoint("LEFT", timerGroup, "LEFT", 0, 0)
        meleeBar:SetPoint("LEFT", rangedBar, "RIGHT", spacing, 0)
        rangedBar:SetFillDirection(cfg.ranged.fillDirection or "LEFT_TO_RIGHT")
        meleeBar:SetFillDirection(cfg.melee.fillDirection or "LEFT_TO_RIGHT")
    else
        timerGroup:SetWidth(width)
        timerGroup:SetHeight(height * 2 + spacing)
        rangedBar:SetPoint("TOP", timerGroup, "TOP", 0, 0)
        meleeBar:SetPoint("TOP", rangedBar, "BOTTOM", 0, -spacing)
        rangedBar:SetFillDirection(cfg.ranged.fillDirection or "LEFT_TO_RIGHT")
        meleeBar:SetFillDirection(cfg.melee.fillDirection or "LEFT_TO_RIGHT")
    end

    local commonBarSettings = {
        alpha = 1,
        scale = 1,
        width = width,
        height = height,
        backgroundAlpha = cfg.backgroundAlpha or 0.68,
        fontSize = cfg.fontSize or 10,
        showTitles = cfg.showTitles,
        showValues = cfg.showValues,
        fillStyle = cfg.fillStyle or "REMAINING",
    }

    rangedBar:ApplyBarSettings(commonBarSettings)
    meleeBar:ApplyBarSettings(commonBarSettings)
end

local function renderRanged(currentTime)
    if not rangedBar then
        return
    end

    local cfg = getTimerSettings()
    local shouldShow = cfg.rangedVisible
        and (ranged.active or ranged.modeActive or not NHC.db.locked)

    if cfg.hideOutOfCombat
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

    if cfg.showReadyState == false and label == "READY" then
        label = ""
    end

    local r, g, b, a = getColor(cfg.ranged.color, NHC.defaults.timers.ranged.color)
    rangedBar:SetBarColor(r, g, b, a)
    rangedBar.title:SetText(cfg.ranged.title or "Ranged Auto")
    rangedBar:SetBarValue(remaining, ranged.duration, label)
    showOrHideBar(rangedBar, true)
end

local function renderMelee(currentTime)
    if not meleeBar then
        return
    end

    local cfg = getTimerSettings()
    local shouldShow = cfg.meleeVisible
        and (melee.active or melee.modeActive or not NHC.db.locked)

    if cfg.hideOutOfCombat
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

    local r, g, b, a = getColor(cfg.melee.color, NHC.defaults.timers.melee.color)

    if ranged.active and melee.active then
        if remaining <= cfg.meleeWeaveReadyWindow and rangedRemaining >= cfg.meleeWeaveSafetyWindow then
            r, g, b, a = getColor(cfg.melee.weaveColor, NHC.defaults.timers.melee.weaveColor)
            label = remaining <= 0 and "WEAVE READY" or ("WEAVE " .. NHC:FormatTime(remaining) .. "s")
        elseif rangedRemaining <= 0.45 then
            r, g, b, a = getColor(cfg.melee.dangerColor, NHC.defaults.timers.melee.dangerColor)
            label = rangedRemaining <= 0 and "RANGED READY" or ("RANGED " .. NHC:FormatTime(rangedRemaining) .. "s")
        end
    end

    if cfg.showReadyState == false and label == "READY" then
        label = ""
    end

    meleeBar:SetBarColor(r, g, b, a)
    meleeBar.title:SetText(cfg.melee.title or "Melee Auto")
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
        if getTimerSettings().hideOutOfCombat then
            clearMeleeCycle()
            clearRangedCycle()
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        playerGUID = UnitGUID("player")
        updateActiveDurations()
        applyTimerLayout()
    end
end

local function createTimerFrames()
    if timerGroup then
        return
    end

    local cfg = getTimerSettings()
    timerGroup = CreateFrame("Frame", "NerdyHunterCompanion_TimerGroup", UIParent)
    timerGroup:SetFrameStrata("HIGH")
    NHC:RestoreFramePosition(timerGroup, "TimerGroup", { point = "CENTER", x = 0, y = -135, w = (cfg.width or 230), h = ((cfg.height or 18) * 2 + (cfg.spacing or 6)) })

    timerGroup.NHC_LockText = timerGroup:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    timerGroup.NHC_LockText:SetPoint("TOPRIGHT", timerGroup, "TOPRIGHT", -4, 12)
    timerGroup.NHC_LockText:SetTextColor(1, 0.82, 0.2)
    timerGroup.NHC_LockText:SetText("drag timers")
    NHC:RegisterMovableFrame("TimerGroup", timerGroup)

    rangedBar = NHC:CreateBarFrame("RangedAutoTimer", "Ranged Auto", { parent = timerGroup, skipRegister = true, skipRestore = true, point = "CENTER", x = 0, y = 0, w = 230, h = 18 })
    meleeBar = NHC:CreateBarFrame("MeleeAutoTimer", "Melee Auto", { parent = timerGroup, skipRegister = true, skipRestore = true, point = "CENTER", x = 0, y = 0, w = 230, h = 18 })

    applyTimerLayout()
end

function M:ApplySettings()
    applyTimerLayout()
    onUpdate()
end

function M:OnEnable()
    refreshSpellNames()
    playerGUID = UnitGUID("player")

    if not frame then
        frame = CreateFrame("Frame")
        createTimerFrames()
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
    applyTimerLayout()
    if timerGroup then timerGroup:Show() end
    rangedBar:Show()
    meleeBar:Show()
end

function M:OnDisable()
    if frame then
        frame:SetScript("OnEvent", nil)
        frame:SetScript("OnUpdate", nil)
        frame:UnregisterAllEvents()
    end
    if timerGroup then timerGroup:Hide() end
end

function M:OnLock()
    if timerGroup then timerGroup:NHC_SetUnlocked(false) end
    onUpdate()
end

function M:OnUnlock()
    if timerGroup then timerGroup:Show(); timerGroup:NHC_SetUnlocked(true) end
    if rangedBar then rangedBar:Show() end
    if meleeBar then meleeBar:Show() end
end

function M:OnResetFrames()
    if timerGroup then
        NHC:RestoreFramePosition(timerGroup, "TimerGroup", { point = "CENTER", x = 0, y = -135, w = 230, h = 42 })
        applyTimerLayout()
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
    local cfg = getTimerSettings()
    return meleeRemaining <= cfg.meleeWeaveReadyWindow
        and rangedRemaining >= cfg.meleeWeaveSafetyWindow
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
    if timerGroup then timerGroup:Show() end
    startRangedSwing(now(), "test")
    startMeleeSwing(now(), "test")
    melee.nextAt = now() + 0.35
    if rangedBar then rangedBar:Show() end
    if meleeBar then meleeBar:Show() end
end

NHC:RegisterModule("Timers", M)
