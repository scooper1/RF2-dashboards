local baseDir = "/SCRIPTS/RF2-dashboards"

local M = {
    events = {
        capacity        = { file = "capacity.wav",    enabled = true },
        arm_error       = { file = "arm_error.wav",   enabled = true },
        no_battery      = { file = "no_battery.wav",  enabled = true },
        low_battery     = { file = "low_battery.wav", enabled = true },
        low_rpm         = { file = "low_rpm.wav",     enabled = true },
        takeoff         = { file = "takeoff.wav",     enabled = true },
        landing         = { file = "landing.wav",     enabled = true },
        disarm_reminder = { file = "disarm.wav",      enabled = true },
        gov_0           = { file = "gov_0.wav",       enabled = true },
        gov_1           = { file = "gov_1.wav",       enabled = true },
        gov_2           = { file = "gov_2.wav",       enabled = true },
        gov_3           = { file = "gov_3.wav",       enabled = true },
        gov_4           = { file = "gov_4.wav",       enabled = true },
        gov_5           = { file = "gov_5.wav",       enabled = true },
        gov_6           = { file = "gov_6.wav",       enabled = true },
        gov_7           = { file = "gov_7.wav",       enabled = true },
        gov_8           = { file = "gov_8.wav",       enabled = true },
    },
}

function M.playEvent(eventKey)
    local entry = M.events[eventKey]
    if entry == nil or entry.enabled == false then
        return false
    end

    local searchPaths = {
        baseDir .. "/sounds/" .. entry.file,
        "/SOUNDS/en/" .. entry.file,
        "/SOUNDS/en/SYSTEM/" .. entry.file,
    }

    for i = 1, #searchPaths do
        local h = io.open(searchPaths[i], "r")
        if h ~= nil then
            io.close(h)
            playFile(searchPaths[i])
            return true
        end
    end

    return false
end

return M
