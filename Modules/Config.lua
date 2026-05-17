local NHC = NerdyHunterCompanion

local WHITE = "Interface\\Buttons\\WHITE8X8"
local window
local content
local launcherButton
local activeTab = "main"
local controls = {}
local tabButtons = {}
local controlIndex = 0

local valueLabels = {
    STACKED = "Stacked",
    ROW = "One row",
    CENTERED = "Centered row",
    REMAINING = "Time remaining",
    ELAPSED = "Time elapsed",
    LEFT_TO_RIGHT = "Left to right",
    RIGHT_TO_LEFT = "Right to left",
    SMART = "Smart",
    RAID = "Raid",
    PARTY = "Party",
    SAY = "Say",
    OFF = "Off",
}

local function displayValue(value)
    return valueLabels[value] or tostring(value)
end

local moduleLabels = {
    Timers = "Auto Shot + Melee Auto timers",
    Castbar = "Hunter shot castbar",
    AspectTracker = "Aspect tracker",
    RangeIndicator = "Range indicator",
    TranqAnnouncer = "Tranq Shot announcer",
    TrueshotAuraAlarm = "Trueshot Aura alarm",
}

local function applyBackdrop(frame, r, g, b, a)
    frame:SetBackdrop({
        bgFile = WHITE,
        edgeFile = WHITE,
        tile = false,
        edgeSize = 1,
    })
    frame:SetBackdropColor(r or 0, g or 0, b or 0, a or 0.85)
    frame:SetBackdropBorderColor(0.25, 0.38, 0.46, 1)
end

local function saveFramePosition(frame, key)
    if not NHC.db or not NHC.db.frames then
        return
    end

    local point, _, relativePoint, x, y = frame:GetPoint(1)
    NHC.db.frames[key] = NHC.db.frames[key] or {}
    NHC.db.frames[key].point = point or "CENTER"
    NHC.db.frames[key].relativePoint = relativePoint or point or "CENTER"
    NHC.db.frames[key].x = x or 0
    NHC.db.frames[key].y = y or 0
    NHC.db.frames[key].w = frame:GetWidth()
    NHC.db.frames[key].h = frame:GetHeight()
end

local function applyModuleSettings(moduleId)
    local module = NHC:GetModule(moduleId)
    if module and module.enabled and module.ApplySettings then
        module:ApplySettings()
    end
end

local function refreshAspect()
    if NHC.RefreshAspectFlash then
        NHC:RefreshAspectFlash()
    end

    local aspectModule = NHC:GetModule("AspectTracker")
    if aspectModule and aspectModule.Refresh then
        aspectModule:Refresh()
    end
end

local function makeName(prefix)
    controlIndex = controlIndex + 1
    return "NerdyHunterCompanion" .. prefix .. controlIndex
end

local function addControl(frame)
    table.insert(controls, frame)
    return frame
end

local function clearContent()
    for _, control in ipairs(controls) do
        control:Hide()
    end
    controls = {}
end

local function makeText(parent, text, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlightSmall")
    fs:SetText(text)
    fs:SetJustifyH("LEFT")
    fs:SetWidth(620)
    return addControl(fs)
end

local function makeButton(parent, text, width)
    local button = CreateFrame("Button", makeName("Button"), parent, "UIPanelButtonTemplate")
    button:SetWidth(width or 120)
    button:SetHeight(24)
    button:SetText(text)
    return addControl(button)
end

local function makeCheckbox(parent, label, checked, onClick)
    local name = makeName("Checkbox")
    local cb = CreateFrame("CheckButton", name, parent, "OptionsCheckButtonTemplate")
    _G[name .. "Text"]:SetText(label)
    cb:SetChecked(checked and true or false)
    cb:SetScript("OnClick", function(self)
        if onClick then onClick(self, self:GetChecked() and true or false) end
    end)
    return addControl(cb)
end

local function roundToStep(value, step)
    if not step or step <= 0 then
        return value
    end
    return math.floor((value / step) + 0.5) * step
end

local function makeSlider(parent, label, minValue, maxValue, step, value, onChanged, formatter)
    local name = makeName("Slider")
    local slider = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
    slider:SetWidth(220)
    slider:SetMinMaxValues(minValue, maxValue)
    slider:SetValueStep(step or 1)
    _G[name .. "Low"]:SetText(tostring(minValue))
    _G[name .. "High"]:SetText(tostring(maxValue))

    local function format(v)
        if formatter then return formatter(v) end
        if step and step < 1 then return string.format("%.2f", v) end
        return tostring(math.floor(v + 0.5))
    end

    slider:SetScript("OnValueChanged", function(self, v)
        v = roundToStep(v, step)
        _G[name .. "Text"]:SetText(label .. ": " .. format(v))
        if onChanged then onChanged(v) end
    end)
    slider:SetValue(value or minValue)
    _G[name .. "Text"]:SetText(label .. ": " .. format(value or minValue))
    return addControl(slider)
end

local function makeCycle(parent, label, values, getter, setter)
    local button = makeButton(parent, "", 210)
    local function updateText()
        button:SetText(label .. ": " .. displayValue(getter()))
    end
    button:SetScript("OnClick", function()
        local current = getter()
        local index = 1
        for i, value in ipairs(values) do
            if value == current then index = i; break end
        end
        index = index + 1
        if index > table.getn(values) then index = 1 end
        setter(values[index])
        updateText()
    end)
    updateText()
    return button
end

local function makeEditBox(parent, label, value, onChanged)
    local wrapper = CreateFrame("Frame", makeName("EditWrapper"), parent)
    wrapper:SetWidth(360)
    wrapper:SetHeight(34)

    local fs = wrapper:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", wrapper, "TOPLEFT", 0, 0)
    fs:SetText(label)

    local box = CreateFrame("EditBox", makeName("EditBox"), wrapper, "InputBoxTemplate")
    box:SetAutoFocus(false)
    box:SetWidth(190)
    box:SetHeight(20)
    box:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 6, -3)
    box:SetText(value or "")
    box:SetCursorPosition(0)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if onChanged then onChanged(self:GetText() or "") end
    end)
    box:SetScript("OnEditFocusLost", function(self)
        if onChanged then onChanged(self:GetText() or "") end
    end)

    return addControl(wrapper)
end

local function makeSection(parent, text, x, y)
    local fs = makeText(parent, text, "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0)
    return fs
end

local function setColorValue(color, index, value)
    color[index] = value
    applyModuleSettings("Timers")
end

local function makeColorSliders(parent, title, color, x, y)
    local section = makeSection(parent, title, x, y)
    local r = makeSlider(parent, "R", 0, 1, 0.01, color[1] or 1, function(v) setColorValue(color, 1, v) end, function(v) return string.format("%.2f", v) end)
    r:SetPoint("TOPLEFT", section, "BOTTOMLEFT", 0, -18)
    local g = makeSlider(parent, "G", 0, 1, 0.01, color[2] or 1, function(v) setColorValue(color, 2, v) end, function(v) return string.format("%.2f", v) end)
    g:SetPoint("TOPLEFT", r, "BOTTOMLEFT", 0, -18)
    local b = makeSlider(parent, "B", 0, 1, 0.01, color[3] or 1, function(v) setColorValue(color, 3, v) end, function(v) return string.format("%.2f", v) end)
    b:SetPoint("TOPLEFT", g, "BOTTOMLEFT", 0, -18)
    local a = makeSlider(parent, "A", 0, 1, 0.01, color[4] or 1, function(v) setColorValue(color, 4, v) end, function(v) return string.format("%.2f", v) end)
    a:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -18)
    return a
end

local function buildMainTab()
    local title = makeSection(content, "Main settings", 18, -18)
    local lockButton = makeButton(content, NHC.db.locked and "Unlock frames" or "Lock frames", 130)
    lockButton:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    lockButton:SetScript("OnClick", function(self)
        NHC:SetLocked(not NHC.db.locked)
        self:SetText(NHC.db.locked and "Unlock frames" or "Lock frames")
    end)

    local resetButton = makeButton(content, "Reset frames", 120)
    resetButton:SetPoint("LEFT", lockButton, "RIGHT", 8, 0)
    resetButton:SetScript("OnClick", function() NHC:ResetFrames() end)

    local testButton = makeButton(content, "Test frames", 120)
    testButton:SetPoint("LEFT", resetButton, "RIGHT", 8, 0)
    testButton:SetScript("OnClick", function() NHC:CallModuleMethod("Test") end)

    local debug = makeCheckbox(content, "Debug logging", NHC.db.debug, function(_, checked) NHC.db.debug = checked end)
    debug:SetPoint("TOPLEFT", lockButton, "BOTTOMLEFT", 0, -16)

    local launcher = makeCheckbox(content, "Show launcher button", NHC.db.launcher.visible, function(_, checked)
        NHC.db.launcher.visible = checked
        if launcherButton then
            if checked then launcherButton:Show() else launcherButton:Hide() end
        end
    end)
    launcher:SetPoint("TOPLEFT", debug, "BOTTOMLEFT", 0, -8)

    local modulesTitle = makeSection(content, "Modules", 18, -165)
    local previous = modulesTitle
    for _, id in ipairs(NHC.moduleOrder) do
        local cb = makeCheckbox(content, moduleLabels[id] or id, NHC.db.modules[id] ~= false, function(_, checked)
            NHC:SetModuleEnabled(id, checked)
        end)
        cb:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -8)
        previous = cb
    end

    local hint = makeText(content, "Launcher button can be dragged anywhere on the screen. Use /nhc to open this window without the button.", "GameFontHighlightSmall")
    hint:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 18, 18)
end

local function buildTimersTab()
    local cfg = NHC.db.timers
    local title = makeSection(content, "Timer layout and shared appearance", 18, -18)

    local layout = makeCycle(content, "Layout", { "STACKED", "ROW", "CENTERED" }, function() return cfg.layout end, function(v)
        cfg.layout = v
        if v == "CENTERED" then
            cfg.ranged.fillDirection = "RIGHT_TO_LEFT"
            cfg.melee.fillDirection = "LEFT_TO_RIGHT"
        end
        applyModuleSettings("Timers")
    end)
    layout:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)

    local fill = makeCycle(content, "Fill style", { "REMAINING", "ELAPSED" }, function() return cfg.fillStyle end, function(v)
        cfg.fillStyle = v
        applyModuleSettings("Timers")
    end)
    fill:SetPoint("LEFT", layout, "RIGHT", 8, 0)

    local hide = makeCheckbox(content, "Hide timers out of combat", cfg.hideOutOfCombat, function(_, checked) cfg.hideOutOfCombat = checked; applyModuleSettings("Timers") end)
    hide:SetPoint("TOPLEFT", layout, "BOTTOMLEFT", 0, -16)
    local titles = makeCheckbox(content, "Show titles", cfg.showTitles, function(_, checked) cfg.showTitles = checked; applyModuleSettings("Timers") end)
    titles:SetPoint("TOPLEFT", hide, "BOTTOMLEFT", 0, -8)
    local values = makeCheckbox(content, "Show values", cfg.showValues, function(_, checked) cfg.showValues = checked; applyModuleSettings("Timers") end)
    values:SetPoint("TOPLEFT", titles, "BOTTOMLEFT", 0, -8)
    local ready = makeCheckbox(content, "Show READY state", cfg.showReadyState, function(_, checked) cfg.showReadyState = checked; applyModuleSettings("Timers") end)
    ready:SetPoint("TOPLEFT", values, "BOTTOMLEFT", 0, -8)

    local width = makeSlider(content, "Width", 90, 600, 5, cfg.width, function(v) cfg.width = v; applyModuleSettings("Timers") end)
    width:SetPoint("TOPLEFT", content, "TOPLEFT", 370, -70)
    local height = makeSlider(content, "Height", 8, 80, 1, cfg.height, function(v) cfg.height = v; applyModuleSettings("Timers") end)
    height:SetPoint("TOPLEFT", width, "BOTTOMLEFT", 0, -18)
    local spacing = makeSlider(content, "Spacing", 0, 80, 1, cfg.spacing, function(v) cfg.spacing = v; applyModuleSettings("Timers") end)
    spacing:SetPoint("TOPLEFT", height, "BOTTOMLEFT", 0, -18)
    local scale = makeSlider(content, "Scale", 0.5, 2.0, 0.05, cfg.scale, function(v) cfg.scale = v; applyModuleSettings("Timers") end, function(v) return string.format("%.2f", v) end)
    scale:SetPoint("TOPLEFT", spacing, "BOTTOMLEFT", 0, -18)
    local alpha = makeSlider(content, "Alpha", 0.1, 1.0, 0.05, cfg.alpha, function(v) cfg.alpha = v; applyModuleSettings("Timers") end, function(v) return string.format("%.2f", v) end)
    alpha:SetPoint("TOPLEFT", scale, "BOTTOMLEFT", 0, -18)
    local bg = makeSlider(content, "Background", 0.0, 1.0, 0.05, cfg.backgroundAlpha, function(v) cfg.backgroundAlpha = v; applyModuleSettings("Timers") end, function(v) return string.format("%.2f", v) end)
    bg:SetPoint("TOPLEFT", alpha, "BOTTOMLEFT", 0, -18)
    local font = makeSlider(content, "Font size", 7, 24, 1, cfg.fontSize, function(v) cfg.fontSize = v; applyModuleSettings("Timers") end)
    font:SetPoint("TOPLEFT", bg, "BOTTOMLEFT", 0, -18)

    local resetGroup = makeButton(content, "Reset timer position", 160)
    resetGroup:SetPoint("TOPLEFT", ready, "BOTTOMLEFT", 0, -20)
    resetGroup:SetScript("OnClick", function()
        NHC.db.frames.TimerGroup = nil
        local timers = NHC:GetModule("Timers")
        if timers and timers.OnResetFrames then timers:OnResetFrames() end
    end)

    local hint = makeText(content, "Centered row puts both timers on one line. The ranged bar fills right to left and the melee bar fills left to right, so their countdowns visually collapse toward the middle.", "GameFontHighlightSmall")
    hint:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 18, 18)
end

local function buildRangedTab()
    local cfg = NHC.db.timers
    local title = makeSection(content, "Ranged Auto timer", 18, -18)
    local visible = makeCheckbox(content, "Enabled", cfg.rangedVisible, function(_, checked) cfg.rangedVisible = checked; applyModuleSettings("Timers") end)
    visible:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)

    local edit = makeEditBox(content, "Title", cfg.ranged.title, function(text) cfg.ranged.title = text; applyModuleSettings("Timers") end)
    edit:SetPoint("TOPLEFT", visible, "BOTTOMLEFT", 0, -12)

    local dir = makeCycle(content, "Fill direction", { "LEFT_TO_RIGHT", "RIGHT_TO_LEFT" }, function() return cfg.ranged.fillDirection end, function(v) cfg.ranged.fillDirection = v; applyModuleSettings("Timers") end)
    dir:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", 0, -12)

    makeColorSliders(content, "Normal color", cfg.ranged.color, 360, -18)
end

local function buildMeleeTab()
    local cfg = NHC.db.timers
    local title = makeSection(content, "Melee Auto timer", 18, -18)
    local visible = makeCheckbox(content, "Enabled", cfg.meleeVisible, function(_, checked) cfg.meleeVisible = checked; applyModuleSettings("Timers") end)
    visible:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)

    local edit = makeEditBox(content, "Title", cfg.melee.title, function(text) cfg.melee.title = text; applyModuleSettings("Timers") end)
    edit:SetPoint("TOPLEFT", visible, "BOTTOMLEFT", 0, -12)

    local dir = makeCycle(content, "Fill direction", { "LEFT_TO_RIGHT", "RIGHT_TO_LEFT" }, function() return cfg.melee.fillDirection end, function(v) cfg.melee.fillDirection = v; applyModuleSettings("Timers") end)
    dir:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", 0, -12)

    local ready = makeSlider(content, "Weave ready window", 0.05, 1.50, 0.05, cfg.meleeWeaveReadyWindow, function(v) cfg.meleeWeaveReadyWindow = v; applyModuleSettings("Timers") end, function(v) return string.format("%.2f", v) end)
    ready:SetPoint("TOPLEFT", dir, "BOTTOMLEFT", 0, -20)
    local safety = makeSlider(content, "Ranged safety window", 0.20, 2.50, 0.05, cfg.meleeWeaveSafetyWindow, function(v) cfg.meleeWeaveSafetyWindow = v; applyModuleSettings("Timers") end, function(v) return string.format("%.2f", v) end)
    safety:SetPoint("TOPLEFT", ready, "BOTTOMLEFT", 0, -18)

    makeColorSliders(content, "Normal color", cfg.melee.color, 360, -18)
    makeColorSliders(content, "Weave-ready color", cfg.melee.weaveColor, 360, -170)
    makeColorSliders(content, "Ranged-danger color", cfg.melee.dangerColor, 360, -322)
end

local function buildAspectTab()
    local title = makeSection(content, "Aspect tracker", 18, -18)
    local enabled = makeCheckbox(content, "Enable Aspect tracker", NHC.db.modules.AspectTracker ~= false, function(_, checked) NHC:SetModuleEnabled("AspectTracker", checked) end)
    enabled:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    local flash = makeCheckbox(content, "Flash screen when Cheetah is active in combat", NHC.db.aspect.flashRunAspectInCombat, function(_, checked)
        NHC.db.aspect.flashRunAspectInCombat = checked
        refreshAspect()
    end)
    flash:SetPoint("TOPLEFT", enabled, "BOTTOMLEFT", 0, -8)
    local note = makeText(content, "This warning works even when the Aspect tracker frame is disabled.", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", flash, "BOTTOMLEFT", 0, -14)
end

local function buildRangeTab()
    local title = makeSection(content, "Range indicator", 18, -18)
    local enabled = makeCheckbox(content, "Enable Range indicator", NHC.db.modules.RangeIndicator ~= false, function(_, checked) NHC:SetModuleEnabled("RangeIndicator", checked) end)
    enabled:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    local note = makeText(content, "Current range labels are textual buckets: Melee, Close Range, Medium Range, Long Range, Marking Range, Out of Range. Distance probing remains spell/API based.", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", enabled, "BOTTOMLEFT", 0, -16)
end

local function buildCastbarTab()
    local title = makeSection(content, "Castbar", 18, -18)
    local enabled = makeCheckbox(content, "Enable Castbar", NHC.db.modules.Castbar ~= false, function(_, checked) NHC:SetModuleEnabled("Castbar", checked) end)
    enabled:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    local allCasts = makeCheckbox(content, "Track all player casts", NHC.db.castbar.trackAllPlayerCasts, function(_, checked) NHC.db.castbar.trackAllPlayerCasts = checked end)
    allCasts:SetPoint("TOPLEFT", enabled, "BOTTOMLEFT", 0, -8)
end

local function buildAnnounceTab()
    local title = makeSection(content, "Announcements and alarms", 18, -18)
    local tranqEnabled = makeCheckbox(content, "Enable Tranq Shot announcer", NHC.db.modules.TranqAnnouncer ~= false, function(_, checked) NHC:SetModuleEnabled("TranqAnnouncer", checked) end)
    tranqEnabled:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    local tranq = makeCycle(content, "Tranq channel", { "SMART", "RAID", "PARTY", "SAY", "OFF" }, function() return NHC.db.tranq.channel end, function(v) NHC.db.tranq.channel = v end)
    tranq:SetPoint("TOPLEFT", tranqEnabled, "BOTTOMLEFT", 0, -12)

    local trueshotEnabled = makeCheckbox(content, "Enable Trueshot Aura alarm", NHC.db.modules.TrueshotAuraAlarm ~= false, function(_, checked) NHC:SetModuleEnabled("TrueshotAuraAlarm", checked) end)
    trueshotEnabled:SetPoint("TOPLEFT", tranq, "BOTTOMLEFT", 0, -18)
    local sound = makeCheckbox(content, "Play sound for Trueshot warning", NHC.db.trueshot.sound, function(_, checked) NHC.db.trueshot.sound = checked end)
    sound:SetPoint("TOPLEFT", trueshotEnabled, "BOTTOMLEFT", 0, -8)
end

local tabs = {
    { id = "main", label = "Main", build = buildMainTab },
    { id = "timers", label = "Timers", build = buildTimersTab },
    { id = "ranged", label = "Ranged", build = buildRangedTab },
    { id = "melee", label = "Melee", build = buildMeleeTab },
    { id = "aspect", label = "Aspect", build = buildAspectTab },
    { id = "range", label = "Range", build = buildRangeTab },
    { id = "castbar", label = "Castbar", build = buildCastbarTab },
    { id = "announce", label = "Announce", build = buildAnnounceTab },
}

local function selectTab(tabId)
    activeTab = tabId or activeTab or "main"
    clearContent()

    for _, button in pairs(tabButtons) do
        button:UnlockHighlight()
    end
    if tabButtons[activeTab] then
        tabButtons[activeTab]:LockHighlight()
    end

    for _, tab in ipairs(tabs) do
        if tab.id == activeTab then
            tab.build()
            return
        end
    end
    buildMainTab()
end

function NHC:BuildOptionsWindow()
    if window then
        return window
    end

    window = CreateFrame("Frame", "NerdyHunterCompanionOptionsWindow", UIParent)
    window:SetWidth(820)
    window:SetHeight(610)
    window:SetFrameStrata("DIALOG")
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetClampedToScreen(true)
    applyBackdrop(window, 0.03, 0.05, 0.07, 0.94)
    self:RestoreFramePosition(window, "OptionsWindow", { point = "CENTER", x = 0, y = 0, w = 820, h = 610 })
    window:SetWidth(820)
    window:SetHeight(610)
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveFramePosition(self, "OptionsWindow")
    end)
    window:Hide()

    local title = window:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -14)
    title:SetText("NerdyHunterCompanion")

    local close = CreateFrame("Button", "NerdyHunterCompanionOptionsClose", window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -4, -4)

    local tabColumn = CreateFrame("Frame", nil, window)
    tabColumn:SetWidth(110)
    tabColumn:SetHeight(545)
    tabColumn:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -52)

    content = CreateFrame("Frame", nil, window)
    content:SetPoint("TOPLEFT", tabColumn, "TOPRIGHT", 10, 0)
    content:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 14)
    applyBackdrop(content, 0, 0, 0, 0.25)

    local previous
    for _, tab in ipairs(tabs) do
        local button = CreateFrame("Button", makeName("Tab"), tabColumn, "UIPanelButtonTemplate")
        button:SetWidth(104)
        button:SetHeight(24)
        button:SetText(tab.label)
        if previous then
            button:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -6)
        else
            button:SetPoint("TOPLEFT", tabColumn, "TOPLEFT", 0, 0)
        end
        local tabId = tab.id
        button:SetScript("OnClick", function() selectTab(tabId) end)
        tabButtons[tabId] = button
        previous = button
    end

    selectTab(activeTab)
    self:BuildLauncherButton()
    return window
end

function NHC:ToggleOptionsWindow()
    if not window then
        self:BuildOptionsWindow()
    end
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        selectTab(activeTab)
    end
end

function NHC:BuildLauncherButton()
    if launcherButton then
        return launcherButton
    end

    launcherButton = CreateFrame("Button", "NerdyHunterCompanionLauncherButton", UIParent, "UIPanelButtonTemplate")
    launcherButton:SetWidth(42)
    launcherButton:SetHeight(24)
    launcherButton:SetText("NHC")
    launcherButton:SetFrameStrata("HIGH")
    launcherButton:SetMovable(true)
    launcherButton:EnableMouse(true)
    launcherButton:RegisterForDrag("LeftButton")
    launcherButton:SetClampedToScreen(true)
    self:RestoreFramePosition(launcherButton, "LauncherButton", { point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -118, y = -28, w = 42, h = 24 })
    launcherButton:SetScript("OnClick", function() NHC:ToggleOptionsWindow() end)
    launcherButton:SetScript("OnDragStart", function(self) self:StartMoving() end)
    launcherButton:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveFramePosition(self, "LauncherButton")
    end)
    launcherButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("NerdyHunterCompanion")
        GameTooltip:AddLine("Click to open settings. Drag to move.", 1, 1, 1)
        GameTooltip:Show()
    end)
    launcherButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    if self.db and self.db.launcher and self.db.launcher.visible == false then
        launcherButton:Hide()
    end

    return launcherButton
end

local function printHelp()
    NHC:Print("/nhc - open settings")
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
                NHC:Print("Cheetah combat flash: on")
            elseif value == "off" or value == "0" or value == "false" then
                NHC.db.aspect.flashRunAspectInCombat = false
                NHC:Print("Cheetah combat flash: off")
            else
                NHC:Print("Usage: /nhc aspectflash on|off", 1, 0.75, 0.25)
            end
            refreshAspect()
        elseif command == "tranq" then
            local value = string.upper(arg or "")
            if value == "SMART" or value == "RAID" or value == "PARTY" or value == "SAY" or value == "OFF" then
                NHC.db.tranq.channel = value
                NHC:Print("Tranq channel set to " .. displayValue(value) .. ".")
            else
                NHC:Print("Usage: /nhc tranq smart|raid|party|say|off", 1, 0.75, 0.25)
            end
        elseif command == "help" or command == "?" then
            printHelp()
        else
            NHC:ToggleOptionsWindow()
        end
    end
end
