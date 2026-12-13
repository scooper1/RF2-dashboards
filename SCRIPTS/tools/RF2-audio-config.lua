-- TNS|RF2 Audio Config|TNE

local baseDir = "/SCRIPTS/RF2-dashboards"
local cfgPath = baseDir .. "/parts/audio_config.lua"

local FS = { FONT_12 = MIDSIZE, FONT_8 = 0, FONT_6 = SMLSIZE }
local lvSCALE = (lvgl and lvgl.LCD_SCALE) or 1

local DEFAULT_EVENTS = {
    { key = "capacity",        label = "Capacity",    file = "capacity.wav",    enabled = true },
    { key = "arm_error",       label = "Arm Block",   file = "arm_error.wav",   enabled = true },
    { key = "no_battery",      label = "No Batt",     file = "no_battery.wav",  enabled = true },
    { key = "low_battery",     label = "Low Cell",    file = "low_battery.wav", enabled = true },
    { key = "low_rpm",         label = "Low RPM",     file = "low_rpm.wav",     enabled = true },
    { key = "takeoff",         label = "Takeoff",     file = "takeoff.wav",     enabled = true },
    { key = "landing",         label = "Landing",     file = "landing.wav",     enabled = true },
    { key = "disarm_reminder", label = "Disarm Warn", file = "disarm.wav",      enabled = true },
    { key = "gov_0",           label = "Gov 0 OFF",   file = "gov_0.wav",       enabled = true },
    { key = "gov_1",           label = "Gov 1 IDLE",  file = "gov_1.wav",       enabled = true },
    { key = "gov_2",           label = "Gov 2 SPOOL", file = "gov_2.wav",       enabled = true },
    { key = "gov_3",           label = "Gov 3 RECOV", file = "gov_3.wav",       enabled = true },
    { key = "gov_4",           label = "Gov 4 ACTIV", file = "gov_4.wav",       enabled = true },
    { key = "gov_5",           label = "Gov 5 THOFF", file = "gov_5.wav",       enabled = true },
    { key = "gov_6",           label = "Gov 6 LOST",  file = "gov_6.wav",       enabled = true },
    { key = "gov_7",           label = "Gov 7 AUTOR", file = "gov_7.wav",       enabled = true },
    { key = "gov_8",           label = "Gov 8 BAIL",  file = "gov_8.wav",       enabled = true },
}

local events = {}
local wavList = {}
local statusMsg = "Pick sound, Test, or tap Defaults"
local pageIdx = 1
local ROWS_PER_PAGE = 6

local function cloneDefaults()
    events = {}
    for i = 1, #DEFAULT_EVENTS do
        local d = DEFAULT_EVENTS[i]
        events[i] = { key = d.key, label = d.label, file = d.file, enabled = d.enabled }
    end
end

local function fileExists(path)
    local f = io.open(path, "r")
    if f ~= nil then io.close(f) return true end
    return false
end

local function scanWavFolders()
    wavList = {}
    local seen = {}
    local dirs = { baseDir .. "/sounds", "/SOUNDS/en", "/SOUNDS/en/SYSTEM" }
    for d = 1, #dirs do
        if dir then
            local ok, iter, state, var = pcall(dir, dirs[d])
            if ok and iter then
                for fname in iter, state, var do
                    if type(fname) == "string" and string.lower(string.sub(fname, -4)) == ".wav" then
                        if not seen[fname] then
                            seen[fname] = true
                            table.insert(wavList, fname)
                        end
                    end
                end
            end
        end
    end
    table.sort(wavList)
end

local function resolveWavPath(filename)
    local paths = {
        { baseDir .. "/sounds/" .. filename, "RF2" },
        { "/SOUNDS/en/" .. filename, "EN" },
        { "/SOUNDS/en/SYSTEM/" .. filename, "SYS" },
    }
    for i = 1, #paths do
        if fileExists(paths[i][1]) then
            return paths[i][1], paths[i][2]
        end
    end
    return nil, "Missing"
end

local function loadConfig()
    cloneDefaults()
    local ok, mod = pcall(function() return loadScript(cfgPath, "btd")() end)
    if ok and type(mod) == "table" and type(mod.events) == "table" then
        for i = 1, #events do
            local saved = mod.events[events[i].key]
            if type(saved) == "table" then
                if saved.file ~= nil then events[i].file = saved.file end
                if saved.enabled ~= nil then events[i].enabled = (saved.enabled == true) end
            end
        end
    end
end

local function saveConfig()
    local f = io.open(cfgPath, "w")
    if f == nil then statusMsg = "Error writing audio_config.lua" return end

    io.write(f, "local baseDir = \"/SCRIPTS/RF2-dashboards\"\n\nlocal M = {\n    events = {\n")
    for i = 1, #events do
        local ev = events[i]
        io.write(f, string.format("        %-15s = { file = %q, enabled = %s },\n", ev.key, ev.file, tostring(ev.enabled)))
    end
    io.write(f, "    },\n}\n\nfunction M.playEvent(eventKey)\n    local entry = M.events[eventKey]\n    if entry == nil or entry.enabled == false then return false end\n    local searchPaths = {\n        baseDir .. \"/sounds/\" .. entry.file,\n        \"/SOUNDS/en/\" .. entry.file,\n        \"/SOUNDS/en/SYSTEM/\" .. entry.file,\n    }\n    for i = 1, #searchPaths do\n        local h = io.open(searchPaths[i], \"r\")\n        if h ~= nil then io.close(h) playFile(searchPaths[i]) return true end\n    end\n    return false\nend\n\nreturn M\n")
    io.close(f)
    statusMsg = "Saved audio_config.lua"
end

local function playWavByName(filename)
    local path, src = resolveWavPath(filename)
    if path ~= nil then
        playFile(path)
        statusMsg = string.format("Playing %s [%s]", filename, src)
    else
        playTone(880, 150, 0)
        statusMsg = string.format("Missing: %s", filename)
    end
end

local function buildUI()
    lvgl.clear()
    lvgl.rectangle({ x = 0, y = 0, w = LCD_W, h = LCD_H, color = lcd.RGB(0x111111), filled = true })
    lvgl.rectangle({ x = 0, y = 0, w = LCD_W, h = 28 * lvSCALE, color = DARKGREY, filled = true })

    local totalPages = math.ceil(#events / ROWS_PER_PAGE)
    lvgl.label({
        x = 8 * lvSCALE, y = 5 * lvSCALE, font = FS.FONT_8, color = WHITE,
        text = string.format("RF2 Audio (%d/%d)", pageIdx, totalPages),
    })

    lvgl.button({
        x = LCD_W - 196 * lvSCALE, y = 2 * lvSCALE, w = 68 * lvSCALE, h = 24 * lvSCALE,
        text = "Defaults",
        press = function()
            cloneDefaults()
            saveConfig()
            statusMsg = "Reset all events to defaults"
            buildUI()
        end,
    })
    lvgl.button({
        x = LCD_W - 124 * lvSCALE, y = 2 * lvSCALE, w = 56 * lvSCALE, h = 24 * lvSCALE,
        text = "< Prev",
        press = function()
            pageIdx = (pageIdx > 1) and (pageIdx - 1) or totalPages
            buildUI()
        end,
    })
    lvgl.button({
        x = LCD_W - 64 * lvSCALE, y = 2 * lvSCALE, w = 56 * lvSCALE, h = 24 * lvSCALE,
        text = "Next >",
        press = function()
            pageIdx = (pageIdx < totalPages) and (pageIdx + 1) or 1
            buildUI()
        end,
    })

    local rowY = 33 * lvSCALE
    local rowH = 32 * lvSCALE
    local startIdx = (pageIdx - 1) * ROWS_PER_PAGE + 1
    local endIdx = math.min(#events, startIdx + ROWS_PER_PAGE - 1)

    for idx = startIdx, endIdx do
        local slot = idx - startIdx + 1
        local y = rowY + (slot - 1) * (rowH + 3 * lvSCALE)

        local rowValues = {}
        local selectedChoice = 1
        local found = false
        for w = 1, #wavList do
            table.insert(rowValues, wavList[w])
            if wavList[w] == events[idx].file then
                selectedChoice = w
                found = true
            end
        end
        if not found then
            table.insert(rowValues, 1, events[idx].file .. " [!]")
            selectedChoice = 1
        end

        lvgl.rectangle({ x = 6 * lvSCALE, y = y, w = LCD_W - 12 * lvSCALE, h = rowH, rounded = 5 * lvSCALE, filled = true, color = lcd.RGB(0x1E1E1E) })
        lvgl.label({ x = 10 * lvSCALE, y = y + 7 * lvSCALE, font = FS.FONT_6, color = WHITE, text = events[idx].label })

        lvgl.choice({
            x = 96 * lvSCALE,
            y = y + 2 * lvSCALE,
            w = LCD_W - 224 * lvSCALE,
            h = rowH - 4 * lvSCALE,
            title = events[idx].label,
            values = rowValues,
            get = function() return selectedChoice end,
            set = function(val)
                selectedChoice = val
                local picked = rowValues[val]
                if picked ~= nil then
                    picked = string.gsub(picked, " %[!%]$", "")
                    events[idx].file = picked
                    saveConfig()
                    playWavByName(picked)
                end
            end,
        })

        lvgl.button({
            x = LCD_W - 124 * lvSCALE, y = y + 2 * lvSCALE, w = 54 * lvSCALE, h = rowH - 4 * lvSCALE,
            text = "Test",
            press = function() playWavByName(events[idx].file) end,
        })
        lvgl.button({
            x = LCD_W - 66 * lvSCALE, y = y + 2 * lvSCALE, w = 50 * lvSCALE, h = rowH - 4 * lvSCALE,
            text = events[idx].enabled and "ON" or "OFF",
            press = function()
                events[idx].enabled = not events[idx].enabled
                saveConfig()
                buildUI()
            end,
        })
    end

    lvgl.label({
        x = 8 * lvSCALE, y = LCD_H - 20 * lvSCALE, font = FS.FONT_6, color = YELLOW,
        text = function() return statusMsg end,
    })
end

local function init()
    scanWavFolders()
    loadConfig()
    if lvgl and lvgl.clear then buildUI() end
end

local function run(event, touchState)
    if event == EVT_VIRTUAL_EXIT then return 1 end
    return 0
end

return { init = init, run = run, useLvgl = true }
