NerdyHunterCompanion = NerdyHunterCompanion or {}

local NHC = NerdyHunterCompanion
NHC.name = "NerdyHunterCompanion"
NHC.version = "0.3.0"
NHC.modules = NHC.modules or {}
NHC.moduleOrder = NHC.moduleOrder or {}
NHC.frames = NHC.frames or {}
NHC.isReady = false
NHC.isHunter = false

function NHC:RegisterModule(id, module)
    if not id or not module then
        return
    end

    if not self.modules[id] then
        table.insert(self.moduleOrder, id)
    end

    module.id = id
    self.modules[id] = module
end

function NHC:GetModule(id)
    return self.modules[id]
end

function NHC:EnableModule(id)
    local module = self.modules[id]
    if not module or module.enabled then
        return
    end

    module.enabled = true
    if module.OnEnable then
        local ok, err = pcall(module.OnEnable, module)
        if not ok then
            self:Print("Module " .. id .. " failed to enable: " .. tostring(err), 1, 0.25, 0.25)
        end
    end
end

function NHC:DisableModule(id)
    local module = self.modules[id]
    if not module or not module.enabled then
        return
    end

    if module.OnDisable then
        local ok, err = pcall(module.OnDisable, module)
        if not ok then
            self:Print("Module " .. id .. " failed to disable: " .. tostring(err), 1, 0.25, 0.25)
        end
    end
    module.enabled = false
end

function NHC:SetModuleEnabled(id, enabled)
    if not self.db or not self.db.modules then
        return
    end

    self.db.modules[id] = enabled and true or false
    if enabled then
        self:EnableModule(id)
    else
        self:DisableModule(id)
    end
end

function NHC:ApplyModuleStates()
    if not self.isHunter then
        return
    end

    for _, id in ipairs(self.moduleOrder) do
        if self.db.modules[id] ~= false then
            self:EnableModule(id)
        else
            self:DisableModule(id)
        end
    end
end

function NHC:SetLocked(isLocked)
    if not self.db then
        return
    end

    self.db.locked = isLocked and true or false

    for _, frame in pairs(self.frames) do
        if frame.NHC_SetUnlocked then
            frame:NHC_SetUnlocked(not self.db.locked)
        end
    end

    for _, id in ipairs(self.moduleOrder) do
        local module = self.modules[id]
        if module and module.enabled then
            if self.db.locked and module.OnLock then
                module:OnLock()
            elseif not self.db.locked and module.OnUnlock then
                module:OnUnlock()
            end
        end
    end
end

function NHC:ResetFrames()
    if not self.db then
        return
    end

    self.db.frames = {}

    for _, id in ipairs(self.moduleOrder) do
        local module = self.modules[id]
        if module and module.enabled and module.OnResetFrames then
            module:OnResetFrames()
        end
    end
end

function NHC:InitializeDatabase()
    NerdyHCDB = NerdyHCDB or {}
    self.db = self:MergeDefaults(NerdyHCDB, self.defaults)
end

function NHC:OnLogin()
    self.isReady = true
    local _, classToken = UnitClass("player")
    self.isHunter = classToken == "HUNTER"

    self:InitializeDatabase()
    self:BuildSpellCache()
    self:RegisterSlashCommands()

    if self.BuildOptionsWindow then
        self:BuildOptionsWindow()
    elseif self.BuildOptionsPanel then
        self:BuildOptionsPanel()
    end

    if self.isHunter then
        self:ApplyModuleStates()
        if self.RefreshAspectFlash then
            self:RefreshAspectFlash()
        end
    else
        self:Print("Loaded, but hunter modules are disabled for non-hunter characters.", 1, 0.75, 0.25)
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        NHC:OnLogin()
    end
end)
