--[[
#########################################################################
#                                                                       #
# Telemetry Widget script for RadioMaster TX16S                         #
# Copyright "Offer Shmuely"                                             #
#                                                                       #
# License GPLv2: http://www.gnu.org/licenses/gpl-2.0.html               #
#                                                                       #
# This program is free software; you can redistribute it and/or modify  #
# it under the terms of the GNU General Public License version 2 as     #
# published by the Free Software Foundation.                            #
#                                                                       #
# This program is distributed in the hope that it will be useful        #
# but WITHOUT ANY WARRANTY; without even the implied warranty of        #
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the         #
# GNU General Public License for more details.                          #
#                                                                       #
#########################################################################

 widget to display the levels of lipo/li-ion battery with indication of each cell (flvss)
]]

-- Author: 3djc & Offer Shmuely
-- Date: 2021-2026
local app_name = "BattCheck"
local app_ver = "1.0"

-- shared per-widget libraries
local m_log = loadScript("/WIDGETS/" .. app_name .. "/lib_log.lua", "btd")(app_name, "/WIDGETS/" .. app_name)
local tools = loadScript("/WIDGETS/" .. app_name .. "/lib_widget_tools.lua", "btd")(m_log, app_name, true)

local FS = tools.FS
local lvSCALE = lvgl.LCD_SCALE or 1

local MAX_CELLS = 8
local DATA_REFRESH_MILI = 500 -- display data (percents, colors, texts), every half second
local BACKGROUND_INTERVAL = 10 -- minimum time between two background runs, in 10 ms ticks (100 ms)

-- data gathered from commercial lipo sensors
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

local percent_list_hv = {
    {3.000,  0},
    {3.093,  1}, {3.196,  2}, {3.301,  3}, {3.401,  4}, {3.477,  5}, {3.544,  6}, {3.601,  7}, {3.637,  8}, {3.664,  9}, {3.679, 10},
    {3.683, 11}, {3.689, 12}, {3.692, 13}, {3.705, 14}, {3.710, 15}, {3.713, 16}, {3.715, 17}, {3.720, 18}, {3.731, 19}, {3.735, 20},
    {3.744, 21}, {3.753, 22}, {3.756, 23}, {3.758, 24}, {3.762, 25}, {3.767, 26}, {3.774, 27}, {3.780, 28}, {3.783, 29}, {3.786, 30},
    {3.789, 31}, {3.794, 32}, {3.797, 33}, {3.800, 34}, {3.802, 35}, {3.805, 36}, {3.808, 37}, {3.811, 38}, {3.815, 39}, {3.828, 40},
    {3.832, 41}, {3.836, 42}, {3.841, 43}, {3.846, 44}, {3.850, 45}, {3.855, 46}, {3.859, 47}, {3.864, 48}, {3.868, 49}, {3.873, 50},
    {3.877, 51}, {3.881, 52}, {3.885, 53}, {3.890, 54}, {3.895, 55}, {3.900, 56}, {3.907, 57}, {3.917, 58}, {3.924, 59}, {3.929, 60},
    {3.936, 61}, {3.942, 62}, {3.949, 63}, {3.957, 64}, {3.964, 65}, {3.971, 66}, {3.984, 67}, {3.990, 68}, {3.998, 69}, {4.006, 70},
    {4.015, 71}, {4.024, 72}, {4.032, 73}, {4.042, 74}, {4.050, 75}, {4.060, 76}, {4.069, 77}, {4.078, 78}, {4.088, 79}, {4.098, 80},
    {4.109, 81}, {4.119, 82}, {4.130, 83}, {4.141, 84}, {4.154, 85}, {4.169, 86}, {4.184, 87}, {4.197, 88}, {4.211, 89}, {4.220, 90},
    {4.229, 91}, {4.237, 92}, {4.246, 93}, {4.254, 94}, {4.264, 95}, {4.278, 96}, {4.302, 97}, {4.320, 98}, {4.339, 99}, {4.350,100},
}


-- from: https://electric-scooter.guide/guides/electric-scooter-battery-voltage-chart/
local percent_list_lion = {
    { 2.800,  0 }, { 2.840,  1 }, { 2.880,  2 }, { 2.920,  3 }, { 2.960,  4 },
    { 3.000,  5 }, { 3.040,  6 }, { 3.080,  7 }, { 3.096,  8 }, { 3.112,  9 },
    { 3.128, 10 }, { 3.144, 11 }, { 3.160, 12 }, { 3.176, 13 }, { 3.192, 14 },
    { 3.208, 15 }, { 3.224, 16 }, { 3.240, 17 }, { 3.256, 18 }, { 3.272, 19 },
    { 3.288, 20 }, { 3.304, 21 }, { 3.320, 22 }, { 3.336, 23 }, { 3.352, 24 },
    { 3.368, 25 }, { 3.384, 26 }, { 3.400, 27 }, { 3.416, 28 }, { 3.432, 29 },
    { 3.448, 30 }, { 3.464, 31 }, { 3.480, 32 }, { 3.496, 33 }, { 3.504, 34 },
    { 3.512, 35 }, { 3.520, 36 }, { 3.528, 37 }, { 3.536, 38 }, { 3.544, 39 },
    { 3.552, 40 }, { 3.560, 41 }, { 3.568, 42 }, { 3.576, 43 }, { 3.584, 44 },
    { 3.592, 45 }, { 3.600, 46 }, { 3.608, 47 }, { 3.616, 48 }, { 3.624, 49 },
    { 3.632, 50 }, { 3.640, 51 }, { 3.648, 52 }, { 3.656, 53 }, { 3.664, 54 },
    { 3.672, 55 }, { 3.680, 56 }, { 3.688, 57 }, { 3.696, 58 }, { 3.704, 59 },
    { 3.712, 60 }, { 3.720, 61 }, { 3.728, 62 }, { 3.736, 63 }, { 3.744, 64 },
    { 3.752, 65 }, { 3.760, 66 }, { 3.768, 67 }, { 3.776, 68 }, { 3.784, 69 },
    { 3.792, 70 }, { 3.800, 71 }, { 3.810, 72 }, { 3.820, 73 }, { 3.830, 74 },
    { 3.840, 75 }, { 3.850, 76 }, { 3.860, 77 }, { 3.870, 78 }, { 3.880, 79 },
    { 3.890, 80 }, { 3.900, 81 }, { 3.910, 82 }, { 3.920, 83 }, { 3.930, 84 },
    { 3.940, 85 }, { 3.950, 86 }, { 3.960, 87 }, { 3.970, 88 }, { 3.980, 89 },
    { 3.990, 90 }, { 4.000, 91 }, { 4.010, 92 }, { 4.030, 93 }, { 4.050, 94 },
    { 4.070, 95 }, { 4.090, 96 }, { 4.10, 100 }, { 4.15 ,100 }, { 4.20, 100},
}

local percent_list_life_po4 = {
    {2.500,  0},
    {2.509,  1}, {2.518,  2}, {2.527,  3}, {2.536,  4}, {2.545,  5}, {2.554,  6}, {2.563,  7}, {2.572,  8}, {2.581,  9}, {2.590, 10},
    {2.599, 11}, {2.608, 12}, {2.617, 13}, {2.626, 14}, {2.635, 15}, {2.644, 16}, {2.653, 17}, {2.662, 18}, {2.671, 19}, {2.680, 20},
    {2.689, 21}, {2.698, 22}, {2.707, 23}, {2.716, 24}, {2.725, 25}, {2.734, 26}, {2.743, 27}, {2.752, 28}, {2.761, 29}, {2.770, 30},
    {2.779, 31}, {2.788, 32}, {2.797, 33}, {2.806, 34}, {2.815, 35}, {2.824, 36}, {2.833, 37}, {2.842, 38}, {2.851, 39}, {2.860, 40},
    {2.869, 41}, {2.878, 42}, {2.887, 43}, {2.896, 44}, {2.905, 45}, {2.914, 46}, {2.923, 47}, {2.932, 48}, {2.941, 49}, {2.950, 50},
    {2.959, 51}, {2.968, 52}, {2.977, 53}, {2.986, 54}, {2.995, 55}, {3.004, 56}, {3.013, 57}, {3.022, 58}, {3.031, 59}, {3.040, 60},
    {3.049, 61}, {3.058, 62}, {3.067, 63}, {3.076, 64}, {3.085, 65}, {3.094, 66}, {3.103, 67}, {3.112, 68}, {3.121, 69}, {3.130, 70},
    {3.139, 71}, {3.148, 72}, {3.157, 73}, {3.166, 74}, {3.175, 75}, {3.184, 76}, {3.193, 77}, {3.202, 78}, {3.211, 79}, {3.220, 80},
    {3.229, 81}, {3.238, 82}, {3.247, 83}, {3.256, 84}, {3.265, 85}, {3.274, 86}, {3.283, 87}, {3.292, 88}, {3.301, 89}, {3.310, 90},
    {3.319, 91}, {3.328, 92}, {3.337, 93}, {3.346, 94}, {3.355, 95}, {3.364, 96}, {3.373, 97}, {3.382, 98}, {3.391, 99}, {3.400,100},
}

local function log(fmt, ...)
    m_log.info(fmt, ...)
end
--------------------------------------------------------------
-- battery logic (ported unchanged from the previous implementation)
--------------------------------------------------------------

-- clear old telemetry data upon reset event
local function onTelemetryResetEvent(wgt)
    wgt.telemResetCount = wgt.telemResetCount + 1

    wgt.cellDataLive = { 0, 0, 0, 0, 0, 0, 0, 0 }
    wgt.cellDataLivePercent = { 0, 0, 0, 0, 0, 0, 0, 0 }
    wgt.cellDataHistoryLowest = { 5, 5, 5, 5, 5, 5, 5, 5 }
    wgt.cellDataHistoryLowestPercent = { 5, 5, 5, 5, 5, 5, 5, 5 }
    wgt.cellDataHistoryCellLowest = 5
    log("telemetry reset: history cleared (count: %d)", wgt.telemResetCount)
end

-- the percent list of the selected battery type
local function getPercentList(wgt)
    local _percentList = percent_list_lipo
    if wgt.options.batt_type == 1 then
        _percentList = percent_list_lipo
    elseif wgt.options.batt_type == 2 then
        _percentList = percent_list_hv
    elseif wgt.options.batt_type == 3 then
        _percentList = percent_list_lion
    elseif wgt.options.batt_type == 4 then
        _percentList = percent_list_life_po4
    end
    return _percentList
end

-- this function return the percentage remaining in a single lipo cell (same as in the BattAnalog widget)
local function getCellPercent(wgt, cellValue)
    if cellValue == nil then
        return 0
    end

    local _percentList = getPercentList(wgt)

    -- if voltage too low, return 0%
    if cellValue <= _percentList[1][1] then
        return 0
    end

    -- if voltage too high, return 100%
    if cellValue >= _percentList[#_percentList][1] then
        return 100
    end

    -- binary search
    local l = 1
    local u = #_percentList
    while true do
        local n = (u + l) // 2
        if cellValue >= _percentList[n][1] and cellValue <= _percentList[n+1][1] then
            -- return closest value
            if cellValue < (_percentList[n][1] + _percentList[n + 1][1]) / 2 then
                return _percentList[n][2]
            else
                return _percentList[n+1][2]
            end
        end
        if cellValue < _percentList[n][1] then
            u = n
        else
            l = n
        end
    end

    return 0
end

-- simulator only: when there is no real cells sensor, generate fake cells so the layouts can be seen
-- (never active on a real radio, the version string of the simulator ends with "-simu")
local SIM_FAKE_CELLS = true
local SIM_CELL_COUNT = 6

local function isSimulator()
    local ok, _, radio_ver = pcall(getVersion)
    return ok and type(radio_ver) == "string" and string.sub(radio_ver, -5) == "-simu"
end
local IS_SIMULATOR = isSimulator()

local function getSimulatedCells()
    -- slow drift between about 3.70v and 3.95v, cell 2 is a bit lower than the others
    local t = getTime() / 100
    local base = 3.825 + 0.125 * math.sin(t / 20)
    local cells = {}
    for i = 1, SIM_CELL_COUNT do
        cells[i] = base + 0.01 * math.sin(t / 3 + i)
    end
    cells[2] = cells[2] - 0.08
    return cells
end

-- defined further down, forward declared because the data calculation below calls them
local getRangeColor
local updateDisplayData

-- calculate the battery data from the cells sensor
local function calculateBatteryData(wgt)
    local sensor = wgt.options.sensor
    local newCellData = sensor and getValue(sensor) or nil

    if type(newCellData) ~= "table" and SIM_FAKE_CELLS and IS_SIMULATOR then
        newCellData = getSimulatedCells()
    end

    if type(newCellData) ~= "table" then
        if wgt.isDataAvailable then
            log("no data: cells sensor is not available")
        end
        wgt.isDataAvailable = false
        return
    end

    local cellMax = 0
    local cellMin = 5
    local cellSum = 0
    local lowestIdx = 1
    for k, v in pairs(newCellData) do
        -- stores the lowest cell values in historical table (min 1v to consider a valid reading)
        local histLowest = wgt.cellDataHistoryLowest[k]
        if histLowest ~= nil and v > 1 and v < histLowest then
            wgt.cellDataHistoryLowest[k] = v

            -- calc history lowest of all cells
            if v < wgt.cellDataHistoryCellLowest then
                wgt.cellDataHistoryCellLowest = v
            end
        end

        -- calc highest of all cells
        if v > cellMax then
            cellMax = v
        end

        -- calc lowest of all cells (min 1v to consider a valid reading)
        if v < cellMin and v > 1 then
            cellMin = v
            lowestIdx = k
        end

        -- sum of all cells
        cellSum = cellSum + v
    end

    wgt.cellMin = cellMin
    wgt.cellMax = cellMax
    wgt.lowestCell = lowestIdx
    wgt.cellCount = #newCellData
    wgt.cellSum = cellSum

    -- average of all cells
    wgt.cellAvg = wgt.cellSum / wgt.cellCount

    wgt.cellDataLive = newCellData

    -- main and secondary values (cbShowVoltage: 1 = single cell (lowest), 2 = total voltage)
    if wgt.options.cbShowVoltage == 1 then
        wgt.mainValue = wgt.cellMin
        wgt.secondaryValue = wgt.cellSum
    else
        wgt.mainValue = wgt.cellSum
        wgt.secondaryValue = wgt.cellMin
    end

    if not wgt.isDataAvailable then
        log("data available: %d cells", wgt.cellCount)
    end
    wgt.isDataAvailable = true

    -- display data (percents, colors, texts), every half second
    if tools.periodicHasPassed(wgt.periodic1) or wgt.cellPercent == 0 then
        updateDisplayData(wgt)
        tools.periodicReset(wgt.periodic1)
    end
end

-- color for battery
-- this function returns red below 30%, orange from 30% to below 40%, and green from 40% up
local function getPercentColor(percent)
    if percent < 30 then
        return lcd.RGB(0xff, 0, 0)
    elseif percent < 40 then
        return lcd.RGB(0xff, 0x8c, 0)
    else
        return lcd.RGB(0, 0xdf, 0)
    end
end

-- color for cell
-- this function returns green at green_value, red at red_value and graduate in between
-- the optional brightness (0..1, default 1) darkens the returned color, used for the dim fills
function getRangeColor(value, green_value, red_value, brightness)
    local k = brightness or 1
    local r, g = 0, 0xdf
    local range = math.abs(green_value - red_value)
    if range ~= 0 and value ~= nil then
        if green_value > red_value then
            if value > green_value then
                r, g = 0, 0xdf
            elseif value < red_value then
                r, g = 0xdf, 0
            else
                g = math.floor(0xdf * (value - red_value) / range)
                r = 0xdf - g
            end
        else
            if value > green_value then
                r, g = 0, 0xdf
            elseif value < red_value then
                r, g = 0xdf, 0
            else
                r = math.floor(0xdf * (value - green_value) / range)
                g = 0xdf - r
            end
        end
    end
    return lcd.RGB(math.floor(r * k), math.floor(g * k), 0)
end

-- percents, colors and display texts, every half second (and once in create)
-- the layouts only read these fields, so no format or color calculation runs in every frame
function updateDisplayData(wgt)
    -- use batt percentage by lowest cell voltage
    wgt.cellPercent = getCellPercent(wgt, wgt.cellMin)
    wgt.percentColor = getPercentColor(wgt.cellPercent)

    for i = 1, wgt.cellCount, 1 do
        wgt.cellDataLivePercent[i] = getCellPercent(wgt, wgt.cellDataLive[i])
        wgt.cellDataHistoryLowestPercent[i] = getCellPercent(wgt, wgt.cellDataHistoryLowest[i])
        -- cell colors (bright and dim)
        wgt.cellColor[i] = getRangeColor(wgt.cellDataLive[i], wgt.cellMax, wgt.cellMax - 0.2)
        wgt.cellColorDim[i] = getRangeColor(wgt.cellDataLive[i], wgt.cellMax, wgt.cellMax - 0.2, 0.5)
    end

    local spread = wgt.cellMax - wgt.cellMin
    wgt.txtMain = string.format("%2.2fV", wgt.mainValue)
    wgt.txtPercent = wgt.cellPercent .. "%"
    wgt.txtPercentPad = string.format("%2.0f%%", wgt.cellPercent)
    wgt.txtSmall = string.format("%2.2fV   %2.0f%%", wgt.mainValue, wgt.cellPercent)
    wgt.txtSecondary = string.format("%2.2fV %dS", wgt.secondaryValue, wgt.cellCount)
    wgt.txtHistMin = string.format("Min %2.2fV", wgt.cellDataHistoryCellLowest)
    wgt.txtSpreadDv = string.format("dV %2.2fV", spread)
    wgt.txtMinDv = string.format("Min %2.2fV   dV %2.2fV", wgt.cellDataHistoryCellLowest, spread)
    wgt.txtHistLowest = string.format("%2.2fV", wgt.cellDataHistoryCellLowest)
    wgt.txtSpread = string.format("%2.2fV", spread)
    wgt.txtWeakest = string.format("%dS  weakest: cell %d", wgt.cellCount, wgt.lowestCell)
    for i = 1, MAX_CELLS do
        wgt.txtCell[i] = string.format("%.2f", wgt.cellDataLive[i] or 0)
    end
end

---------------------------------------------------------------------------------------------------
-- lvgl layouts


-- "no data" state: values are shown in grey and blink (about once a second)
local function isBlinkOn(wgt)
    return wgt.isDataAvailable or (getTime() % 100) < 50
end

-- the host calls dynamic fields without arguments, so the widget is bound in a closure
local function getTextColorFn(wgt)
    return function() return wgt.text_color end
end

-- all layout helpers below work in real screen pixels: zone size is used as is,
-- and fixed design numbers are multiplied with lvSCALE where they are written
-- add a text label
-- t.right: right edge of a right aligned text, t.cw: width of a centered text starting at t.x
local function addLabel(items, wgt, t)
    local x = t.x or 0
    local w = nil
    local align = nil
    if t.right then
        x = 0
        w = t.right
        align = RIGHT
    elseif t.cw then
        w = t.cw
        align = CENTER
    end
    local font = t.font

    local color = t.color or getTextColorFn(wgt)
    local text = t.text

    -- labels that never blink have no visible field at all, the others read the blink state calculated once per refresh
    local visible = nil
    if not t.noBlink then
        visible = function() return wgt.blinkOn end
    end

    items[#items + 1] = {
        type = "label",
        x = x,
        y = t.y,
        w = w,
        align = align,
        font = font,
        text = text,
        color = color,
        visible = visible
    }
end

-- track (empty part) of the charge bars
local TRACK_COLOR = DARKGREY or GREY

-- horizontal charge bar: dark rounded track plus a fill that grows from the left, colored by the percent
-- radius is optional, default is half of the height (fully rounded ends)
local function addChargeBar(items, wgt, x, y, w, h, radius)
    local r = radius or math.floor(h / 2)
    items[#items + 1] = { type = "rectangle", x = x, y = y, w = w, h = h, filled = true, rounded = r, color = TRACK_COLOR }
    items[#items + 1] = {
        type = "rectangle",
        filled = true,
        rounded = r,
        x = x,
        y = y,
        w = 2 * r,
        h = h,
        color = function() return wgt.percentColor end,
        visible = function() return wgt.cellPercent > 0 end,
        size = function() return math.max(w * wgt.cellPercent / 100, 2 * r), h end,
    }
end

-- the colors are calculated once a second with the other intensive data, brightness only selects the dim set
local function getLiveCellColorFn(wgt, brightness)
    local colors = brightness and wgt.cellColorDim or wgt.cellColor
    return function(i) return colors[i] or WHITE end
end

-- true for the cell with the lowest live voltage (never when there is only one cell), the index is found in the data calculation
local function isLowestCell(wgt, i)
    return wgt.cellCount >= 2 and wgt.lowestCell == i
end

-- one mini battery for cell i: outline with a nub on the right, dark track, dim fill with a bright end cap,
-- the live voltage centered inside and a small white triangle on the left when it is the lowest cell
-- x, y, w: position and full width (the nub included), h: height of the battery body
-- the geometry is fixed, only the fill width, the end cap position, the colors, the text and the triangle are dynamic
-- labelDy: optional, moves the voltage text down for batteries taller than about 19 px
local function addMiniBattery(items, wgt, i, x, y, w, h, labelDy)
    local s = lvSCALE
    local bodyW = w - 3 * s
    local fillH = h - 4 * s
    local dimColorFn = getLiveCellColorFn(wgt, 0.5)
    local colorFn = getLiveCellColorFn(wgt)
    local function fillW() return math.max((bodyW - 4 * s) * wgt.cellDataLivePercent[i] / 100, 2 * s) end
    local function hasFill() return wgt.cellDataLivePercent[i] > 0 end

    -- dark track of the battery body
    items[#items + 1] = { type = "rectangle", filled = true, rounded = 3 * s, x = x, y = y, w = bodyW, h = h, color = TRACK_COLOR }
    -- dim fill, its width is the live level
    items[#items + 1] = {
        type = "rectangle",
        filled = true,
        rounded = 2 * s,
        x = x + 2 * s,
        y = y + 2 * s,
        w = s,
        h = fillH,
        color = function() return dimColorFn(i) end,
        visible = hasFill,
        size = function() return fillW(), fillH end,
    }
    -- bright end cap of the fill
    items[#items + 1] = {
        type = "rectangle",
        filled = true,
        x = x,
        y = y + 2 * s,
        w = 2 * s,
        h = fillH,
        color = function() return colorFn(i) end,
        visible = hasFill,
        pos = function() return x + fillW(), y + 2 * s end,
    }
    -- battery outline and the nub on the right
    items[#items + 1] = { type = "rectangle", rounded = 3 * s, thickness = 1, x = x, y = y, w = bodyW, h = h, color = WHITE }
    items[#items + 1] = { type = "rectangle", filled = true, x = x + bodyW, y = y + math.floor(h / 4), w = 3 * s, h = math.floor(h / 2), color = WHITE }
    -- live cell voltage
    addLabel(items, wgt, { x = x, cw = bodyW, y = y - s + (labelDy or 0), font = FS.FONT_6, color = WHITE, text = function() return wgt.txtCell[i] end })
    -- lowest cell triangle (pointing down), bigger in a tall battery: 6 rows (11, 9, 7, 5, 3 and 1 px wide) or 5 rows (9 ... 1 px wide)
    -- solid white triangle built from filled rows (a hollow outline looked bad), the row widths shrink by 2 px: 11, 9, 7, 5, 3, 1
    -- the rows are children of one box, so only the box has a visible callback
    local rows = (h >= 24 * s) and 6 or 5
    local triY = y + math.floor((h - rows * s) / 2)
    local triRows = {}
    for r = 1, rows do
        triRows[r] = {
            type = "rectangle",
            filled = true,
            x = (r - 1) * s,
            y = (r - 1) * s,
            w = (2 * (rows - r) + 1) * s,
            h = s,
            color = WHITE,
        }
    end
    items[#items + 1] = {
        type = "box",
        x = x + 4 * s,
        y = triY,
        visible = function() return isLowestCell(wgt, i) end,
        children = triRows,
    }
end

-- zone size: 70x39 top bar
local function layoutTiny(wgt)
    local items = {}
    local b = { x = 50 *lvSCALE, y = 9 *lvSCALE, w = 16 *lvSCALE, h = 25 *lvSCALE }
    local right = wgt.zone.w - 25 *lvSCALE

    addLabel(items, wgt, { right = right, y = 5 *lvSCALE, font = FS.FONT_6, text = function() return wgt.txtPercent end })
    addLabel(items, wgt, { right = right, y = 20 *lvSCALE, font = FS.FONT_6, text = function() return wgt.txtMain end })

    local function fillH() return math.floor(b.h * wgt.cellPercent / 100) end
    items[#items + 1] = { type = "rectangle", x = b.x + 4 *lvSCALE, y = b.y - 2 *lvSCALE, w = 6 *lvSCALE, h = 3 *lvSCALE, filled = true, color = function() return wgt.options.color end }
    items[#items + 1] = { type = "rectangle", x = b.x, y = b.y, w = b.w, h = b.h, thickness = 2, color = function() return wgt.options.color end }
    items[#items + 1] = {
        type = "rectangle",
        filled = true,
        x = b.x,
        y = b.y,
        w = b.w,
        h = lvSCALE,
        color = function() return wgt.options.color end,
        visible = function() return fillH() > 0 and isBlinkOn(wgt) end,
        pos = function() return b.x, b.y + b.h - fillH() end,
        size = function() return b.w, math.max(fillH(), 1) end,
    }
    return items
end

-- zone size: 160x32 1/8th
local function layoutSmall(wgt)
    local items = {}
    local b = { x = 5 *lvSCALE, y = 5 *lvSCALE, w = wgt.zone.w - 10 *lvSCALE, h = wgt.zone.h - 9 *lvSCALE }

    addChargeBar(items, wgt, b.x, b.y, b.w, b.h)
    addLabel(items, wgt, {
        x = b.x + 15 *lvSCALE,
        y = b.y + lvSCALE,
        font = FS.FONT_12,
        text = function() return wgt.txtSmall end,
    })
    return items
end

-- zone size: 180x70 or 225x98 1/4th
local function layoutMedium(wgt)
    local items = {}
    local W = wgt.zone.w
    local H = wgt.zone.h
    local cellW = 58 *lvSCALE
    local margin = 4 *lvSCALE
    local cellX = W - margin - cellW
    local leftX = margin
    local leftW = cellX - 8 *lvSCALE - leftX

    -- left side: voltage, charge bar, percent and details
    addLabel(items, wgt, { x = leftX, y = 0, font = FS.FONT_24, text = function() return wgt.txtMain end })
    addChargeBar(items, wgt, leftX, 44 *lvSCALE, leftW, 16 *lvSCALE)
    addLabel(items, wgt, { x = leftX, y = 60 *lvSCALE, font = FS.FONT_16, text = function() return wgt.txtPercentPad end })
    addLabel(items, wgt, { right = leftX + leftW, y = 66 *lvSCALE, font = FS.FONT_6, text = function() return wgt.txtSecondary end })
    if H > 95 *lvSCALE then
        addLabel(items, wgt, { right = leftX + leftW, y = 80 *lvSCALE, font = FS.FONT_6, text = function() return wgt.txtHistMin end })
    end
    if H > 118 *lvSCALE then
        addLabel(items, wgt, { x = leftX, y = 100 *lvSCALE, font = FS.FONT_6, text = function() return wgt.txtSpreadDv end })
    end

    -- right side: one mini battery per cell, built for the cell count (refresh rebuilds the layout when the count changes)
    local s = lvSCALE
    local n = wgt.cellCount > 0 and wgt.cellCount or 4
    local rowH = math.min(math.floor(H / n), 20 * s)
    local bodyH = math.max(rowH - s, 8 * s)
    for i = 1, n do
        addMiniBattery(items, wgt, i, cellX, (i - 1) * rowH, cellW, bodyH)
    end
    return items
end

-- zone size: 192x152 1/2
local function layoutLarge(wgt)
    local items = {}
    local s = lvSCALE
    local W = wgt.zone.w
    local H = wgt.zone.h
    local margin = 4 * s
    local right = W - margin

    -- top part, same as the medium layout: voltage, charge bar, percent and details
    addLabel(items, wgt, { x = margin, y = 0, font = FS.FONT_24, text = function() return wgt.txtMain end })
    addChargeBar(items, wgt, margin, 44 * s, W - 2 * margin, 16 * s)
    addLabel(items, wgt, { x = margin, y = 60 * s, font = FS.FONT_16, text = function() return wgt.txtPercentPad end })
    addLabel(items, wgt, { right = right, y = 64 * s, font = FS.FONT_6, text = function() return wgt.txtSecondary end })
    addLabel(items, wgt, { right = right, y = 78 * s, font = FS.FONT_6, text = function() return wgt.txtMinDv end })

    -- cells: mini batteries in two columns, filled row by row, built for the cell count
    -- the row height adapts to the room that is left (at most 20 px)
    local n = wgt.cellCount > 0 and wgt.cellCount or 4
    local top = 96 * s
    local colGap = 6 * s
    local colW = math.floor((W - 2 * margin - colGap) / 2)
    local rows = math.ceil(n / 2)
    local rowH = math.min(math.floor((H - top - 2 * s) / rows), 20 * s)
    local bodyH = math.max(rowH - s, 8 * s)
    for i = 1, n do
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)
        addMiniBattery(items, wgt, i, margin + col * (colW + colGap), top + row * rowH, colW, bodyH)
    end
    return items
end

-- rounded outline of a card
local function addCard(items, x, y, w, h)
    items[#items + 1] = { type = "rectangle", x = x, y = y, w = w, h = h, thickness = 1, rounded = 6 *lvSCALE, color = GREY }
end

-- zone size: 390x172 or 460x252 1/1 (also used when the widget runs full screen)
-- semicircle gauge layout
-- top left: gauge with a red / orange / green scale (the same bands as the charge bar), a needle, the pack percent in the middle and the weakest cell under it
-- top right: three stat rows (main voltage, lowest cell seen, cell spread). bottom: one mini battery per cell
-- the scale needs the lvgl arc item, the needle is a chain of small squares because a rectangle cannot be rotated
local function layoutXLarge(wgt)
    local items = {}
    local s = lvSCALE
    local W = wgt.zone.w
    local H = wgt.zone.h
    local m = 6 * s
    local gap = 10 * s
    local top = 4 * s
    local wide = W >= 440 * s
    -- cell count at build time, the layout is rebuilt when it changes
    local n = wgt.cellCount > 0 and wgt.cellCount or 4
    local capColor = WHITE
    local iconColor = getPercentColor(100)

    -- dark rounded card behind everything
    items[#items + 1] = { type = "rectangle", filled = true, rounded = 14 * s, x = 0, y = 0, w = W, h = H, color = lcd.RGB(0x1f, 0x1f, 0x1f) }

    -- bottom: one mini battery per cell
    local chipH = (wide and 30 or 26) * s
    local chipGap = 4 * s
    local chipW = math.floor((W - 2 * m - (n - 1) * chipGap) / n)
    local chipY = H - 4 * s - chipH
    -- the voltage text is placed for a 19 px body, center it in taller batteries
    local labelDy = math.max(math.floor((chipH - 19 * s) / 2), 0)
    for i = 1, n do
        addMiniBattery(items, wgt, i, m + (i - 1) * (chipW + chipGap), chipY, chipW, chipH, labelDy)
    end
    local upH = chipY - top - 4 * s

    -- top left: gauge
    local areaW = math.floor(W * 0.55)
    -- the tick marks stick out of the scale (18 px) and the percent titles are above them (up to 30 px), keep room for them on the sides and on the top
    local r = math.min(math.floor(areaW / 2) - 24 * s, upH - 60 * s)
    local th = math.max(math.floor(r * 0.18), 6 * s)
    local cx = m + math.floor(areaW / 2)
    local cy = top + 32 * s + r + math.floor(math.max(upH - (r + 60 * s), 0) / 2)
    local function round(v) return math.floor(v + 0.5) end

    -- scale: 0% is the left end (180 degrees), 100% the right end (the arc angles are 0..360 clockwise, 0 is at 3 o'clock)
    -- 24 small arcs with a smooth red, orange, yellow, green blend, the two outer ones have round ends
    -- x, y of an arc is its center, each arc is a little longer than its step so there are no gaps
    local steps = 24
    for k = 1, steps do
        local t = (k - 0.5) / steps
        local red, green
        if t < 0.5 then
            red, green = 0xdf, math.floor(0xdf * t * 2)
        else
            red, green = math.floor(0xdf * (1 - t) * 2), 0xdf
        end
        items[#items + 1] = {
            type = "arc",
            x = cx,
            y = cy,
            radius = r,
            thickness = th,
            startAngle = 180 + math.floor(180 * (k - 1) / steps),
            endAngle = math.min(180 + math.ceil(180 * k / steps) + 1, 359),
            color = lcd.RGB(red, green, 0),
            bgOpacity = 0,
            rounded = (k == 1 or k == steps),
        }
    end

    -- tick marks outside of the scale: every 5% a short one, every 25% a long one
    local tickColor = lcd.RGB(0xd8, 0xd8, 0xd8)
    for j = 0, 20 do
        local a = math.pi * (1 - j / 20)
        local r1 = r + 6 * s
        local r2 = r1 + ((j % 5 == 0) and 12 or 7) * s
        items[#items + 1] = {
            type = "line",
            thickness = s,
            color = tickColor,
            pts = { { round(cx + r1 * math.cos(a)), round(cy - r1 * math.sin(a)) }, { round(cx + r2 * math.cos(a)), round(cy - r2 * math.sin(a)) } },
        }
    end

    -- titles outside of the tick marks at 25%, 50% and 75%, each centered on its position
    for p = 25, 75, 25 do
        local a = math.pi * (1 - p / 100)
        local rt = r + 24 * s
        addLabel(items, wgt, {
            x = round(cx + rt * math.cos(a)) - 14 * s,
            cw = 28 * s,
            y = round(cy - rt * math.sin(a)) - 7 * s,
            font = FS.FONT_6,
            noBlink = true,
            color = tickColor,
            text = p .. "%",
        })
    end

    -- percent in the middle of the gauge, the needle is drawn over it
    addLabel(items, wgt, { x = cx - (r - th), cw = 2 * (r - th), y = cy - 54 * s, font = FS.FONT_24, text = function() return wgt.txtPercent end })

    -- needle: a white line with a dark outline (visible on every scale color) from a short tail behind the hub to the scale,
    -- the end point follows the pack percent, and a hub ring
    -- the points are calculated only when the percent changes, both lines share the cached table
    local needleLen = r - 2 * s
    local tailLen = 14 * s
    local lastPct = nil
    local lastPts = nil
    local function needlePts()
        local pct = math.min(math.max(wgt.cellPercent or 0, 0), 100)
        if pct ~= lastPct then
            local a = math.pi * (1 - pct / 100)
            local c, sn = math.cos(a), math.sin(a)
            lastPts = { { round(cx - tailLen * c), round(cy + tailLen * sn) }, { round(cx + needleLen * c), round(cy - needleLen * sn) } }
            lastPct = pct
        end
        return lastPts
    end
    items[#items + 1] = { type = "line", thickness = 5 * s, color = lcd.RGB(0x1f, 0x1f, 0x1f), pts = needlePts }
    items[#items + 1] = { type = "line", thickness = 3 * s, color = WHITE, pts = needlePts }
    items[#items + 1] = { type = "rectangle", filled = true, rounded = 6 * s, x = cx - 6 * s, y = cy - 6 * s, w = 12 * s, h = 12 * s, color = lcd.RGB(0x1f, 0x1f, 0x1f) }
    items[#items + 1] = { type = "rectangle", thickness = 2 * s, rounded = 6 * s, x = cx - 6 * s, y = cy - 6 * s, w = 12 * s, h = 12 * s, color = WHITE }

    -- current voltage under the hub
    addLabel(items, wgt, { x = cx - r, cw = 2 * r, y = cy + 10 * s, font = FS.FONT_12, text = function() return wgt.txtMain end })

    -- top right: stat rows, a round icon, a caption and the value, a divider between the rows
    local rx = m + areaW + gap
    local rw = W - rx - m
    local rowH = math.floor(upH / 3)
    local iconD = 28 * s
    local valFont = rowH >= 56 * s and FS.FONT_16 or FS.FONT_12
    local valH = (rowH >= 56 * s and 28 or 20) * s
    local rows = {
        { cap = function() return wgt.options.cbShowVoltage == 1 and "Lowest cell V" or "Pack Vtot" end, val = function() return wgt.txtMain end },
        { cap = "Lowest seen", val = function() return wgt.txtHistLowest end },
        { cap = "Cell spread (dV)", val = function() return wgt.txtSpread end },
    }
    for q = 1, 3 do
        local ry = top + (q - 1) * rowH
        local iy = ry + math.floor((rowH - iconD) / 2)
        local icx = rx + math.floor(iconD / 2)
        local icy = iy + math.floor(iconD / 2)
        items[#items + 1] = { type = "rectangle", filled = true, rounded = math.floor(iconD / 2), x = rx, y = iy, w = iconD, h = iconD, color = TRACK_COLOR }
        if q == 3 then
            -- two bars of different heights: the spread
            items[#items + 1] = { type = "rectangle", filled = true, x = icx - 6 * s, y = icy - 6 * s, w = 4 * s, h = 12 * s, color = iconColor }
            items[#items + 1] = { type = "rectangle", filled = true, x = icx + 2 * s, y = icy - s, w = 4 * s, h = 7 * s, color = iconColor }
        else
            -- battery outline with a nub, the second one is nearly empty
            items[#items + 1] = { type = "rectangle", thickness = 1, x = icx - 8 * s, y = icy - 4 * s, w = 14 * s, h = 9 * s, color = iconColor }
            items[#items + 1] = { type = "rectangle", filled = true, x = icx + 6 * s, y = icy - 2 * s, w = 2 * s, h = 5 * s, color = iconColor }
            items[#items + 1] = { type = "rectangle", filled = true, x = icx - 7 * s, y = icy - 3 * s, w = (q == 1 and 10 or 3) * s, h = 7 * s, color = iconColor }
        end
        local textY = ry + math.floor((rowH - (12 * s + valH)) / 2)
        addLabel(items, wgt, { x = rx + iconD + 8 * s, y = textY, font = FS.FONT_6, noBlink = true, color = capColor, text = rows[q].cap })
        addLabel(items, wgt, { x = rx + iconD + 8 * s, y = textY + 13 * s, font = valFont, text = rows[q].val })
        if q < 3 then
            items[#items + 1] = { type = "rectangle", filled = true, x = rx, y = ry + rowH - 1, w = rw, h = 1, color = TRACK_COLOR }
        end
    end
    return items
end

-- zone size: 400x418 1/2, gauge on top, the stat rows stacked below it, the cells in two columns, no 25/50/75 titles
local function layoutHalf(wgt)
    local items = {}
    local s = lvSCALE
    local W = wgt.zone.w
    local H = wgt.zone.h
    local m = 6 * s
    local top = 4 * s
    -- cell count at build time, the layout is rebuilt when it changes
    local n = wgt.cellCount > 0 and wgt.cellCount or 4
    local capColor = WHITE

    -- dark rounded card behind everything
    items[#items + 1] = { type = "rectangle", filled = true, rounded = 14 * s, x = 0, y = 0, w = W, h = H, color = lcd.RGB(0x1f, 0x1f, 0x1f) }

    -- bottom: one mini battery per cell
    local rowHc = 15 * s
    local colGap = 6 * s
    local colW = math.floor((W - 2 * m - colGap) / 2)
    local cellsH = math.ceil(n / 2) * rowHc
    local cellsY = H - 2 * s - cellsH
    for i = 1, n do
        addMiniBattery(items, wgt, i, m + ((i - 1) % 2) * (colW + colGap), cellsY + math.floor((i - 1) / 2) * rowHc, colW, rowHc - s)
    end
    -- screens smaller than the mk3 (800 px wide) show only the lowest seen row
    local allStats = LCD_W >= 800
    local statY = cellsY - 2 * s - (allStats and 42 or 18) * s
    local upH = statY - top

    -- gauge: room above for the ticks and the 25/50/75 titles (26 px) and below for the hub and the voltage (34 px)
    local r = math.min(math.max(upH - 60 * s, 14 * s), math.floor(W / 2) - 20 * s)
    local cy = top + 26 * s + r
    local th = math.max(math.floor(r * 0.18), 6 * s)
    local cx = math.floor(W / 2)
    local function round(v) return math.floor(v + 0.5) end

    -- scale: 0% is the left end (180 degrees), 100% the right end (the arc angles are 0..360 clockwise, 0 is at 3 o'clock)
    local steps = 24
    for k = 1, steps do
        local t = (k - 0.5) / steps
        local red, green
        if t < 0.5 then
            red, green = 0xdf, math.floor(0xdf * t * 2)
        else
            red, green = math.floor(0xdf * (1 - t) * 2), 0xdf
        end
        items[#items + 1] = {
            type = "arc",
            x = cx,
            y = cy,
            radius = r,
            thickness = th,
            startAngle = 180 + math.floor(180 * (k - 1) / steps),
            endAngle = math.min(180 + math.ceil(180 * k / steps) + 1, 359),
            color = lcd.RGB(red, green, 0),
            bgOpacity = 0,
            rounded = (k == 1 or k == steps),
        }
    end

    -- tick marks outside of the scale: every 5% a short one, every 25% a long one
    local tickColor = lcd.RGB(0xd8, 0xd8, 0xd8)
    for j = 0, 20 do
        local a = math.pi * (1 - j / 20)
        local r1 = r + 3 * s
        local r2 = r1 + ((j % 5 == 0) and 8 or 4) * s
        items[#items + 1] = {
            type = "line",
            thickness = s,
            color = tickColor,
            pts = { { round(cx + r1 * math.cos(a)), round(cy - r1 * math.sin(a)) }, { round(cx + r2 * math.cos(a)), round(cy - r2 * math.sin(a)) } },
        }
    end

    -- titles outside of the tick marks at 25%, 50% and 75%, each centered on its position
    for p = 25, 75, 25 do
        local a = math.pi * (1 - p / 100)
        local rt = r + 18 * s
        addLabel(items, wgt, {
            x = round(cx + rt * math.cos(a)) - 14 * s,
            cw = 28 * s,
            y = round(cy - rt * math.sin(a)) - 7 * s,
            font = FS.FONT_6,
            noBlink = true,
            color = tickColor,
            text = p .. "%",
        })
    end

    -- percent above the hub, the needle is drawn over it
    addLabel(items, wgt, {
        x = cx - (r - th), cw = 2 * (r - th),
        y = cy - math.floor(r * 0.55),
        font = FS.FONT_24,
        text = function() return wgt.txtPercent end,
    })

    -- needle points are calculated only when the percent changes, both lines share the cached table
    local needleLen = r - 2 * s
    local tailLen = 14 * s
    local lastPct = nil
    local lastPts = nil
    local function needlePts()
        local pct = math.min(math.max(wgt.cellPercent or 0, 0), 100)
        if pct ~= lastPct then
            local a = math.pi * (1 - pct / 100)
            local c, sn = math.cos(a), math.sin(a)
            lastPts = { { round(cx - tailLen * c), round(cy + tailLen * sn) }, { round(cx + needleLen * c), round(cy - needleLen * sn) } }
            lastPct = pct
        end
        return lastPts
    end
    items[#items + 1] = { type = "line", thickness = 5 * s, color = lcd.RGB(0x1f, 0x1f, 0x1f), pts = needlePts }
    items[#items + 1] = { type = "line", thickness = 3 * s, color = WHITE, pts = needlePts }
    items[#items + 1] = { type = "rectangle", filled = true, rounded = 6 * s, x = cx - 6 * s, y = cy - 6 * s, w = 12 * s, h = 12 * s, color = lcd.RGB(0x1f, 0x1f, 0x1f) }
    items[#items + 1] = { type = "rectangle", thickness = 2 * s, rounded = 6 * s, x = cx - 6 * s, y = cy - 6 * s, w = 12 * s, h = 12 * s, color = WHITE }

    -- current voltage under the hub
    addLabel(items, wgt, { x = cx - r, cw = 2 * r, y = cy + 8 * s, font = FS.FONT_12, text = function() return wgt.txtMain end })

    -- stat rows stacked below the gauge: caption on the left, value on the right
    local stats = {
        { cap = "Lowest seen", val = function() return wgt.txtHistLowest end },
    }
    if allStats then
        table.insert(stats, 1, { cap = function() return wgt.options.cbShowVoltage == 1 and "Lowest cell V" or "Pack Vtot" end, val = function() return wgt.txtMain end })
        table.insert(stats, { cap = "Cell spread (dV)", val = function() return wgt.txtSpread end })
    end
    for q = 1, #stats do
        local sy = statY + (q - 1) * 12 * s
        addLabel(items, wgt, { x = m, y = sy, font = FS.FONT_6, noBlink = true, color = capColor, text = stats[q].cap })
        addLabel(items, wgt, { right = W - m, y = sy, font = FS.FONT_6, text = stats[q].val })
    end
    return items
end

-- every dynamic field (function) is wrapped: an error inside it is logged once with its real message
-- (instead of disabling the whole widget) and the returned value is forced to the type the host expects
local DYN_FIELDS = { "text", "color", "visible", "pos", "size" }
local _dynReported = {}

local function reportOnce(key, fmt, ...)
    if not _dynReported[key] then
        _dynReported[key] = true
        m_log.error(fmt, ...)
    end
end

local function toInt(v)
    if type(v) ~= "number" or v ~= v then return 0 end
    return math.floor(v + 0.5)
end

-- the label of an item (type and index) is only built when something goes wrong, not for every wrapped field
local function labelOf(itemType, idx)
    return tostring(itemType) .. "#" .. idx
end

local function guardDynamic(field, fn, itemType, idx)
    return function()
        local ok, a, b = pcall(fn)
        if not ok then
            local label = labelOf(itemType, idx)
            reportOnce(field .. label, "dynamic %s (%s) failed: %s", field, label, tostring(a))
            a, b = nil, nil
        end

        if field == "visible" then
            return a and true or false
        elseif field == "text" then
            if type(a) ~= "string" then
                local label = labelOf(itemType, idx)
                reportOnce(field .. label, "dynamic text (%s) returned %s", label, type(a))
                return ""
            end
            return a
        elseif field == "color" then
            if type(a) ~= "number" then
                local label = labelOf(itemType, idx)
                reportOnce(field .. label, "dynamic color (%s) returned %s", label, type(a))
                return WHITE
            end
            return a
        else
            -- pos / size: two integers
            if type(a) ~= "number" or type(b) ~= "number" then
                local label = labelOf(itemType, idx)
                reportOnce(field .. label, "dynamic %s (%s) returned %s,%s", field, label, type(a), type(b))
            end
            return toInt(a), toInt(b)
        end
    end
end

local function guardItems(items)
    for idx = 1, #items do
        local item = items[idx]
        for f = 1, #DYN_FIELDS do
            local field = DYN_FIELDS[f]
            if type(item[field]) == "function" then
                item[field] = guardDynamic(field, item[field], item.type, idx)
            end
        end
    end
end

-- build the layout that fits the zone size (same breakpoints as the previous implementation)
local function buildLayout(wgt)
    local w = wgt.zone.w
    local h = wgt.zone.h

    -- remember what the layout was built for, refresh rebuilds it when this changes
    wgt.builtW = w
    wgt.builtH = h
    wgt.builtCellCount = wgt.cellCount

    local items = nil
    if w > 380 *lvSCALE and h > 165 *lvSCALE then
        items = layoutXLarge(wgt)
    elseif w > 180 *lvSCALE and h > 165 *lvSCALE then
        items = layoutHalf(wgt)
    elseif w > 180 *lvSCALE and h > 145 *lvSCALE then
        items = layoutLarge(wgt)
    elseif w > 170 *lvSCALE and h > 65 *lvSCALE then
        items = layoutMedium(wgt)
    elseif w > 150 *lvSCALE and h > 28 *lvSCALE then
        items = layoutSmall(wgt)
    elseif w > 65 *lvSCALE and h > 35 *lvSCALE then
        items = layoutTiny(wgt)
    end

    lvgl.clear()
    if items ~= nil then
        guardItems(items)
        log("layout built: zone %dx%d, %d items", wgt.zone.w, wgt.zone.h, #items)
        lvgl.build(items)
    end
end

---------------------------------------------------------------------------------------------------
-- widget interface
---------------------------------------------------------------------------------------------------

local function updateTextColor(wgt)
    if wgt.isDataAvailable then
        wgt.text_color = wgt.options.color
    else
        wgt.text_color = GREY
    end
end

local function update(wgt, options)
    if (wgt == nil) then return end

    wgt.options = options

    -- use default if user did not set, so widget is operational on "select widget"
    if wgt.options.sensor == 0 then
        wgt.options.sensor = "Cels"
    end

    updateTextColor(wgt)
    buildLayout(wgt)
end

local function create(zone, options)
    local wgt = {
        zone = zone,
        options = options,
        text_color = 0,

        telemResetCount = 0,
        telemResetLowestMinRSSI = 101,
        isDataAvailable = false,
        cellDataLive = { 0, 0, 0, 0, 0, 0, 0, 0 },
        cellDataLivePercent = { 0, 0, 0, 0, 0, 0, 0, 0 },
        cellDataHistoryLowest = { 5, 5, 5, 5, 5, 5, 5, 5 },
        cellDataHistoryLowestPercent = { 5, 5, 5, 5, 5, 5, 5, 5 },
        cellDataHistoryCellLowest = 5,
        cellColor = {},
        cellColorDim = {},
        txtCell = {},
        percentColor = 0,
        lowestCell = 1,
        blinkOn = true,
        cellMax = 0,
        cellMin = 0,
        cellAvg = 0,
        cellPercent = 0,
        cellCount = 0,
        cellSum = 0,
        mainValue = 0,
        secondaryValue = 0,
        periodic1 = tools.periodicInit(),
    }
    tools.periodicStart(wgt.periodic1, DATA_REFRESH_MILI)
    -- the layouts read the display texts from the first frame, fill them before any data arrives
    updateDisplayData(wgt)

    log("widget created: zone %dx%d", zone.w, zone.h)
    update(wgt, options)
    return wgt
end

-- this function allow recording of lowest cells when the widget is in background
-- (no lvgl call here, no layout exists off-screen)
local function background(wgt)
    if (wgt == nil) then return end

    -- the history lowest does not need more than about 10 updates per second
    local now = getTime()
    local last = wgt.lastBackgroundTime
    if last ~= nil and now >= last and now - last < BACKGROUND_INTERVAL then
        return
    end
    wgt.lastBackgroundTime = now

    tools.detectResetEvent(wgt, onTelemetryResetEvent)
    calculateBatteryData(wgt)
end

-- the layout is built in create/update; its dynamic fields read the data refreshed here
-- it is rebuilt only when the zone size changes (for example entering full screen),
-- or when the cell count changes (the medium and xlarge layouts draw one item group per cell)
local function refresh(wgt, event, touchState)
    if (wgt == nil) then return end

    -- tools.detectResetEvent(wgt, onTelemetryResetEvent)
    -- calculateBatteryData(wgt)
    background(wgt)
    updateTextColor(wgt)
    wgt.blinkOn = isBlinkOn(wgt)

    -- the medium and xlarge layouts are built for a cell count, the others rebuild once for nothing, which is cheap
    if wgt.zone.w ~= wgt.builtW or wgt.zone.h ~= wgt.builtH or wgt.cellCount ~= wgt.builtCellCount then
        log("rebuild layout: zone %dx%d, cells %d", wgt.zone.w, wgt.zone.h, wgt.cellCount)
        buildLayout(wgt)
    end
end

return { create = create, update = update, background = background, refresh = refresh }
