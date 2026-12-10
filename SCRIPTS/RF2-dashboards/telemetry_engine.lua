local arg = {...}
local log = arg[1]
local app_name = arg[2]
local is_sim = arg[3]

local M = {}
local protocol
local telemetryState = false
local rob_sim = true
local NAN_VAL = 111
M.is_post_flight = false

local function num(v, default)
    local n = tonumber(v)
    if n == nil or n ~= n or n == math.huge or n == -math.huge then
        return default or 0
    end
    return n
end

local sensorTable
sensorTable = {
    -- VFR / RQly
    link_rqly = {
        name = "link_rqly",
        sourceId = function() return (protocol == "sport") and "VFR" or "RQly" end,
        lastValueMin = NAN_VAL,
        update_sim = function(sensor)
            if sensor.lastValueMin == NAN_VAL then
                sensor.lastValueMin = 42
            end
        end,
        isWarn  = function()
            local v = sensorTable.link_rqly.lastValueMin
            return v ~= NAN_VAL and v > 0 and v < 90
        end,
        isAlert = function()
            local v = sensorTable.link_rqly.lastValueMin
            return v ~= NAN_VAL and v > 0 and v < 80
        end,
        sim = {
            getValue = function() return 92 end,
        },
    },

    -- link power
    link_tx_power = {
        name = "link_tx_power",
        sourceId = "TPWR",
        lastValueMax = NAN_VAL,
        isWarn  = function()
            local v = sensorTable.link_tx_power.lastValueMax
            return v ~= NAN_VAL and v > 100
        end,
        isAlert = function()
            local v = sensorTable.link_tx_power.lastValueMax
            return v ~= NAN_VAL and v > 250
        end,
        update_sim = function(sensor)
            if sensor.lastValueMax == NAN_VAL then
                sensor.lastValueMax = 100
            end
        end,
        sim = {
            getValue = function() return 25 end,
        },
    },

    -- isArmed
    isArmed = {
        name = "is_armed",
        sourceId = "ARM",
        sim = {
            getValue = function() return 0 end,
        },
    },

    -- Arm disable flags
    armdisableflags = {
        name = "armdisableflags",
        sourceId = "ARMD",
        sim = {
            getValue = function() return 0 end,
        },
    },

    -- Voltage
    batt_voltage = {
        name = "bat-voltage",
        sourceId = "Vbat",
        lastValue = NAN_VAL,
        lastValueMin = NAN_VAL,
        update_sim = function(sensor)
            if sensor.lastValueMin == NAN_VAL then
                sensor.lastValueMin = 23.0
            end
        end,
        isWarn  = function()
            local v = sensorTable.batt_voltage.lastValueMin
            return v ~= NAN_VAL and v < 15
        end,
        isAlert = function()
            local v = sensorTable.batt_voltage.lastValueMin
            return v ~= NAN_VAL and v < 7
        end,
        sim = {
            getValue = function() return 23.0 end,
        },
    },

    -- RxVoltage
    vbec = {
        name = "vbec",
        sourceId = "Vbec",
        lastValueMin = NAN_VAL,
        lastValueMax = NAN_VAL,
        isWarn = function()
            local vMin = sensorTable.vbec.lastValueMin
            local vMax = sensorTable.vbec.lastValueMax
            if vMin == NAN_VAL or vMax == NAN_VAL then
                return false
            end
            return (vMax - vMin) > 0.5
        end,
        isAlert = function()
            local vMin = sensorTable.vbec.lastValueMin
            local vMax = sensorTable.vbec.lastValueMax
            if vMin == NAN_VAL or vMax == NAN_VAL then
                return false
            end
            return (vMax - vMin) > 0.9
        end,
        fPercent = function(v)
            local val = tonumber(v)
            local vMax = sensorTable.vbec.lastValueMax
            if val == nil or val == NAN_VAL or vMax == nil or vMax == NAN_VAL or vMax <= 4.9 then
                return 0
            end
            return math.min(100, math.max(0, ((val - 4.9) / (vMax - 4.9)) * 100))
        end,
        update_sim = function(sensor)
            if sensor.lastValueMin == NAN_VAL then
                sensor.lastValueMin = 7.2
                sensor.lastValueMax = 7.2
            end
        end,
    },

    -- headspeed
    rpm = {
        name = "headspeed",
        sourceId = "Hspd",
        lastValueMax = NAN_VAL,
        update_sim = function(sensor)
            if sensor.lastValueMax == NAN_VAL then
                sensor.lastValueMax = 1800
            end
        end,
        isWarn  = function() return false end,
        isAlert = function() return false end,
        sim = {
            getValue = function() return 1500 end,
        },
    },

    current = {
        name = "current",
        sourceId = "Curr",
        lastValueMax = NAN_VAL,
        maxCurrentFromOptions = 1000,
        update_sim = function(sensor)
            if sensor.lastValueMax == NAN_VAL then
                sensor.lastValueMax = 115
            end
        end,
        isWarn  = function()
            local v = sensorTable.current.lastValueMax
            return v ~= NAN_VAL and v > (num(sensorTable.current.maxCurrentFromOptions, 1000) - 20)
        end,
        isAlert = function()
            local v = sensorTable.current.lastValueMax
            return v ~= NAN_VAL and v > num(sensorTable.current.maxCurrentFromOptions, 1000)
        end,
        sim = {
            getValue = function() return 40 end,
        },
    },

    -- ESC Temperature
    temp_esc = {
        name = "esc_temp",
        sourceId = "Tesc",
        lastValue = NAN_VAL,
        lastValueMax = NAN_VAL,
        update_sim = function(sensor)
            if sensor.lastValueMax == NAN_VAL then
                sensor.lastValueMax = 120
            end
        end,
        isWarn  = function()
            local v = sensorTable.temp_esc.lastValueMax
            return v ~= NAN_VAL and v > 80
        end,
        isAlert = function()
            local v = sensorTable.temp_esc.lastValueMax
            return v ~= NAN_VAL and v > 90
        end,
        sim = {
            getValue = function() return 40 end,
        },
    },

    capa = {
        name = "capacity",
        sourceId = "Capa",
        lastValue = NAN_VAL,
        isWarn  = function()
            local v = sensorTable.capa.lastValue
            return v ~= NAN_VAL and v < 20
        end,
        isAlert = function()
            local v = sensorTable.capa.lastValue
            return v ~= NAN_VAL and v < 10
        end,
        sim = {
            getValue = function() return 1000 end,
        },
    },

    -- PID and Rate Profiles
    pid_profile = {
        name = "pid_profile",
        sourceId = "PID#",
        sim = {
            getValue = function() return 2 end,
        },
    },

    rate_profile = {
        name = "rate_profile",
        sourceId = "RTE#",
        sim = {
            getValue = function() return 3 end,
        },
    },

    battery_profile = {
        name = "battery_profile",
        sourceId = "BAT#",
        sim = {
            getValue = function() return 1 end,
        },
    },

    -- Throttle
    throttle_percent = {
        name = "throttle_pct",
        sourceId = "Thr",
        lastValueMax = NAN_VAL,
        isWarn  = function()
            local v = sensorTable.throttle_percent.lastValueMax
            return v ~= NAN_VAL and v > 90
        end,
        isAlert = function()
            local v = sensorTable.throttle_percent.lastValueMax
            return v ~= NAN_VAL and v > 95
        end,
        update_sim = function(sensor)
            if sensor.lastValueMax == NAN_VAL then
                sensor.lastValueMax = 76
            end
        end,
    },

    gov_state = {
        name = "gov_state",
        sourceId = "Gov",
        sim = {
            getValue = function() return 4 end,
        },
    },

    cell_count = {
        name = "cell_count",
        sourceId = "Cel#",
        sim = {
            getValue = function() return 6 end,
        },
    },

    -- virtual is connected (original Offer Shmuely getRSSI logic)
    is_connected = {
        name = "is_connected",
        getVal = function() return getRSSI() ~= 0 end,
        sim = {
            getValue = function() return true end,
        },
    },
}

local function searchForProtocol()
    if is_sim then
        protocol = "sim"
        return "sim"
    end
    for n = 0, 59, 1 do
        local sensor = model.getSensor(n)
        if sensor ~= nil and sensor.name ~= '' then
            if sensor.name == "RSSI" or sensor.name == "VFR" then
                protocol = "sport"
                return "sport"
            end
            if sensor.name == "1RSS" or sensor.name == "2RSS" or sensor.name == "RQly" then
                protocol = "crsf"
                return "crsf"
            end
        end
    end
    protocol = "sim"
    return "sim"
end

function M.getSensorProtocol()
    return protocol
end

function M.value(objSensor)
    if objSensor == nil then
        if log then log("telemetry_engine: value() --> objSensor is nil") end
        return 0
    end

    if M.is_post_flight then
        if objSensor.lastValue ~= nil and objSensor.lastValue ~= NAN_VAL then
            return num(objSensor.lastValue, 0)
        end
    end

    if is_sim and not rob_sim then
        if not objSensor.sim or not objSensor.sim.getValue then
            return 0
        end
        return objSensor.sim.getValue()
    end

    local v
    if objSensor.getVal and type(objSensor.getVal) == "function" then
        v = objSensor.getVal()
        if type(v) == "boolean" then
            return v
        end
        return num(v, 0)
    end

    local sourceId = objSensor.sourceId
    if type(sourceId) == "function" then
        sourceId = sourceId()
    end
    if sourceId == nil or sourceId == "" then
        return 0
    end

    v = getValue(sourceId)
    if type(v) == "boolean" then
        return v
    end
    return num(v, 0)
end

function M.valueMin(objSensor)
    if objSensor == nil or objSensor.lastValueMin == nil or objSensor.lastValueMin == NAN_VAL then
        return 0
    end
    return num(objSensor.lastValueMin, 0)
end

function M.valueMax(objSensor)
    if objSensor == nil or objSensor.lastValueMax == nil or objSensor.lastValueMax == NAN_VAL then
        return 0
    end
    return num(objSensor.lastValueMax, 0)
end

function M.updatePostFlightValues()
    for _, sensor in pairs(sensorTable) do
        local v = M.value(sensor)
        if type(v) == "number" then
            if sensor.lastValue ~= nil then
                sensor.lastValue = v
            end

            if sensor.lastValueMin ~= nil then
                if v ~= NAN_VAL then
                    if v ~= 0 or (v == 0 and sensor.allow_zero == true) then
                        if sensor.lastValueMin == NAN_VAL then
                            sensor.lastValueMin = v
                        else
                            sensor.lastValueMin = math.min(v, sensor.lastValueMin)
                        end
                    end
                end
            end

            if sensor.lastValueMax ~= nil then
                if v ~= NAN_VAL then
                    if sensor.lastValueMax == NAN_VAL then
                        sensor.lastValueMax = v
                    else
                        sensor.lastValueMax = math.max(v, sensor.lastValueMax)
                    end
                end
            end
        end

        if is_sim and sensor.update_sim ~= nil then
            sensor.update_sim(sensor)
        end
    end
end

function M.resetSensorsMinMax()
    if log then log("telemetry reset lastValue to NAN_VAL") end
    for _, sensor in pairs(sensorTable) do
        if sensor.lastValue ~= nil then
            sensor.lastValue = NAN_VAL
        end
        if sensor.lastValueMin ~= nil then
            sensor.lastValueMin = NAN_VAL
        end
        if sensor.lastValueMax ~= nil then
            sensor.lastValueMax = NAN_VAL
        end
    end
end

function M.isWarn(sensor)
    if sensor == nil or sensor.isWarn == nil then
        return false
    end
    return sensor.isWarn() == true
end

function M.isAlert(sensor)
    if sensor == nil or sensor.isAlert == nil then
        return false
    end
    return sensor.isAlert() == true
end

-- Rotorflight version detection (RF 2.1 <= MSP 12.07 vs RF 2.2+ >= MSP 12.08)
local function isRf22OrNewer()
    local apiVer = nil
    if rf2fc ~= nil and rf2fc.msp ~= nil and rf2fc.msp.cache ~= nil then
        apiVer = rf2fc.msp.cache.mspApiVersion
    end
    if type(apiVer) == "string" then
        local maj, min = string.match(apiVer, "(%d+)%.(%d+)")
        if maj and min then
            return (tonumber(maj) * 100 + tonumber(min)) >= 1208
        end
    elseif type(apiVer) == "number" then
        return apiVer >= 12.08
    end
    return true -- default to RF 2.2+ bit layout when API version not yet cached
end

local FLAGS_RF21 = {
    [0]  = "No Gyro",
    [1]  = "Failsafe is active",
    [2]  = "No valid receiver signal is detected",
    [3]  = "The FAILSAFE switch was activated",
    [4]  = "Box Fail Safe",
    [5]  = "Governor",
    [7]  = "Throttle not idle",
    [8]  = "Craft is not level enough",
    [9]  = "Arming too soon after power on",
    [10] = "No Pre Arm",
    [11] = "System load is too high",
    [12] = "Calibrating",
    [13] = "CLI is active",
    [14] = "CMS Menu",
    [15] = "BST",
    [16] = "MSP connection is active",
    [17] = "Paralyze mode activate",
    [18] = "GPS",
    [19] = "Resc",
    [20] = "RPM Filter",
    [21] = "Reboot Required",
    [22] = "DSHOT Bitbang",
    [23] = "Accelerometer calibration required",
    [24] = "ESC/Motor Protocol not configured",
}

local FLAGS_RF22 = {
    [0]  = "No Gyro",
    [1]  = "Failsafe is active",
    [2]  = "No valid receiver signal is detected",
    [3]  = "The FAILSAFE switch was activated",
    [4]  = "Box Fail Safe",
    [5]  = "Governor",
    [6]  = "Crash Detected",
    [7]  = "Throttle not idle",
    [8]  = "Craft is not level enough",
    [9]  = "Arming too soon after power on",
    [10] = "No Pre Arm",
    [11] = "System load is too high",
    [12] = "Calibrating",
    [13] = "CLI is active",
    [14] = "CMS Menu",
    [15] = "BST",
    [16] = "MSP connection is active",
    [17] = "Paralyze mode activate",
    [18] = "GPS",
    [19] = "Resc",
    [20] = "RPM Filter",
    [21] = "Reboot Required",
    [22] = "DSHOT Bitbang",
    [23] = "Accelerometer calibration required",
    [24] = "ESC/Motor Protocol not configured",
    [25] = "Override active",
}

function M.armingToolsIsArmed()
    local val = num(M.value(sensorTable.isArmed), 0)
    return (val == 1 or val == 3)
end

function M.armingToolsIsArmRequested()
    local flags = math.floor(num(M.value(sensorTable.armdisableflags), 0))
    local armSwitchBit = isRf22OrNewer() and 26 or 25
    return bit32.band(flags, bit32.lshift(1, armSwitchBit)) ~= 0
end

function M.armingToolsArmDisabledFlags()
    local flags = math.floor(num(M.value(sensorTable.armdisableflags), 0))
    if log then log("armdisableflags raw: 0x%X", flags) end

    local is22 = isRf22OrNewer()
    local flagTable = is22 and FLAGS_RF22 or FLAGS_RF21
    local maxBit = is22 and 25 or 24

    local result = {}
    for i = 0, maxBit do
        if bit32.band(flags, bit32.lshift(1, i)) ~= 0 then
            local label = flagTable[i]
            if label ~= nil then
                table.insert(result, label)
            end
        end
    end
    return result
end

function M.init(wgt)
    protocol = 0
    searchForProtocol()
    if wgt and wgt.options then
        sensorTable.current.maxCurrentFromOptions = num(wgt.options.currTop, 1000)
    end
end

M.sensorTable = sensorTable

return M
