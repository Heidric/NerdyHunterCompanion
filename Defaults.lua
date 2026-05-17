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
    launcher = {
        visible = true,
    },
    timers = {
        rangedVisible = true,
        meleeVisible = true,
        meleeWeaveReadyWindow = 0.35,
        meleeWeaveSafetyWindow = 1.15,
        rangedCombatLogFallbackWindow = 0.75,
        hideOutOfCombat = true,

        layout = "STACKED", -- STACKED, ROW, CENTERED
        fillStyle = "REMAINING", -- REMAINING, ELAPSED
        width = 230,
        height = 18,
        spacing = 6,
        scale = 1.0,
        alpha = 1.0,
        backgroundAlpha = 0.68,
        fontSize = 10,
        showTitles = true,
        showValues = true,
        showReadyState = true,
        showUnlockedBackdrop = true,

        ranged = {
            title = "Ranged Auto",
            color = { 0.15, 0.55, 0.95, 0.92 },
            readyColor = { 0.15, 0.55, 0.95, 0.92 },
            fillDirection = "LEFT_TO_RIGHT", -- LEFT_TO_RIGHT, RIGHT_TO_LEFT
        },
        melee = {
            title = "Melee Auto",
            color = { 0.90, 0.60, 0.15, 0.92 },
            weaveColor = { 0.10, 0.85, 0.20, 0.95 },
            dangerColor = { 0.95, 0.25, 0.15, 0.95 },
            fillDirection = "LEFT_TO_RIGHT",
        },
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
