local NHC = NerdyHunterCompanion

local panel
local moduleLabels = {
    Timers = "Auto Shot + Melee Auto timers",
    Castbar = "Hunter shot castbar",
    AspectTracker = "Aspect tracker",
    RangeIndicator = "Range indicator",
    TranqAnnouncer = "Tranq Shot announcer",
    TrueshotAuraAlarm = "Trueshot Aura alarm",
}

local function makeText(parent, text, size)
    local fs = parent:CreateFontString(nil, "ARTWORK", size or "GameFontNormal")
    fs:SetText(text)
    fs:SetJustifyH("LEFT")
    return fs
end

local function makeButton(parent, name, text, width)
    local button = CreateFrame("Button", name, parent, "UIPanelButtonTemplate")
    button:SetWidth(width or 120)
    button:SetHeight(24)
    button:SetText(text)
    return button
end

local function makeCheckbox(parent, name, label)
    local cb = CreateFrame("CheckButton", name, parent, "OptionsCheckButtonTemplate")
    _G[name .. "Text"]:SetText(label)
    return cb
end

function NHC:BuildOptionsPanel()
    if panel then
        return panel
    end

    panel = CreateFrame("Frame", "NerdyHunterCompanionOptionsPanel", UIParent)
    panel.name = "NerdyHunterCompanion"

    local title = makeText(panel, "NerdyHunterCompanion", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)

    local subtitle = makeText(panel, "Native 3.3.5 hunter utility frames for Project Epoch.", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)

    local lockButton = makeButton(panel, "NerdyHunterCompanionLockButton", "Unlock frames", 130)
    lockButton:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -18)
    lockButton:SetScript("OnClick", function()
        NHC:SetLocked(not NHC.db.locked)
        if NHC.db.locked then
            lockButton:SetText("Unlock frames")
        else
            lockButton:SetText("Lock frames")
        end
    end)

    local resetButton = makeButton(panel, "NerdyHunterCompanionResetButton", "Reset frames", 130)
    resetButton:SetPoint("LEFT", lockButton, "RIGHT", 8, 0)
    resetButton:SetScript("OnClick", function()
        NHC:ResetFrames()
    end)

    local testButton = makeButton(panel, "NerdyHunterCompanionTestButton", "Test frames", 130)
    testButton:SetPoint("LEFT", resetButton, "RIGHT", 8, 0)
    testButton:SetScript("OnClick", function()
        NHC:CallModuleMethod("Test")
    end)

    local y = -98
    for _, id in ipairs(NHC.moduleOrder) do
        local cb = makeCheckbox(panel, "NerdyHunterCompanionModule" .. id, moduleLabels[id] or id)
        cb:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, y)
        cb:SetChecked(NHC.db.modules[id] ~= false)
        cb:SetScript("OnClick", function(self)
            NHC:SetModuleEnabled(id, self:GetChecked() and true or false)
        end)
        y = y - 28
    end

    local aspectFlashCheckbox = makeCheckbox(panel, "NerdyHunterCompanionAspectFlash", "Flash screen when Cheetah/Pack is active in combat")
    aspectFlashCheckbox:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, y - 4)
    aspectFlashCheckbox:SetChecked(NHC.db.aspect.flashRunAspectInCombat == true)
    aspectFlashCheckbox:SetScript("OnClick", function(self)
        NHC.db.aspect.flashRunAspectInCombat = self:GetChecked() and true or false
        local aspectModule = NHC:GetModule("AspectTracker")
        if aspectModule and aspectModule.Refresh then
            aspectModule:Refresh()
        end
    end)

    local tranqLabel = makeText(panel, "Tranq channel: /nq tranq smart|raid|party|say|off", "GameFontHighlightSmall")
    tranqLabel:SetPoint("TOPLEFT", aspectFlashCheckbox, "BOTTOMLEFT", 0, -12)

    local aspectLabel = makeText(panel, "Aspect flash command: /nhc aspectflash on|off", "GameFontHighlightSmall")
    aspectLabel:SetPoint("TOPLEFT", tranqLabel, "BOTTOMLEFT", 0, -8)

    local weaveLabel = makeText(panel, "Melee weaving hint turns green when melee swing is nearly ready and ranged auto has enough buffer.", "GameFontHighlightSmall")
    weaveLabel:SetPoint("TOPLEFT", aspectLabel, "BOTTOMLEFT", 0, -8)

    panel:SetScript("OnShow", function()
        lockButton:SetText(NHC.db.locked and "Unlock frames" or "Lock frames")
        aspectFlashCheckbox:SetChecked(NHC.db.aspect.flashRunAspectInCombat == true)
    end)

    InterfaceOptions_AddCategory(panel)
    return panel
end

local function printHelp()
    NHC:Print("/nhc - open options")
    NHC:Print("/nhc lock | unlock | reset | test")
    NHC:Print("/nhc tranq smart | raid | party | say | off")
    NHC:Print("/nhc aspectflash on | off")
end

function NHC:RegisterSlashCommands()
    SLASH_NERDYHC1 = "/nhc"
    SLASH_NERDYHC2 = "/nerdyhuntercompanion"
    SlashCmdList.NERDYHC = function(input)
        local command, arg = string.match(string.lower(input or ""), "^(%S*)%s*(.-)$")

        if command == "lock" then
            NHC:SetLocked(true)
            NHC:Print("Frames locked.")
        elseif command == "unlock" then
            NHC:SetLocked(false)
            NHC:Print("Frames unlocked. Drag visible frames to reposition them.")
        elseif command == "reset" then
            NHC:ResetFrames()
            NHC:Print("Frame positions reset.")
        elseif command == "test" then
            NHC:CallModuleMethod("Test")
        elseif command == "debug" then
            NHC.db.debug = not NHC.db.debug
            NHC:Print("Debug logging: " .. (NHC.db.debug and "on" or "off"))
        elseif command == "aspectflash" then
            local value = string.lower(arg or "")
            if value == "on" or value == "1" or value == "true" then
                NHC.db.aspect.flashRunAspectInCombat = true
                NHC:Print("Run aspect combat flash: on")
            elseif value == "off" or value == "0" or value == "false" then
                NHC.db.aspect.flashRunAspectInCombat = false
                NHC:Print("Run aspect combat flash: off")
            else
                NHC:Print("Usage: /nhc aspectflash on|off", 1, 0.75, 0.25)
            end
            local aspectModule = NHC:GetModule("AspectTracker")
            if aspectModule and aspectModule.Refresh then
                aspectModule:Refresh()
            end
        elseif command == "tranq" then
            local value = string.upper(arg or "")
            if value == "SMART" or value == "RAID" or value == "PARTY" or value == "SAY" or value == "OFF" then
                NHC.db.tranq.channel = value
                NHC:Print("Tranq channel set to " .. value .. ".")
            else
                NHC:Print("Usage: /nhc tranq smart|raid|party|say|off", 1, 0.75, 0.25)
            end
        elseif command == "help" or command == "?" then
            printHelp()
        else
            if panel then
                InterfaceOptionsFrame_OpenToCategory(panel)
                InterfaceOptionsFrame_OpenToCategory(panel)
            else
                printHelp()
            end
        end
    end
end
