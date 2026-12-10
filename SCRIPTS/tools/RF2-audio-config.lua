-- TNS|RF2 Audio Config|TNE

local app_name = "RF2-audio-config"
local baseDir = "/SCRIPTS/RF2-dashboards"
local cfgPath = baseDir .. "/parts/audio_config.lua"

local FS = { FONT_16 = DBLSIZE, FONT_12 = MIDSIZE, FONT_8 = 0, FONT_6 = SMLSIZE }
local lvSCALE = (lvgl and lvgl.LCD_SCALE) or 1

local events = {
    { key = "capacity",    label = "Capacity Callout", file = "capacity.wav",    enabled = true },
    { key = "arm_error",   label = "Arming Blocked",   file = "arm_error.wav",   enabled = true },
    { key = "no_battery",  label = "No Main Battery",  file = "no_battery.wav",  enabled = true },
    { key = "low_battery", label = "Low Cell Warning", file = "low_battery.wav", enabled = true },
    { key = "low_rpm",     label = "Low RPM Warning",  file = "low_rpm.wav",     enabled = true },
    { key = "takeoff",     label = "Takeoff Alert",    file = "takeoff.wav",     enabled = true },
    { key = "landing",     label = "Landing Alert",    file = "landing.wav",     enabled = true },
}

local statusMsg = "Select an event to preview or toggle"
local selectedIdx = 1

local function fileExists(path)
    local f = io.open(path, "r")
    if f ~= nil then
        io.close(f)
        return true
    end
    return false
end

local function resolveWavPath(filename)
    local customPath = baseDir .. "/sounds/" .. filename
    if fileExists(customPath) then
        return customPath, "Custom"
    end
    local sysPath = "/SOUNDS/en/" .. filename
    if fileExists(sysPath) then
        return sysPath, "System"
    end
    return nil, "Missing"
end

local function loadConfig()
    local ok, mod = pcall(function()
        return loadScript(cfgPath, "btd")()
    end)
    if ok and type(mod) == "table" and type(mod.events) == "table" then
        for i = 1, #events do
            local ev = events[i]
            local saved = mod.events[ev.key]
            if type(saved) == "table" then
                if saved.file ~= nil then ev.file = saved.file end
                if saved.enabled ~= nil then ev.enabled = (saved.enabled == true) end
            elseif type(saved) == "string" then
                ev.file = saved
            end
        end
    end
end

local function saveConfig()
    local f = io.open(cfgPath, "w")
    if f == nil then
        statusMsg = "Error: cannot write audio_config.lua"
        return
    end

    io.write(f, "local baseDir = \"/SCRIPTS/RF2-dashboards\"\n\n")
    io.write(f, "local M = {\n")
    io.write(f, "    events = {\n")
    for i = 1, #events do
        local ev = events[i]
        io.write(f, string.format("        %s = { file = %q, enabled = %s },\n",
            ev.key, ev.file, tostring(ev.enabled)))
    end
    io.write(f, "    },\n")
    io.write(f, "}\n\n")
    io.write(f, "function M.playEvent(eventKey)\n")
    io.write(f, "    local entry = M.events[eventKey]\n")
    io.write(f, "    if entry == nil or entry.enabled == false then return false end\n")
    io.write(f, "    local customPath = baseDir .. \"/sounds/\" .. entry.file\n")
    io.write(f, "    local h = io.open(customPath, \"r\")\n")
    io.write(f, "    if h ~= nil then\n")
    io.write(f, "        io.close(h)\n")
    io.write(f, "        playFile(customPath)\n")
    io.write(f, "        return true\n")
    io.write(f, "    end\n")
    io.write(f, "    playFile(\"/SOUNDS/en/\" .. entry.file)\n")
    io.write(f, "    return true\n")
    io.write(f, "end\n\n")
    io.write(f, "return M\n")
    io.close(f)

    statusMsg = "Saved to parts/audio_config.lua"
end

local function previewEvent(idx)
    local ev = events[idx]
    if ev == nil then return end
    local path, src = resolveWavPath(ev.file)
    if path ~= nil then
        playFile(path)
        statusMsg = string.format("Playing %s (%s)", ev.file, src)
    else
        playTone(880, 150, 0)
        statusMsg = string.format("Missing file: %s", ev.file)
    end
end

local function toggleEvent(idx)
    local ev = events[idx]
    if ev == nil then return end
    ev.enabled = not ev.enabled
    saveConfig()
end

local function buildUI()
    lvgl.clear()

    -- Background
    lvgl.rectangle({ x = 0, y = 0, w = LCD_W, h = LCD_H, color = lcd.RGB(0x111111), filled = true })

    -- Header bar
    lvgl.rectangle({ x = 0, y = 0, w = LCD_W, h = 28 * lvSCALE, color = DARKGREY, filled = true })
    lvgl.label({ x = 10 * lvSCALE, y = 4 * lvSCALE, text = "RF2 Dashboard Audio Config", font = FS.FONT_12, color = WHITE })

    local rowY = 32 * lvSCALE
    local rowH = 26 * lvSCALE

    for i = 1, #events do
        local idx = i
        local ev = events[idx]
        local y = rowY + (idx - 1) * (rowH + 3 * lvSCALE)

        lvgl.box({
            x = 8 * lvSCALE,
            y = y,
            w = LCD_W - 16 * lvSCALE,
            h = rowH,
            children = {
                {
                    type = "rectangle",
                    x = 0,
                    y = 0,
                    w = LCD_W - 16 * lvSCALE,
                    h = rowH,
                    rounded = 6 * lvSCALE,
                    filled = true,
                    color = function()
                        return (selectedIdx == idx) and lcd.RGB(0x2B3A4A) or lcd.RGB(0x1E1E1E)
                    end,
                },
                {
                    type = "label",
                    x = 8 * lvSCALE,
                    y = 4 * lvSCALE,
                    font = FS.FONT_8,
                    color = WHITE,
                    text = ev.label,
                },
                {
                    type = "label",
                    x = 175 * lvSCALE,
                    y = 5 * lvSCALE,
                    font = FS.FONT_6,
                    color = LIGHTGREY,
                    text = function()
                        local _, src = resolveWavPath(ev.file)
                        return string.format("%s [%s]", ev.file, src)
                    end,
                },
                {
                    type = "button",
                    x = LCD_W - 145 * lvSCALE,
                    y = 2 * lvSCALE,
                    w = 60 * lvSCALE,
                    h = rowH - 4 * lvSCALE,
                    text = "Test",
                    press = function()
                        selectedIdx = idx
                        previewEvent(idx)
                    end,
                },
                {
                    type = "button",
                    x = LCD_W - 80 * lvSCALE,
                    y = 2 * lvSCALE,
                    w = 56 * lvSCALE,
                    h = rowH - 4 * lvSCALE,
                    text = function()
                        return events[idx].enabled and "ON" or "OFF"
                    end,
                    press = function()
                        selectedIdx = idx
                        toggleEvent(idx)
                    end,
                },
            },
        })
    end

    -- Footer status line
    lvgl.label({
        x = 10 * lvSCALE,
        y = LCD_H - 20 * lvSCALE,
        font = FS.FONT_6,
        color = YELLOW,
        text = function() return statusMsg end,
    })
end

local function init()
    loadConfig()
    if lvgl and lvgl.clear then
        buildUI()
    end
end

local function run(event, touchState)
    if event == EVT_VIRTUAL_NEXT then
        selectedIdx = (selectedIdx % #events) + 1
    elseif event == EVT_VIRTUAL_PREV then
        selectedIdx = ((selectedIdx - 2) % #events) + 1
    elseif event == EVT_VIRTUAL_ENTER then
        toggleEvent(selectedIdx)
    elseif event == EVT_VIRTUAL_EXIT then
        return 1
    end
    return 0
end

return { init = init, run = run, useLvgl = true }
