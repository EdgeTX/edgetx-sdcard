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


-- Widget to show two telemetry Values one above the other.
--   intended mainly for the top bar

]]


-- Author : Offer Shmuely
-- Date: 2025
local app_name = "MicroValues"
local app_ver = "1.5"


-- imports
local LibLogClass = loadScript("/WIDGETS/" .. app_name .. "/lib_log.lua", "btd")
local LibWidgetToolsClass = loadScript("/WIDGETS/" .. app_name .. "/lib_widget_tools.lua", "btd")

local m_log = LibLogClass(app_name, "/WIDGETS/" .. app_name)

-- better font names
local FS={FONT_38=XXLSIZE,FONT_16=DBLSIZE,FONT_12=MIDSIZE,FONT_8=0,FONT_6=SMLSIZE}
local FONT_LIST = {FS.FONT_6,FS.FONT_8,FS.FONT_12,FS.FONT_16,FS.FONT_38}

--------------------------------------------------------------
local function log(...)
    m_log.info(...)
end

--------------------------------------------------------------
local function prettyPrintNone(val, precession)
    -- log("prettyPrintNone - val:%s, precession:%s", val or "NA", precession or "NA")
    if val == nil then
        return "N/A (nil)"
    end
    if type(val) == "table" then
        return "N/A (table)"
    end

    if precession == 0 then
        return string.format("%2.0f", val)
    elseif precession == 1 then
        return string.format("%2.1f", val)
    elseif precession == 2 then
        return string.format("%2.2f", val)
    elseif precession == 3 then
        return string.format("%2.3f", val)
    --elseif precession == -1 then
    --    return string.format("%2.5f", val)
    end

    --return string.format("%2.3f ?prec?", val)
    return string.format("%2.0f", val)
end

-------------------------------------------------------------------------------
local function build_ui(wgt)
    local ts_w, ts_h, ts_voffset = wgt.tools.lcdSizeTextFixed("xxxx", wgt.fontSizeVal)
    local y1 = 4
    local y2 = y1 + ts_h + 5 + 0.2*ts_h
    local dx = 5

    log("build_ui wgt.options.fontSizeKeyIdx: %s", wgt.options.fontSizeKeyIdx)
    log("build_ui wgt.fontSizeVal: %s", wgt.fontSizeVal)

    lvgl.clear()
    lvgl.build({
        { type="label", x=dx, y=y1+ts_voffset,                    font=wgt.fontSizeKey, color=function() return wgt.textColorCurrent end, text=function() return wgt.source_name1 or "--" end },
        { type="label", x=dx+wgt.source_name1_w, y=y1+ts_voffset, font=wgt.fontSizeVal, color=function() return wgt.textColorCurrent end, text=function() return wgt.val_1_txt or "--" end },
        -- { type="rectangle", x=dx, y=0, w=220, h=ts_h, color=RED},
        { type="label", x=dx, y=y2+ts_voffset,                    font=wgt.fontSizeKey, color=function() return wgt.textColorCurrent end, text=function() return wgt.source_name2 or "--" end },
        { type="label", x=dx+wgt.source_name2_w, y=y2+ts_voffset, font=wgt.fontSizeVal, color=function() return wgt.textColorCurrent end, text=function() return wgt.val_2_txt or "--" end },
        -- { type="rectangle", x=dx, y=y2, w=220, h=ts_h, color=RED},
    })
end

local function update(wgt, options)
    if (wgt == nil) then return end
    wgt.options = options
    wgt.fontSizeVal = FONT_LIST[wgt.options.fontSizeValIdx] or FS.FONT_16
    wgt.fontSizeKey = FONT_LIST[wgt.options.fontSizeKeyIdx] or FS.FONT_8

    wgt.fieldinfo1 = nil
    wgt.fieldinfo2 = nil
    wgt.source_name1 = nil
    wgt.source_name2 = nil
    wgt.unit1 = ""
    wgt.unit2 = ""
    wgt.precession1 = -1
    wgt.precession2 = -1

    wgt.last_value_1 = 0
    wgt.last_value_2 = 0
    wgt.tools = LibWidgetToolsClass(m_log, app_name)

    wgt.source_name1 = wgt.tools.getSourceNameCleaned(wgt.options.source_1)
    if (wgt.source_name1 == nil) then
        wgt.source_name1 = "N/A"
    end
    wgt.source_name2 = wgt.tools.getSourceNameCleaned(wgt.options.source_2)
    if (wgt.source_name2 == nil) then
        wgt.source_name2 = "N/A"
    end
    wgt.source_name1_w = wgt.tools.lcdSizeTextFixed(wgt.source_name1, wgt.fontSizeKey)
    wgt.source_name2_w = wgt.tools.lcdSizeTextFixed(wgt.source_name2, wgt.fontSizeKey)

    wgt.textColorCurrent = wgt.options.textColor

    wgt.isTypeSensor1 = false
    wgt.isTypeSensor2 = false

    wgt.fieldinfo1 = wgt.tools.getSensorInfoByName(wgt.source_name1)
    -- wgt.fieldinfo1 = getFieldInfo(wgt.options.source_1)
    if (wgt.fieldinfo1 == nil) then
        log("getFieldInfo(%s)==nil", wgt.options.source_1)
    else
        local base_source_name = wgt.source_name1
        log("getFieldInfo    base_source_id: %s", wgt.options.source_1)
        log("getFieldInfo    base_source_name: %s", base_source_name)
        log("getFieldInfo    #base_source_name: %d", #base_source_name)
        local last_char = string.sub(base_source_name, #base_source_name,#base_source_name)
        log("getFieldInfo    last_char: %s", last_char)
        if last_char=="-" or last_char=="+" then
            base_source_name = string.sub(base_source_name, 1, #base_source_name - 1)
            log("getFieldInfo  fixed  base_source_name: %s", base_source_name)
        end

        -- wgt.unit = wgt.tools.unitIdToString(wgt.fieldinfo.unit)
        -- wgt.precession = wgt.tools.getSensorPrecession(base_source_name)
        wgt.unit1 = wgt.fieldinfo1.unit
        wgt.precession1 = wgt.fieldinfo1.prec

    end

    wgt.fieldinfo2 = wgt.tools.getSensorInfoByName(wgt.source_name2)
    -- wgt.fieldinfo2 = getFieldInfo(wgt.options.source_1)
    if (wgt.fieldinfo2 == nil) then
        log("getFieldInfo(%s)==nil", wgt.options.source_2)
    else
        local base_source_name = wgt.source_name2
        log("getFieldInfo    base_source_id: %s", wgt.options.source_2)
        log("getFieldInfo    base_source_name: %s", base_source_name)
        log("getFieldInfo    #base_source_name: %d", #base_source_name)
        local last_char = string.sub(base_source_name, #base_source_name,#base_source_name)
        log("getFieldInfo    last_char: %s", last_char)
        if last_char=="-" or last_char=="+" then
            base_source_name = string.sub(base_source_name, 1, #base_source_name - 1)
            log("getFieldInfo  fixed  base_source_name: %s", base_source_name)
        end

        -- wgt.unit = wgt.tools.unitIdToString(wgt.fieldinfo2.unit)
        -- wgt.precession = wgt.tools.getSensorPrecession(base_source_name)
        wgt.unit2 = wgt.fieldinfo2.unit
        wgt.precession2 = wgt.fieldinfo2.prec
    end

    wgt.isTypeSensor1 = wgt.tools.isSensorExist(wgt.source_name1)
    wgt.isTypeSensor2 = wgt.tools.isSensorExist(wgt.source_name2)
    build_ui(wgt)
end

local function create(zone, options)
    local wgt = {
        zone = zone,
        options = options,
    }
    update(wgt, options)
    return wgt
end


local function calcWidgetValues(wgt)
    -- sensor values are frozen while telemetry is lost; other sources (switches, gvars...) stay live
    local isTelemetryLost = wgt.tools.isTelemetryAvailable() == false

    if not (wgt.isTypeSensor1 and isTelemetryLost) then
        wgt.last_value_1 = getValue(wgt.options.source_1)
    end
    if not (wgt.isTypeSensor2 and isTelemetryLost) then
        wgt.last_value_2 = getValue(wgt.options.source_2)
    end
end

local function calcTextColor(wgt)
    if wgt.tools.isTelemetryAvailable() == true then
        wgt.textColorCurrent = wgt.options.textColor or wgt.options.inactiveColor
    else
        wgt.textColorCurrent = wgt.options.inactiveColor
    end
end

local function background(wgt)
    if (wgt == nil) then return end

    -- log("calcColor isTelemetryAvailable: %s", wgt.tools.isTelemetryAvailable())

    calcTextColor(wgt)
    calcWidgetValues(wgt)
end

local function refresh(wgt, event, touchState)
    if (wgt == nil) then return end
    if (wgt.options == nil) then return end

    background(wgt)

    local str_v1 = prettyPrintNone(wgt.last_value_1, wgt.precession1)
    local str_v2 = prettyPrintNone(wgt.last_value_2, wgt.precession2)

    -- wgt.val_1_txt = string.format("%s: %s%s", wgt.source_name1, str_v1, wgt.unit1)
    -- wgt.val_2_txt = string.format("%s: %s%s", wgt.source_name2, str_v2, wgt.unit2)
    wgt.val_1_txt = string.format("%s%s", str_v1, wgt.unit1)
    wgt.val_2_txt = string.format("%s%s", str_v2, wgt.unit2)
end

return { create=create, update=update, background=background, refresh=refresh }
