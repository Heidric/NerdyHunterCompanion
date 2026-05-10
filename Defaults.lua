local NHC = NerdyHunterCompanion

NHC.defaults = {
    locked = true,
    debug = false,
    modules = {
        Timers = true,
        Castbar = true,
        AspectTracker = true,
        RangeIndicator = true,
        TranqAnnouncer = true,
        TrueshotAuraAlarm = true,
    },
    frames = {},
    timers = {
        rangedVisible = true,
        meleeVisible = true,
        meleeWeaveReadyWindow = 0.35,
        meleeWeaveSafetyWindow = 1.15,
        rangedCombatLogFallbackWindow = 0.75,
        hideOutOfCombat = true,
    },
    castbar = {
        trackAllPlayerCasts = false,
    },
    tranq = {
        channel = "SMART",
    },
    trueshot = {
        sound = false,
    },
    aspect = {
        flashRunAspectInCombat = true,
    },
}

local function cloneValue(value)
    if type(value) ~= "table" then
        return value
    end

    local output = {}
    for k, v in pairs(value) do
        output[k] = cloneValue(v)
    end
    return output
end

function NHC:MergeDefaults(target, defaults)
    if type(target) ~= "table" then
        target = {}
    end

    for key, value in pairs(defaults) do
        if type(value) == "table" then
            target[key] = self:MergeDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end

    return target
end

function NHC:CloneDefaults(value)
    return cloneValue(value)
end
