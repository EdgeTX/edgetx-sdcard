local app_name = "BattCheck"

local options = {
    {"sensor",          SOURCE,     {"Cels","Bat1", "Bat2","RxBt"} },
    { "color"       , COLOR , YELLOW },
    { "cbShowVoltage", CHOICE, 1     , {"Single Cell (average)", "Total Voltage"} }, -- same as the BattAnalog widget, 1=main value is a single cell (lowest), 2=total voltage
    { "batt_type"   , CHOICE, 1      , {"LiPo", "LiPo-HV (high voltage)", "Li-Ion", "LifePO4"} }, -- same as the BattAnalog widget
}

-- readable labels for the options screen (the option names, and so the saved values, are unchanged)
local function translate(name)
    local translations = {
        sensor = "Cells Sensor",
        color = "Text Color",
        cbShowVoltage = "Show Voltage as:",
        batt_type = "Battery Type",
    }
    return translations[name]
end

-- supported firmware: 2.12.2 and above (the lvgl widget api is used)
local MIN_FW_VERSION = 2012002

local function isSupportedFirmware()
    local ok, ver, radio, maj, minor, rev = pcall(getVersion)
    if not ok or type(maj) ~= "number" or type(minor) ~= "number" or type(rev) ~= "number" then
        return false
    end
    return (maj * 1000000 + minor * 1000 + rev) >= MIN_FW_VERSION
end

-- used on unsupported firmware instead of app.lua: no battery logic, only an "unsupported" message
local unsupportedTool = {
    create = function(zone, options)
        local wgt = { zone = zone, options = options }
        if lvgl ~= nil and lvgl.build ~= nil then
            lvgl.clear()
            lvgl.build({ { type = "label", x = 2, y = 2, font = 0, color = RED, text = "unsupported\nneeds 2.12.2+" } })
        end
        return wgt
    end,
    update = function(wgt, options) wgt.options = options end,
    background = function(wgt) end,
    refresh = function(wgt)
        -- only reached on firmware without lvgl: plain text is the only way to show the message
        if lvgl == nil or lvgl.build == nil then
            lcd.drawText(wgt.zone.x + 2, wgt.zone.y + 2, "unsupported (needs 2.12.2+)", SMLSIZE + RED)
        end
    end,
}

local function create(zone, options)
    local tool = unsupportedTool
    if isSupportedFirmware() then
        tool = assert(loadScript("/WIDGETS/" .. app_name .. "/app.lua", "btd"))()
    end
    local wgt = tool.create(zone, options)
    wgt._tool = tool
    return wgt
end
local function update(wgt, options) return wgt._tool.update(wgt, options) end
local function background(wgt)      return wgt._tool.background(wgt)      end
local function refresh(wgt)         return wgt._tool.refresh(wgt)         end

return {name=app_name, options=options, translate=translate, create=create, update=update, refresh=refresh, background=background, useLvgl=true}
