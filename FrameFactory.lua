local NHC = NerdyHunterCompanion
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function applyBackdrop(frame, r, g, b, a)
    frame:SetBackdrop({
        bgFile = WHITE,
        edgeFile = WHITE,
        tile = false,
        edgeSize = 1,
    })
    frame:SetBackdropColor(r or 0, g or 0, b or 0, a or 0.65)
    frame:SetBackdropBorderColor(0.2, 0.2, 0.2, 0.9)
end

local function savePosition(frame)
    local key = frame.NHC_FrameKey
    if not key or not NHC.db then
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

function NHC:RestoreFramePosition(frame, key, defaults)
    local meta = self.db and self.db.frames and self.db.frames[key]
    frame:ClearAllPoints()

    if meta then
        frame:SetWidth(meta.w or defaults.w)
        frame:SetHeight(meta.h or defaults.h)
        frame:SetPoint(meta.point or "CENTER", UIParent, meta.relativePoint or "CENTER", meta.x or defaults.x, meta.y or defaults.y)
    else
        frame:SetWidth(defaults.w)
        frame:SetHeight(defaults.h)
        frame:SetPoint(defaults.point or "CENTER", UIParent, defaults.relativePoint or defaults.point or "CENTER", defaults.x or 0, defaults.y or 0)
    end
end

function NHC:RegisterMovableFrame(key, frame)
    frame.NHC_FrameKey = key
    self.frames[key] = frame

    frame:SetMovable(true)
    frame:EnableMouse(not self.db.locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if NHC.db and not NHC.db.locked then
            self:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePosition(self)
    end)

    function frame:NHC_SetUnlocked(isUnlocked)
        self:EnableMouse(isUnlocked and true or false)
        if self.NHC_LockText then
            if isUnlocked then
                self.NHC_LockText:SetText("drag")
                self.NHC_LockText:Show()
            else
                self.NHC_LockText:Hide()
            end
        end
    end

    frame:NHC_SetUnlocked(not self.db.locked)
end

function NHC:CreateBarFrame(key, title, defaults)
    local frame = CreateFrame("Frame", "NerdyHunterCompanion_" .. key, UIParent)
    frame:SetFrameStrata("HIGH")
    applyBackdrop(frame, 0, 0, 0, 0.68)
    self:RestoreFramePosition(frame, key, defaults)

    frame.fill = CreateFrame("Frame", nil, frame)
    frame.fill:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    frame.fill:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
    frame.fill:SetWidth(1)
    applyBackdrop(frame.fill, 0.1, 0.55, 0.9, 0.92)
    frame.fill:SetBackdropBorderColor(0.1, 0.55, 0.9, 0)

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.title:SetPoint("LEFT", frame, "LEFT", 6, 0)
    frame.title:SetTextColor(1, 1, 1)
    frame.title:SetText(title)

    frame.value = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.value:SetPoint("RIGHT", frame, "RIGHT", -6, 0)
    frame.value:SetTextColor(1, 1, 1)
    frame.value:SetText("")

    frame.NHC_LockText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.NHC_LockText:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, 12)
    frame.NHC_LockText:SetTextColor(1, 0.82, 0.2)
    frame.NHC_LockText:SetText("drag")

    function frame:SetBarColor(r, g, b, a)
        self.fill:SetBackdropColor(r, g, b, a or 0.92)
    end

    function frame:SetBarValue(remaining, duration, label)
        local width = self:GetWidth() - 4
        if duration and duration > 0 then
            local ratio = remaining / duration
            if ratio < 0 then ratio = 0 end
            if ratio > 1 then ratio = 1 end
            self.fill:SetWidth(math.max(1, width * ratio))
        else
            self.fill:SetWidth(1)
        end
        self.value:SetText(label or "")
    end

    self:RegisterMovableFrame(key, frame)
    return frame
end

function NHC:CreateIconFrame(key, defaults)
    local frame = CreateFrame("Frame", "NerdyHunterCompanion_" .. key, UIParent)
    frame:SetFrameStrata("HIGH")
    applyBackdrop(frame, 0, 0, 0, 0.45)
    self:RestoreFramePosition(frame, key, defaults)

    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    frame.icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    frame.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")

    frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.text:SetPoint("BOTTOM", frame, "BOTTOM", 0, -11)
    frame.text:SetTextColor(1, 1, 1)
    frame.text:SetText("")

    frame.NHC_LockText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.NHC_LockText:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, 12)
    frame.NHC_LockText:SetTextColor(1, 0.82, 0.2)
    frame.NHC_LockText:SetText("drag")

    self:RegisterMovableFrame(key, frame)
    return frame
end

function NHC:CreateTextFrame(key, defaults, initialText)
    local frame = CreateFrame("Frame", "NerdyHunterCompanion_" .. key, UIParent)
    frame:SetFrameStrata("HIGH")
    applyBackdrop(frame, 0, 0, 0, 0.68)
    self:RestoreFramePosition(frame, key, defaults)

    frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.text:SetAllPoints(frame)
    frame.text:SetJustifyH("CENTER")
    frame.text:SetJustifyV("MIDDLE")
    frame.text:SetTextColor(1, 1, 1)
    frame.text:SetText(initialText or "")

    frame.NHC_LockText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.NHC_LockText:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, 12)
    frame.NHC_LockText:SetTextColor(1, 0.82, 0.2)
    frame.NHC_LockText:SetText("drag")

    function frame:SetFrameColor(r, g, b, a)
        self:SetBackdropColor(r, g, b, a or 0.68)
        self:SetBackdropBorderColor(r, g, b, 0.95)
    end

    self:RegisterMovableFrame(key, frame)
    return frame
end
