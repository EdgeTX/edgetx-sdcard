--
-- Copyright (C) EdgeTX
--
-- License GPLv2: http://www.gnu.org/licenses/gpl-2.0.html
--
-- This program is free software; you can redistribute it and/or modify
-- it under the terms of the GNU General Public License version 2 as
-- published by the Free Software Foundation.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
-- GNU General Public License for more details.
--

-- Displays UI rendering performance from lvgl.getPerf() and the CPU load
-- from getCpuLoad() and, optionally, publishes them as Lua telemetry
-- sensors (FPS, UI%, CPU%) that can be logged, used in logical switches or
-- shown in other widgets.

local name = "UI Perf"

-- Sensors are created with this ID/instance on first run
local SENSOR_ID = 0x5F00
local SENSOR_INSTANCE = 0xE0

-- lvgl.getPerf() refreshes its figures every 300ms, no need to poll faster
local UPDATE_PERIOD = 30 -- 10ms ticks
local MAX_FPS = 33

-- LVGL scale factor for high-DPI displays
local lvSCALE = lvgl.LCD_SCALE or 1

local options = {
    { "sensors", BOOL, 0 },
    { "textcolor", COLOR, COLOR_THEME_PRIMARY1 },
}

local function translate(nam)
    local translations = {
        sensors = "Create sensors",
        textcolor = "Text color",
    }
    return translations[nam]
end

local function format_texts(widget)
    local keys = widget.keys
    if not keys then return end
    for i, k in ipairs(keys) do
        local v = widget.text[k] or "--"
        if widget.showValues == false then
            v = ""
        end
        widget.label[k] = k .. ": " .. v
    end
end

local TRACK_COLOR = DARKGREY or GREY

local function clamp_pct(v)
    return math.max(0, math.min(100, v))
end

-- high fps is good, high ui task / cpu load is bad
local function bar_color(key, pct)
    local load = key == "FPS" and (100 - pct) or pct
    if load < 60 then return GREEN end
    if load < 85 then return ORANGE end
    return RED
end

local function sample(widget)
    local now = getTime()
    if now - widget.lastUpdate < UPDATE_PERIOD then
        return
    end
    widget.lastUpdate = now

    if widget.hasPerf then
        widget.fps, widget.taskload = lvgl.getPerf()
        widget.text.FPS = string.format("%d/%d", widget.fps, MAX_FPS)
        widget.text.UI = string.format("%d%%", widget.taskload)
        widget.pct.FPS = clamp_pct(100 * widget.fps / MAX_FPS)
        widget.pct.UI = clamp_pct(widget.taskload)
    end
    if widget.hasCpu then
        widget.cpu = getCpuLoad()
        widget.text.CPU = widget.cpu and string.format("%d%%", widget.cpu) or nil
        widget.pct.CPU = clamp_pct(widget.cpu or 0)
    end
    format_texts(widget)

    if widget.options.sensors == 1 then
        if widget.hasPerf then
            setTelemetryValue(SENSOR_ID, 0, SENSOR_INSTANCE, widget.fps, UNIT_RAW, 0, "FPS")
            setTelemetryValue(SENSOR_ID + 1, 0, SENSOR_INSTANCE, widget.taskload, UNIT_PERCENT, 0, "UI%")
        end
        if widget.cpu then
            setTelemetryValue(SENSOR_ID + 2, 0, SENSOR_INSTANCE, widget.cpu, UNIT_PERCENT, 0, "CPU%")
        end
    end
end

-- Retained LVGL labels: the zone only redraws when a value changes
local function build(widget)
    if lvgl == nil then return end
    lvgl.clear()

    local z = widget.zone
    local color = widget.options.textcolor

    if not (widget.hasPerf or widget.hasCpu) then
        lvgl.label({ x = 2, y = 2, text = "lvgl.getPerf() / getCpuLoad() not available",
                     font = SMLSIZE, color = COLOR_THEME_WARNING })
        return
    end

    local keys = {}
    if widget.hasPerf then
        keys[#keys + 1] = "FPS"
        keys[#keys + 1] = "UI"
    end
        keys[#keys + 1] = "CPU"

    widget.keys = keys
    format_texts(widget)

    local font = z.h >= 60 and 0 or SMLSIZE
    local lineH = (z.h >= 60) and 18 * lvSCALE or 13*lvSCALE
    local lineY = (z.h >= 60) and 4 * lvSCALE or 0 * lvSCALE
    local barW = math.floor(z.w * 0.4)
    local barX = z.w - barW - 4 * lvSCALE
    local barH = math.max(lineH - 6 * lvSCALE, 4)
    local r = math.floor(barH / 2)

    for i, k in ipairs(keys) do
        local y = lineY + (i - 1) * lineH
        local pct = widget.pct
        lvgl.label({
            x = 4, y = y, font = font, color = color,
            text = function() return widget.label[k] end,
        })

        -- dark track plus a fill that grows from the left
        local barY = y + 2 * lvSCALE
        lvgl.rectangle({ x = barX, y = barY, w = barW, h = barH, filled = true, rounded = r, color = TRACK_COLOR })
        lvgl.rectangle({
            x = barX, y = barY, w = 2 * r, h = barH, filled = true, rounded = r,
            color = function() return bar_color(k, pct[k] or 0) end,
            visible = function() return (pct[k] or 0) > 0 end,
            size = function() return math.max(barW * (pct[k] or 0) / 100, 2 * r), barH end,
        })
    end
end

local function create(zone, options)
    return {
        zone = zone,
        options = options,
        hasPerf = lvgl ~= nil and lvgl.getPerf ~= nil,
        hasCpu = getCpuLoad ~= nil,
        lastUpdate = -UPDATE_PERIOD,
        fps = 0,
        taskload = 0,
        cpu = nil,
        text = {},
        label = {},
        pct = { FPS = 0, UI = 0, CPU = 0 },
        line = "",
    }
end

local function update(widget, options)
    widget.options = options
    -- hide the values when the zone is too narrow for text next to the bars
    widget.showValues = widget.zone.w >= 140 * lvSCALE
    build(widget)
end

local function background(widget)
    if widget.hasPerf or widget.hasCpu then
        sample(widget)
    end
end

local function refresh(widget, event, touchState)
    if lvgl == nil then
        lcd.drawText(widget.zone.x + 2, widget.zone.y + 2, "LVGL not available", SMLSIZE + COLOR_THEME_WARNING)
        return
    end
    background(widget)
end

return {
    name = name,
    options = options,
    translate = translate,
    create = create,
    update = update,
    refresh = refresh,
    background = background,
    useLvgl = true,
}
