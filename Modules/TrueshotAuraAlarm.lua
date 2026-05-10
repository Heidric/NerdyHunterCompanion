local NHC = NerdyHunterCompanion
local M = {}

local frame
local eventFrame
local wasMissing = false

local function shouldWarn()
    if not NHC:HasSpell(NHC.spells.trueshotAura) then
        return false
    end

    if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
        return false
    end

    return NHC:FindPlayerBuff(NHC.spells.trueshotAura) == nil
end

local function update()
    if not frame then
        return
    end

    local missing = shouldWarn()
    if missing then
        frame.text:SetText("Trueshot Aura missing")
        frame:SetFrameColor(0.9, 0.18, 0.1, 0.76)
        frame:Show()
        if not wasMissing and NHC.db.trueshot.sound then
            PlaySoundFile("Sound\\Interface\\RaidWarning.wav")
        end
    elseif NHC.db.locked then
        frame:Hide()
    else
        frame.text:SetText("Trueshot OK")
        frame:SetFrameColor(0.1, 0.65, 0.2, 0.66)
        frame:Show()
    end

    wasMissing = missing
end

local function onEvent(_, event, unit)
    if unit and unit ~= "player" then
        return
    end
    update()
end

function M:OnEnable()
    if not frame then
        frame = NHC:CreateTextFrame("TrueshotAuraAlarm", { point = "CENTER", x = 0, y = 105, w = 220, h = 34 }, "Trueshot Aura")
        eventFrame = CreateFrame("Frame")
    end

    eventFrame:SetScript("OnEvent", onEvent)
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("UNIT_AURA")
    eventFrame:RegisterEvent("LEARNED_SPELL_IN_TAB")
    eventFrame:RegisterEvent("SPELLS_CHANGED")
    eventFrame:RegisterEvent("PLAYER_ALIVE")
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
end

function M:OnResetFrames()
    if frame then
        NHC:RestoreFramePosition(frame, "TrueshotAuraAlarm", { point = "CENTER", x = 0, y = 105, w = 220, h = 34 })
    end
end

function M:Test()
    if not frame then return end
    frame.text:SetText("Trueshot Aura missing")
    frame:SetFrameColor(0.9, 0.18, 0.1, 0.76)
    frame:Show()
end

NHC:RegisterModule("TrueshotAuraAlarm", M)
