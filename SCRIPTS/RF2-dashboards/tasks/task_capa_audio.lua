local arg = {...}
local wgt = arg[1]
local baseDir = arg[2]
local log = arg[3]
local app_name = arg[4]
local onFlightStateChanged = arg[5]

local M = {}

local audio_cfg = nil
do
    local ok, mod = pcall(function()
        return loadScript(baseDir .. "/parts/audio_config.lua", "btd")()
    end)
    if ok and type(mod) == "table" then audio_cfg = mod end
end

M.FLIGHT_STATE = {
    PRE_FLIGHT = 0,
    ON_AIR = 1,
    ON_AIR_PENDING = 2,
    POST_FLIGHT = 3,
}
local state = M.FLIGHT_STATE.PRE_FLIGHT

local RPM_TAKEOFF_THRESHOLD = 100
local RPM_LANDING_THRESHOLD = 50
local STATE_CHANGE_DELAY = 500

local takeoff_condition_start_time = nil
local landing_condition_start_time = nil

local function playStageAudio(eventKey, fallbackWav)
    if wgt == nil or wgt.options == nil or wgt.options.enableAudio == 0 then
        return
    end
    if audio_cfg and audio_cfg.playEvent then
        audio_cfg.playEvent(eventKey)
    elseif fallbackWav then
        playFile(fallbackWav)
    end
end

local function onEnterStatePreFlight()
    if log then log("task_flight_stage: -> pre_flight") end
    local oldState = state
    state = M.FLIGHT_STATE.PRE_FLIGHT
    if onFlightStateChanged then onFlightStateChanged(wgt, oldState, state) end
end

local function onEnterStateOnAirPending(head_speed)
    if log then log("task_flight_stage: -> on_air pending (rpm: %s)", tostring(head_speed)) end
    local oldState = state
    state = M.FLIGHT_STATE.ON_AIR_PENDING
    if onFlightStateChanged then onFlightStateChanged(wgt, oldState, state) end
end

local function onEnterStateOnAir(head_speed)
    if log then log("task_flight_stage: -> on_air (rpm: %s)", tostring(head_speed)) end
    local oldState = state
    state = M.FLIGHT_STATE.ON_AIR
    if onFlightStateChanged then onFlightStateChanged(wgt, oldState, state) end
    playStageAudio("takeoff", "takeoff.wav")
end

local function onEnterStatePostFlight(head_speed)
    if log then log("task_flight_stage: -> post_flight (rpm: %s)", tostring(head_speed)) end
    local oldState = state
    state = M.FLIGHT_STATE.POST_FLIGHT
    if onFlightStateChanged then onFlightStateChanged(wgt, oldState, state) end
    playStageAudio("landing", "landing.wav")
end

M.init = function(wgt_arg)
    if wgt_arg ~= nil then wgt = wgt_arg end
    if log then log("task_flight_stage.init called") end
    takeoff_condition_start_time = nil
    landing_condition_start_time = nil
    onEnterStatePreFlight()
end

local updateStateIfNeeded = function(head_speed, is_arm)
    local current_time = getTime()

    if state == M.FLIGHT_STATE.PRE_FLIGHT or state == M.FLIGHT_STATE.ON_AIR_PENDING then
        if head_speed < RPM_TAKEOFF_THRESHOLD or is_arm == false then
            if takeoff_condition_start_time ~= nil then
                if log then log("task_flight_stage: takeoff aborted") end
                onEnterStatePreFlight()
            end
            takeoff_condition_start_time = nil
            return
        end

        if takeoff_condition_start_time == nil then
            takeoff_condition_start_time = current_time
            onEnterStateOnAirPending(head_speed)
            return
        end

        if (current_time - takeoff_condition_start_time) >= STATE_CHANGE_DELAY then
            onEnterStateOnAir(head_speed)
            takeoff_condition_start_time = nil
        end
        return

    elseif state == M.FLIGHT_STATE.ON_AIR then
        if head_speed > RPM_LANDING_THRESHOLD or is_arm == true then
            landing_condition_start_time = nil
            return
        end

        if landing_condition_start_time == nil then
            landing_condition_start_time = current_time
            return
        end

        if (current_time - landing_condition_start_time) >= STATE_CHANGE_DELAY then
            onEnterStatePostFlight(head_speed)
            landing_condition_start_time = nil
        end

    elseif state == M.FLIGHT_STATE.POST_FLIGHT then
        if head_speed < RPM_TAKEOFF_THRESHOLD or is_arm == false then
            takeoff_condition_start_time = nil
            return
        end

        if takeoff_condition_start_time == nil then
            takeoff_condition_start_time = current_time
            onEnterStateOnAirPending(head_speed)
            return
        end

        if (current_time - takeoff_condition_start_time) >= STATE_CHANGE_DELAY then
            onEnterStateOnAir(head_speed)
            takeoff_condition_start_time = nil
        end
    end
end

M.getFlightStage = function() return state end
M.getFlightStageStr = function()
    local stateStrs = {
        [M.FLIGHT_STATE.PRE_FLIGHT]     = "Pre-Flight",
        [M.FLIGHT_STATE.ON_AIR_PENDING] = "On Air Pending",
        [M.FLIGHT_STATE.ON_AIR]         = "On Air",
        [M.FLIGHT_STATE.POST_FLIGHT]    = "Post-Flight",
    }
    return stateStrs[state] or "---"
end

M.isOnPreFlight = function() return state == M.FLIGHT_STATE.PRE_FLIGHT end
M.isOnAir = function() return state == M.FLIGHT_STATE.ON_AIR end
M.isOnGround = function() return state ~= M.FLIGHT_STATE.ON_AIR end
M.isPostFlight = function() return state == M.FLIGHT_STATE.POST_FLIGHT end

M.run = function(wgt_arg)
    local active_wgt = wgt_arg or wgt
    if active_wgt == nil or active_wgt.values == nil then return 0 end
    local head_speed = tonumber(active_wgt.values.rpm)
    local is_arm = active_wgt.values.is_arm
    if head_speed == nil or head_speed < 0 or is_arm == nil then return 0 end
    updateStateIfNeeded(head_speed, is_arm)
    return 0
end

return M
