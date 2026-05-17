local NHC = NerdyHunterCompanion
local M = {}

local frame
local eventFrame
local flashFrame
local flashTexture
local flashElapsed = 0
local flashDirection = 1

local FLASH_MIN_ALPHA = 0.08
local FLASH_MAX_ALPHA = 0.32
local FLASH_SPEED = 1.9

local function findActiveAspect()
    for i = 1, 40 do
        local buffName, _, texture = UnitBuff("player", i)
        if not buffName then
            break
        end

        for _, aspect in ipairs(NHC.spells.aspects) do
            if buffName == aspect.name then
                return aspect.name, texture or aspect.texture, aspect.key
            end
        end
    end

    return nil
end

local function playerKnowsAnyAspect()
    for _, aspect in ipairs(NHC.spells.aspects) do
        if NHC:HasSpell(aspect.name) then
            return true
        end
    end
    return false
end

local function ensureFlashFrame()
    if flashFrame then
        return
    end

    flashFrame = CreateFrame("Frame", "NerdyHunterCompanion_RunAspectCombatFlash", UIParent)
    flashFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    flashFrame:SetAllPoints(UIParent)
    flashFrame:EnableMouse(false)
    flashFrame:Hide()

    flashTexture = flashFrame:CreateTexture(nil, "BACKGROUND")
    flashTexture:SetAllPoints(flashFrame)
    flashTexture:SetTexture("Interface\\Buttons\\WHITE8X8")
    flashTexture:SetVertexColor(1, 0.05, 0.02, 1)

    flashFrame:SetAlpha(FLASH_MIN_ALPHA)
end

local function isRunAspectKey(key)
    return key == "AspectCheetah"
end

local function shouldFlashRunAspect(activeKey)
    return NHC.db
        and NHC.db.aspect
        and NHC.db.aspect.flashRunAspectInCombat == true
        and isRunAspectKey(activeKey)
        and UnitAffectingCombat("player")
end

local function stopFlash()
    if flashFrame then
        flashFrame:SetScript("OnUpdate", nil)
        flashFrame:Hide()
        flashFrame:SetAlpha(FLASH_MIN_ALPHA)
    end
    flashElapsed = 0
    flashDirection = 1
end

local function onFlashUpdate(_, delta)
    flashElapsed = flashElapsed + delta * FLASH_SPEED * flashDirection

    if flashElapsed >= 1 then
        flashElapsed = 1
        flashDirection = -1
    elseif flashElapsed <= 0 then
        flashElapsed = 0
        flashDirection = 1
    end

    local alpha = FLASH_MIN_ALPHA + (FLASH_MAX_ALPHA - FLASH_MIN_ALPHA) * flashElapsed
    flashFrame:SetAlpha(alpha)
end

local function startFlash()
    ensureFlashFrame()
    flashFrame:SetScript("OnUpdate", onFlashUpdate)
    flashFrame:Show()
end

local function updateFlash(activeKey)
    if shouldFlashRunAspect(activeKey) then
        startFlash()
    else
        stopFlash()
    end
end

local function update()
    local name, texture, activeKey = findActiveAspect()
    updateFlash(activeKey)

    if not frame then
        return
    end

    if name then
        frame.icon:SetTexture(texture)
        frame.text:SetText(name)
        frame:SetBackdropBorderColor(0.1, 0.85, 0.2, 0.95)
        frame:Show()
    elseif playerKnowsAnyAspect() then
        frame.icon:SetTexture(NHC:GetSpellTexture("AspectHawk"))
        frame.text:SetText("No Aspect")
        frame:SetBackdropBorderColor(0.95, 0.25, 0.15, 0.95)
        frame:Show()
    elseif NHC.db.locked then
        frame:Hide()
    else
        frame.icon:SetTexture(NHC:GetSpellTexture("AspectHawk"))
        frame.text:SetText("Aspect")
        frame:Show()
    end
end

local function onEvent(_, event, unit)
    if unit and unit ~= "player" then
        return
    end
    update()
end

function M:OnEnable()
    if not frame then
        frame = NHC:CreateIconFrame("AspectTracker", { point = "CENTER", x = 155, y = -92, w = 44, h = 44 })
        eventFrame = CreateFrame("Frame")
    end

    eventFrame:SetScript("OnEvent", onEvent)
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("UNIT_AURA")
    eventFrame:RegisterEvent("LEARNED_SPELL_IN_TAB")
    eventFrame:RegisterEvent("SPELLS_CHANGED")
    eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    update()
end

function M:OnDisable()
    if eventFrame then
        eventFrame:SetScript("OnEvent", nil)
        eventFrame:UnregisterAllEvents()
    end
    if frame then frame:Hide() end
end

function M:OnLock()
    update()
end

function M:OnUnlock()
    if frame then frame:Show() end
    update()
end

function M:OnResetFrames()
    if frame then
        NHC:RestoreFramePosition(frame, "AspectTracker", { point = "CENTER", x = 155, y = -92, w = 44, h = 44 })
    end
end

function M:Refresh()
    update()
end

function M:Test()
    if not frame then return end
    frame.icon:SetTexture(NHC:GetSpellTexture("AspectHawk"))
    frame.text:SetText("Aspect")
    frame:Show()
end


local flashEventFrame

local function updateFlashFromPlayerState()
    local _, _, activeKey = findActiveAspect()
    updateFlash(activeKey)
end

local function onFlashEvent(_, _event, unit)
    if unit and unit ~= "player" then
        return
    end
    updateFlashFromPlayerState()
end

local function ensureFlashController()
    if flashEventFrame then
        return
    end

    flashEventFrame = CreateFrame("Frame")
    flashEventFrame:SetScript("OnEvent", onFlashEvent)
    flashEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    flashEventFrame:RegisterEvent("UNIT_AURA")
    flashEventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    flashEventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
end

function NHC:RefreshAspectFlash()
    ensureFlashController()
    updateFlashFromPlayerState()
end

NHC:RegisterModule("AspectTracker", M)
