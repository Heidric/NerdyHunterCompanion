local NHC = NerdyHunterCompanion
local M = {}

local frame
local driver
local elapsed = 0

local MAX_ACTION_SLOTS = 120

local function hasAttackableTarget()
    return UnitExists("target")
        and not UnitIsDead("target")
        and UnitCanAttack("player", "target")
end

local function render(text, r, g, b)
    frame.text:SetText(text)
    frame:SetFrameColor(r, g, b, 0.72)
end

local function findSpellTexture(spellName)
    if not spellName then
        return nil
    end

    local tabs = GetNumSpellTabs()
    for tab = 1, tabs do
        local _, _, offset, numSpells = GetSpellTabInfo(tab)
        for i = offset + 1, offset + numSpells do
            local name = GetSpellName(i, BOOKTYPE_SPELL)
            if name == spellName then
                return GetSpellTexture(i, BOOKTYPE_SPELL)
            end
        end
    end

    return nil
end

local function findActionSlotBySpellName(spellName)
    local texture = findSpellTexture(spellName)
    if not texture then
        return nil
    end

    for slot = 1, MAX_ACTION_SLOTS do
        if HasAction(slot) and GetActionTexture(slot) == texture then
            return slot
        end
    end

    return nil
end

local function spellInRangeByAction(spellName)
    local slot = findActionSlotBySpellName(spellName)
    if not slot or not ActionHasRange(slot) then
        return nil
    end

    local result = IsActionInRange(slot)
    if result == 1 then
        return true
    elseif result == 0 then
        return false
    end

    return nil
end

local function spellInRangeByName(spellName)
    if not spellName then
        return nil
    end

    local result = IsSpellInRange(spellName, "target")
    if result == 1 then
        return true
    elseif result == 0 then
        return false
    end

    return nil
end

local function spellListInRange(spellNames)
    if not UnitExists("target") or not spellNames then
        return false
    end

    local sawKnownOutOfRange = false

    for _, spellName in ipairs(spellNames) do
        local byAction = spellInRangeByAction(spellName)
        if byAction == true then
            return true
        elseif byAction == false then
            sawKnownOutOfRange = true
        end
    end

    for _, spellName in ipairs(spellNames) do
        local byName = spellInRangeByName(spellName)
        if byName == true then
            return true
        elseif byName == false then
            sawKnownOutOfRange = true
        end
    end

    if sawKnownOutOfRange then
        return false
    end

    return nil
end

local function interactDistance(index)
    if not CheckInteractDistance or not UnitExists("target") then
        return nil
    end

    local ok = CheckInteractDistance("target", index)
    if ok == 1 or ok == true then
        return true
    elseif ok == 0 or ok == false then
        return false
    end

    return nil
end

local function predMeleeRange()
    local result = spellListInRange(NHC.spells.trueMeleeRange or NHC.spells.meleeRange)
    if result ~= nil then
        return result
    end

    return false
end

local function predCloseRange()
    return spellListInRange(NHC.spells.closeRange) == true
end

local function predScatterRange()
    return spellListInRange(NHC.spells.scatterRange) == true
end

local function predMediumRange()
    if predScatterRange() then
        return true
    end

    return interactDistance(4) == true
end

local function predRangedRange()
    return spellListInRange(NHC.spells.rangedRange) == true
end

local function predMarkRange()
    local result = spellListInRange(NHC.spells.markRange)
    if result ~= nil then
        return result
    end

    return false
end

local function update()
    if not frame then
        return
    end

    if not hasAttackableTarget() then
        if NHC.db.locked then
            frame:Hide()
        else
            render("No target", 0.2, 0.2, 0.2)
            frame:Show()
        end
        return
    end

    frame:Show()

    if predMeleeRange() then
        render("Melee", 0.1, 0.75, 0.25)
    elseif predCloseRange() then
        render("Close Range", 0.75, 0.45, 0.95)
    elseif predMediumRange() then
        render("Medium Range", 0.8, 0.65, 0.2)
    elseif predRangedRange() then
        render("Long Range", 0.1, 0.45, 0.9)
    elseif predMarkRange() then
        render("Marking Range", 0.6, 0.6, 0.6)
    else
        render("Out of Range", 0.85, 0.15, 0.1)
    end
end

local function onUpdate(_, delta)
    elapsed = elapsed + delta
    if elapsed < 0.12 then
        return
    end
    elapsed = 0
    update()
end

local function onEvent(_, event, unit)
    if event == "UNIT_SPELLCAST_SUCCEEDED" and unit ~= "player" then
        return
    end
    update()
end

function M:OnEnable()
    if not frame then
        frame = NHC:CreateTextFrame("RangeIndicator", { point = "CENTER", x = 0, y = -176, w = 190, h = 32 }, "Range")
        driver = CreateFrame("Frame")
    end

    driver:SetScript("OnUpdate", onUpdate)
    driver:SetScript("OnEvent", onEvent)
    driver:RegisterEvent("PLAYER_TARGET_CHANGED")
    driver:RegisterEvent("UNIT_FACTION")
    driver:RegisterEvent("PLAYER_ENTERING_WORLD")
    driver:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    driver:RegisterEvent("SPELLS_CHANGED")
    driver:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    update()
end

function M:OnDisable()
    if driver then
        driver:SetScript("OnUpdate", nil)
        driver:SetScript("OnEvent", nil)
        driver:UnregisterAllEvents()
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
        NHC:RestoreFramePosition(frame, "RangeIndicator", { point = "CENTER", x = 0, y = -176, w = 190, h = 32 })
    end
end

function M:Test()
    if not frame then return end
    render("Long Range", 0.1, 0.75, 0.25)
    frame:Show()
end

NHC:RegisterModule("RangeIndicator", M)
