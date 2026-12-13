local arg = {...}
local baseDir = arg[1]
local log = arg[2]
local app_name = arg[3]

local M = {}

local audio_cfg = nil
do
    local ok, mod = pcall(function()
        return loadScript(baseDir .. "/parts/audio_config.lua", "btd")()
    end)
    if ok and type(mod) == "table" then audio_cfg = mod end
end

local last_capa_perc_parted = 100
local last_capa_anounce = 0

local function m_clock()
    return getTime() / 100
end

local function num(v, default)
    local n = tonumber(v)
    if n == nil or n ~= n or n == math.huge or n == -math.huge then
        return default or 0
    end
    return n
end

M.init = function(wgt)
    last_capa_perc_parted = 100
    last_capa_anounce = 0
end

local function playCapacityValue_by_percent(wgt)
    if wgt == nil or wgt.options == nil or wgt.options.enableAudio == 0 then
        return
    end

    local pct = math.max(0, math.floor(num(wgt.values and wgt.values.capaPercent, 0)))
    if log then log("playCapacityValue: %s", tostring(pct)) end

    if audio_cfg and audio_cfg.playEvent then
        if audio_cfg.playEvent("capacity") then
            playNumber(pct, 13, 0)
        end
    else
        playFile(baseDir .. "/sounds/capacity.wav")
        playNumber(pct, 13, 0)
    end
end

local function playCapacityValue_by_mah(wgt)
    if wgt == nil or wgt.options == nil or wgt.options.enableAudio == 0 then
        return
    end

    local used = math.max(0, num(wgt.values and wgt.values.capaUsed, 0))
    if log then log("playCapacityValue: %s", tostring(used)) end
    local capa_used_parted = math.ceil(used / 100) * 100
    playNumber(capa_used_parted, 14, 0)
end

-- play capacity audio when capacity percent drops by 10%
-- play capacity audio when capacity percent is below 20% every 10 seconds
-- play capacity audio when capacity percent is below 30% every 20 seconds
M.run = function(wgt, curr_dashboard)
    if wgt == nil or wgt.values == nil then
        return 0
    end
    if curr_dashboard == nil or not curr_dashboard.is_need_capa_audio then
        return 0
    end
    if not wgt.is_connected then
        return 0
    end

    -- Suppress capacity announcements while arming is blocked so arm_error.wav plays clearly
    if wgt.values.arm_fail == true then
        return 0
    end

    -- Stay silent once landed / in post-flight summary
    if wgt.task_flight_stage and wgt.task_flight_stage.isPostFlight and wgt.task_flight_stage.isPostFlight() then
        return 0
    end

    local raw_capa = tonumber(wgt.values.capaPercent)
    -- Ignore uninitialized (-1) or empty (0) capacity before battery telemetry is valid
    if raw_capa == nil or raw_capa <= 0 or raw_capa > 100 then
        return 0
    end

    local new_capa = math.floor(raw_capa)
    local new_capa_parted = math.ceil(new_capa / 10) * 10
    if last_capa_perc_parted == nil then
        last_capa_perc_parted = 100
    end

    -- Detect fresh battery plugged in while disarmed without RX disconnect
    if not wgt.values.is_arm and new_capa_parted >= 90 and last_capa_perc_parted < 80 then
        if log then log("task_capa_audio: fresh battery detected (%d%%), resetting tracker", new_capa) end
        last_capa_perc_parted = 100
        last_capa_anounce = 0
    end

    if new_capa_parted < last_capa_perc_parted then
        last_capa_perc_parted = new_capa_parted
        last_capa_anounce = m_clock()
        if log then log("audio for capacity - new capacity: %s", tostring(new_capa)) end
        playCapacityValue_by_percent(wgt)
        return 1
    end

    if new_capa_parted < 20 then
        if m_clock() - last_capa_anounce > 10 then
            if log then log("task_capa_audio: time to play critical capacity") end
            playCapacityValue_by_percent(wgt)
            last_capa_anounce = m_clock()
        end
    elseif new_capa_parted < 30 then
        if m_clock() - last_capa_anounce > 20 then
            if log then log("task_capa_audio: time to play low capacity") end
            playCapacityValue_by_percent(wgt)
            last_capa_anounce = m_clock()
        end
    end

    return 0
end

return M
