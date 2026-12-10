local baseDir = "/SCRIPTS/RF2-dashboards"

local M = {
    events = {
        capacity    = { file = "capacity.wav",    enabled = true },
        arm_error   = { file = "arm_error.wav",   enabled = true },
        no_battery  = { file = "no_battery.wav",  enabled = true },
        low_battery = { file = "low_battery.wav", enabled = true },
        low_rpm     = { file = "low_rpm.wav",     enabled = true },
        takeoff     = { file = "takeoff.wav",     enabled = true },
        landing     = { file = "landing.wav",     enabled = true },
    },
}

function M.playEvent(eventKey)
    local entry = M.events[eventKey]
    if entry == nil or entry.enabled == false then
        return false
    end

    local customPath = baseDir .. "/sounds/" .. entry.file
    local h = io.open(customPath, "r")
    if h ~= nil then
        io.close(h)
        playFile(customPath)
        return true
    end

    local sysPath = "/SOUNDS/en/" .. entry.file
    local s = io.open(sysPath, "r")
    if s ~= nil then
        io.close(s)
        playFile(sysPath)
        return true
    end

    return false
end

return M
