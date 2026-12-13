local args = {...}
local m_log = args[1]
local app_name = args[2]

local M = {}
M.m_log = m_log
M.app_name = app_name
M.tele_src_name = nil
M.tele_src_id = nil

local getTime = getTime
local lcd = lcd

local FS={FONT_38=XXLSIZE,FONT_24=XLSIZE, FONT_16=DBLSIZE,FONT_12=MIDSIZE,FONT_8=0,FONT_6=SMLSIZE}
M.FS = FS
M.FONT_LIST = {FS.FONT_6, FS.FONT_8, FS.FONT_12, FS.FONT_16, FS.FONT_24, FS.FONT_38}
local lvSCALE = (lvgl and lvgl.LCD_SCALE) or 1

local function num(v, default)
    local n = tonumber(v)
    if n == nil or n ~= n or n == math.huge or n == -math.huge then
        return default or 0
    end
    return n
end

local function log(fmt, ...)
    if M.m_log and M.m_log.info then
        M.m_log.info(fmt, ...)
    else
        print("[" .. tostring(M.app_name or "RF2") .. "] " .. string.format(fmt, ...))
    end
end

local UNIT_ID_TO_STRING = {
    "V", "A", "mA", "kts", "m/s", "f/s", "km/h", "mph", "m", "f",
    "°C", "°F", "%", "mAh", "W", "mW", "dB", "rpm", "g", "°",
    "rad", "ml", "fOz", "ml/m", "Hz", "mS", "uS", "km"
}

function M.unitIdToString(unitId)
    local id = tonumber(unitId)
    if id == nil or id <= 0 or id > #UNIT_ID_TO_STRING then
        return ""
    end
    return UNIT_ID_TO_STRING[id] or ""
end

function M.periodicInit()
    return { startTime = -1, durationMili = -1 }
end

function M.periodicStart(t, durationMili)
    if t == nil then return end
    t.startTime = getTime()
    t.durationMili = num(durationMili, -1)
end

function M.periodicStop(t)
    if t == nil then return end
    t.durationMili = -1
end

function M.periodicHasPassed(t, show_log)
    if t == nil or num(t.durationMili, -1) <= 0 then
        return false
    end
    local elapsed = getTime() - num(t.startTime, 0)
    if show_log == true then
        log('elapsed: %0.1f/%0.1f sec', elapsed/100, t.durationMili/1000)
    end
    return (elapsed * 10) >= t.durationMili
end

function M.periodicGetElapsedTime(t, show_log)
    if t == nil then return 0 end
    local elapsed = getTime() - num(t.startTime, 0)
    local elapsedMili = elapsed * 10
    if show_log == true then
        log('elapsed: %0.1f/%0.1f sec', elapsed/100, num(t.durationMili, 0)/1000)
    end
    return elapsedMili
end

function M.periodicReset(t)
    if t == nil then return end
    t.startTime = getTime()
    M.periodicGetElapsedTime(t)
end

function M.getDurationMili(t)
    return t and t.durationMili or -1
end

function M.isTelemetryAvailable()
    if num(getRSSI(), 0) ~= 0 then return true end
    if num(getValue("1RSS"), 0) ~= 0 then return true end
    if num(getValue("2RSS"), 0) ~= 0 then return true end
    if num(getValue("RQly"), 0) > 0 then return true end
    if num(getValue("VFR"), 0) > 0 then return true end
    return false
end

function M.detectResetEvent(wgt, callback_onTelemetryResetEvent)
    if wgt == nil then return end
    local currMinRSSI = tonumber(getValue('RSSI-'))
    if currMinRSSI == nil then return end
    wgt.telemResetLowestMinRSSI = num(wgt.telemResetLowestMinRSSI, 101)
    if currMinRSSI == wgt.telemResetLowestMinRSSI then return end
    if currMinRSSI < wgt.telemResetLowestMinRSSI then
        wgt.telemResetLowestMinRSSI = currMinRSSI
        return
    end
    wgt.telemResetLowestMinRSSI = 101
    log("telemetry reset event detected")
    if callback_onTelemetryResetEvent then
        callback_onTelemetryResetEvent(wgt)
    end
end

function M.getSensorInfoByName(sensorName)
    if sensorName == nil or sensorName == "" then return nil end
    sensorName = string.gsub(tostring(sensorName), "-", "")
    sensorName = string.gsub(sensorName, "+", "")
    for i = 0, 59, 1 do
        local s2 = model.getSensor(i)
        if s2 ~= nil and s2.name == sensorName then
            return {
                type = s2.type,
                name = s2.name,
                unit = M.unitIdToString(s2.unit),
                prec = s2.prec,
                id = s2.id,
                instance = s2.instance,
                formula = s2.formula,
            }
        end
    end
    return nil
end

function M.getSensorPrecession(sensorName)
    local sensorInfo = M.getSensorInfoByName(sensorName)
    if sensorInfo == nil then return -1 end
    return sensorInfo.prec
end

function M.isSensorExist(sensorName)
    return M.getSensorInfoByName(sensorName) ~= nil
end

function M.cleanInvalidCharFromGetFieldInfo(sourceName)
    if sourceName == nil or #sourceName == 0 then return "" end
    if #sourceName > 0 and string.byte(string.sub(sourceName, 1, 1)) > 127 then
        sourceName = string.sub(sourceName, 2, -1)
    end
    if #sourceName > 0 and string.byte(string.sub(sourceName, 1, 1)) > 127 then
        sourceName = string.sub(sourceName, 2, -1)
    end
    return sourceName
end

function M.getSourceNameCleaned(source)
    if source == nil then return "N/A" end
    local sourceName = getSourceName(source)
    if sourceName == nil then return "N/A" end
    return M.cleanInvalidCharFromGetFieldInfo(sourceName)
end

function M.getFontSizeRelative(orgFontSize, delta)
    for i = 1, #M.FONT_LIST do
        if M.FONT_LIST[i] == orgFontSize then
            local newIndex = math.max(1, math.min(#M.FONT_LIST, i + num(delta, 0)))
            return M.FONT_LIST[newIndex]
        end
    end
    return orgFontSize
end

function M.getFontIndex(fontSize, defaultFontSize)
    for i = 1, #M.FONT_LIST do
        if M.FONT_LIST[i] == fontSize then
            return i
        end
    end
    return defaultFontSize
end

function M.lcdSizeTextFixed(txt, font_size)
    local s = tostring(txt or "")
    local f = font_size or FS.FONT_6
    local ts_w, ts_h = lcd.sizeText(s, f)
    local v_offset = 0
    if f == FS.FONT_38 then
        v_offset = -4*lvSCALE; ts_h = 50*lvSCALE; ts_w = ts_w - 3
    elseif f == FS.FONT_24 then
        v_offset = -4*lvSCALE; ts_h = 38*lvSCALE
    elseif f == FS.FONT_16 then
        v_offset = -6*lvSCALE; ts_h = 28*lvSCALE
    elseif f == FS.FONT_12 then
        v_offset = -5*lvSCALE; ts_h = 20*lvSCALE
    elseif f == FS.FONT_8 then
        v_offset = -3*lvSCALE; ts_h = 15*lvSCALE
    elseif f == FS.FONT_6 then
        v_offset = -2*lvSCALE; ts_h = 14*lvSCALE
    end
    return ts_w, ts_h, v_offset
end

function M.getFontSize(wgt, txt, max_w, max_h, max_font_size)
    local maxFontIndex = M.getFontIndex(max_font_size, 1)
    local mw = num(max_w, 0)
    local mh = num(max_h, 0)
    for idx = maxFontIndex, 2, -1 do
        local f = M.FONT_LIST[idx]
        local w, h, v_offset = M.lcdSizeTextFixed(txt, f)
        if w <= mw and h <= mh then
            return f, w, h, v_offset
        end
    end
    local w, h, v_offset = M.lcdSizeTextFixed(txt, FS.FONT_6)
    return FS.FONT_6, w, h, v_offset
end

local percent_list_lipo = {
    {3.000,  0},
    {3.093,  1}, {3.196,  2}, {3.301,  3}, {3.401,  4}, {3.477,  5}, {3.544,  6}, {3.601,  7}, {3.637,  8}, {3.664,  9}, {3.679, 10},
    {3.683, 11}, {3.689, 12}, {3.692, 13}, {3.705, 14}, {3.710, 15}, {3.713, 16}, {3.715, 17}, {3.720, 18}, {3.731, 19}, {3.735, 20},
    {3.744, 21}, {3.753, 22}, {3.756, 23}, {3.758, 24}, {3.762, 25}, {3.767, 26}, {3.774, 27}, {3.780, 28}, {3.783, 29}, {3.786, 30},
    {3.789, 31}, {3.794, 32}, {3.797, 33}, {3.800, 34}, {3.802, 35}, {3.805, 36}, {3.808, 37}, {3.811, 38}, {3.815, 39}, {3.818, 40},
    {3.822, 41}, {3.825, 42}, {3.829, 43}, {3.833, 44}, {3.836, 45}, {3.840, 46}, {3.843, 47}, {3.847, 48}, {3.850, 49}, {3.854, 50},
    {3.857, 51}, {3.860, 52}, {3.863, 53}, {3.866, 54}, {3.870, 55}, {3.874, 56}, {3.879, 57}, {3.888, 58}, {3.893, 59}, {3.897, 60},
    {3.902, 61}, {3.906, 62}, {3.911, 63}, {3.918, 64}, {3.923, 65}, {3.928, 66}, {3.939, 67}, {3.943, 68}, {3.949, 69}, {3.955, 70},
    {3.961, 71}, {3.968, 72}, {3.974, 73}, {3.981, 74}, {3.987, 75}, {3.994, 76}, {4.001, 77}, {4.007, 78}, {4.014, 79}, {4.021, 80},
    {4.029, 81}, {4.036, 82}, {4.044, 83}, {4.052, 84}, {4.062, 85}, {4.074, 86}, {4.085, 87}, {4.095, 88}, {4.105, 89}, {4.111, 90},
    {4.116, 91}, {4.120, 92}, {4.125, 93}, {4.129, 94}, {4.135, 95}, {4.145, 96}, {4.176, 97}, {4.179, 98}, {4.193, 99}, {4.200,100},
}

M.getCellPercent = function(cellValue)
    local v = tonumber(cellValue)
    if v == nil or v ~= v or v <= percent_list_lipo[1][1] then
        return 0
    end
    if v >= percent_list_lipo[#percent_list_lipo][1] then
        return 100
    end
    local l, u = 1, #percent_list_lipo
    while l <= u do
        local n = (u + l) // 2
        if v >= percent_list_lipo[n][1] and v <= percent_list_lipo[n+1][1] then
            if v < (percent_list_lipo[n][1] + percent_list_lipo[n+1][1]) / 2 then
                return percent_list_lipo[n][2]
            else
                return percent_list_lipo[n+1][2]
            end
        end
        if v < percent_list_lipo[n][1] then u = n - 1 else l = n + 1 end
    end
    return 0
end

M.calcCellCount = function(singleVoltage)
    local v = tonumber(singleVoltage)
    if v == nil or v ~= v or v <= 0 then
        return 1
    end
    local topCellVoltage = 4.30
    for i = 1, 14 do
        if v < topCellVoltage * i then
            return i
        end
    end
    return 1
end

M.isFileExist = function(file_name)
    if file_name == nil or file_name == "" then return false end
    local hFile = io.open(file_name, "r")
    if hFile == nil then return false end
    io.close(hFile)
    return true
end

return M
