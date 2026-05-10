local NHC = NerdyHunterCompanion

NHC.spells = NHC.spells or {}

local spellDefinitions = {
    AutoShot = { id = 75, fallback = "Auto Shot" },
    AimedShot = { id = 19434, fallback = "Aimed Shot" },
    MultiShot = { id = 2643, fallback = "Multi-Shot" },
    SteadyShot = { id = 56641, fallback = "Steady Shot" },
    ArcaneShot = { id = 3044, fallback = "Arcane Shot" },
    SerpentSting = { id = 1978, fallback = "Serpent Sting" },
    TranquilizingShot = { id = 19801, fallback = "Tranquilizing Shot" },
    TrueshotAura = { id = 19506, fallback = "Trueshot Aura" },
    HuntersMark = { id = 1130, fallback = "Hunter's Mark" },
    RaptorStrike = { id = 2973, fallback = "Raptor Strike" },
    WingClip = { id = 2974, fallback = "Wing Clip" },
    MongooseBite = { id = 1495, fallback = "Mongoose Bite" },
    ScareBeast = { id = 1513, fallback = "Scare Beast" },
    ScatterShot = { id = 19503, fallback = "Scatter Shot" },
    Disengage = { id = 781, fallback = "Disengage" },
    AspectHawk = { id = 13165, fallback = "Aspect of the Hawk" },
    AspectMonkey = { id = 13163, fallback = "Aspect of the Monkey" },
    AspectCheetah = { id = 5118, fallback = "Aspect of the Cheetah" },
    AspectPack = { id = 13159, fallback = "Aspect of the Pack" },
    AspectBeast = { id = 13161, fallback = "Aspect of the Beast" },
    AspectWild = { id = 20043, fallback = "Aspect of the Wild" },
    AspectViper = { id = 34074, fallback = "Aspect of the Viper" },
    AspectDragonhawk = { id = 61846, fallback = "Aspect of the Dragonhawk" },
    AspectFox = { id = nil, fallback = "Aspect of the Fox" },
    AspectWolf = { id = nil, fallback = "Aspect of the Wolf" },
}

function NHC:Print(message, r, g, b)
    local frame = DEFAULT_CHAT_FRAME
    if frame then
        frame:AddMessage("|cff70d5ffNerdyHunterCompanion|r: " .. tostring(message), r or 0.7, g or 0.85, b or 1.0)
    end
end

function NHC:Debug(message)
    if self.db and self.db.debug then
        self:Print("DEBUG: " .. tostring(message), 0.65, 0.65, 0.65)
    end
end

function NHC:GetSpellName(key)
    local spell = spellDefinitions[key]
    if not spell then
        return key
    end

    if spell.id then
        local name = GetSpellInfo(spell.id)
        if name then
            return name
        end
    end

    return spell.fallback
end

function NHC:GetSpellTexture(key)
    local spell = spellDefinitions[key]
    if spell and spell.id then
        local _, _, icon = GetSpellInfo(spell.id)
        if icon then
            return icon
        end
    end

    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function NHC:BuildSpellCache()
    self.spells = {
        autoShot = self:GetSpellName("AutoShot"),
        castedShots = {
            self:GetSpellName("AimedShot"),
            self:GetSpellName("MultiShot"),
            self:GetSpellName("SteadyShot"),
        },
        instantShots = {
            self:GetSpellName("ArcaneShot"),
            self:GetSpellName("TranquilizingShot"),
        },
        meleeRange = {
            self:GetSpellName("RaptorStrike"),
            self:GetSpellName("WingClip"),
            self:GetSpellName("MongooseBite"),
        },
        trueMeleeRange = {
            self:GetSpellName("WingClip"),
            self:GetSpellName("MongooseBite"),
        },
        rangedRange = {
            self:GetSpellName("ArcaneShot"),
            self:GetSpellName("SerpentSting"),
            self:GetSpellName("AutoShot"),
        },
        markRange = {
            self:GetSpellName("HuntersMark"),
        },
        scatterRange = {
            self:GetSpellName("ScatterShot"),
        },
        closeRange = {
            self:GetSpellName("Disengage"),
        },
        scareRange = {
            self:GetSpellName("ScareBeast"),
        },
        aspects = {
            { key = "AspectDragonhawk", name = self:GetSpellName("AspectDragonhawk"), texture = self:GetSpellTexture("AspectDragonhawk") },
            { key = "AspectHawk", name = self:GetSpellName("AspectHawk"), texture = self:GetSpellTexture("AspectHawk") },
            { key = "AspectViper", name = self:GetSpellName("AspectViper"), texture = self:GetSpellTexture("AspectViper") },
            { key = "AspectFox", name = self:GetSpellName("AspectFox"), texture = self:GetSpellTexture("AspectFox") },
            { key = "AspectWolf", name = self:GetSpellName("AspectWolf"), texture = self:GetSpellTexture("AspectWolf") },
            { key = "AspectBeast", name = self:GetSpellName("AspectBeast"), texture = self:GetSpellTexture("AspectBeast") },
            { key = "AspectMonkey", name = self:GetSpellName("AspectMonkey"), texture = self:GetSpellTexture("AspectMonkey") },
            { key = "AspectCheetah", name = self:GetSpellName("AspectCheetah"), texture = self:GetSpellTexture("AspectCheetah") },
            { key = "AspectPack", name = self:GetSpellName("AspectPack"), texture = self:GetSpellTexture("AspectPack") },
            { key = "AspectWild", name = self:GetSpellName("AspectWild"), texture = self:GetSpellTexture("AspectWild") },
        },
        trueshotAura = self:GetSpellName("TrueshotAura"),
        tranqShot = self:GetSpellName("TranquilizingShot"),
    }
end

function NHC:ContainsName(list, name)
    if not list or not name then
        return false
    end

    for _, value in ipairs(list) do
        if value == name then
            return true
        end
    end

    return false
end

function NHC:HasSpell(spellName)
    if not spellName then
        return false
    end

    local tabs = GetNumSpellTabs()
    for tab = 1, tabs do
        local _, _, offset, numSpells = GetSpellTabInfo(tab)
        for i = offset + 1, offset + numSpells do
            local name = GetSpellName(i, BOOKTYPE_SPELL)
            if name == spellName then
                return true
            end
        end
    end

    return false
end

function NHC:FindPlayerBuffByNames(names)
    if not names then
        return nil
    end

    for i = 1, 40 do
        local name, _, texture, count, debuffType, duration, expirationTime, caster = UnitBuff("player", i)
        if not name then
            break
        end

        for _, expected in ipairs(names) do
            if name == expected then
                return name, texture, duration, expirationTime, caster
            end
        end
    end

    return nil
end

function NHC:FindPlayerBuff(name)
    if not name then
        return nil
    end

    return self:FindPlayerBuffByNames({ name })
end

function NHC:GetPlayerGUID()
    if not self.playerGUID then
        self.playerGUID = UnitGUID("player")
    end

    return self.playerGUID
end

function NHC:IsInGroup()
    return (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0
        or (GetNumPartyMembers and GetNumPartyMembers() or 0) > 0
end

function NHC:GetSmartChannel()
    if GetNumRaidMembers and GetNumRaidMembers() > 0 then
        return "RAID"
    elseif GetNumPartyMembers and GetNumPartyMembers() > 0 then
        return "PARTY"
    end

    return "SAY"
end

function NHC:FormatTime(value)
    if value < 0 then
        value = 0
    end

    return string.format("%.1f", value)
end

function NHC:CallModuleMethod(methodName)
    for _, id in ipairs(self.moduleOrder) do
        local module = self.modules[id]
        if module and module.enabled and module[methodName] then
            module[methodName](module)
        end
    end
end
