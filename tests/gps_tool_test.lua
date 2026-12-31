-- Run from the repository root with Lua 5.3 or newer.
local path = "optional/gps/SCRIPTS/TOOLS/EdgeTX GPS.lua"
local function noop() end
EVT_VIRTUAL_NEXT_PAGE, EVT_VIRTUAL_EXIT, EVT_VIRTUAL_ENTER = 1, 2, 3
SMLSIZE, INVERS, MIDSIZE, TINSIZE, CUSTOM_COLOR = 0, 1, 2, 3, 4
function getTime() return 100 end
for _, width in ipairs({128, 212, 320, 480, 800}) do
  LCD_W, LCD_H = width, width < 320 and 64 or (width == 320 and 240 or 320)
  for _, enabled in ipairs({false, true}) do
    local lines = {}
    lcd = {clear=noop, drawText=function(_, _, s) lines[#lines+1] = s end,
           drawRectangle=noop, drawFilledRectangle=noop, drawLine=noop, drawPoint=noop,
           drawCircle=noop, drawFilledCircle=noop, setColor=noop}
    if width >= 320 then
      lcd.RGB = function(c) return c end
      lcd.sizeText = function(s) return #s*5, 10 end
    end
    getTxGPS, getTxGPSSatellites, getTxGPSConfig, setTxGPSConfig = nil, nil, nil, nil
    if enabled then
      getTxGPS = function() return {fix=true, fresh=false, lat=42, lon=42,
        packets=99, errors=1, protocol="UBX", numsat=3} end
      getTxGPSSatellites = function() return {fresh=true, sequence=1, ageMs=0,
        reported=1, used=0, maxCn0=34, satellites={{gnssId=0, svId=1, cn0=34,
        elevation=15, azimuth=180, used=false, quality=3}}} end
      getTxGPSConfig = function() return {connected=true, fresh=false, minRate=1, maxRate=10} end
    end
    local tool = dofile(path)
    assert(tool.run(0)==0)
    for i=1,3 do assert(tool.run(EVT_VIRTUAL_NEXT_PAGE)==0) end
    local output = table.concat(lines, " ")
    assert(not output:find("42.000000"))
    assert(output:find(enabled and "99 RX" or "unavailable"), output)
    assert(tool.run(EVT_VIRTUAL_EXIT)==1)
  end
end
print("GPS tool tests passed")
