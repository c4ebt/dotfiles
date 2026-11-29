local colors = require("colors")
local icons = require("icons")
local util = require("helpers.util")

local wifi = sbar.add("item", "wifi", {
  position = "right",
  icon = { font = { size = 16.0 } },
  label = { max_chars = 20 },
  update_freq = 60,
  updates = true,
})

-- Requires `sudo ipconfig setverbose 1` (done once) or macOS returns "<redacted>".
local cmd = "ipconfig getsummary en0 | awk -F ' SSID : ' '/ SSID : / {print $2}'"

local function update()
  sbar.exec(cmd, function(out)
    local ssid = util.trim(out)
    local connected = ssid ~= ""
    if ssid == "<redacted>" then ssid = "Connected" end
    wifi:set({
      icon = { string = connected and icons.wifi.on or icons.wifi.off, color = connected and colors.ochre or colors.sage },
      label = { string = connected and ssid or "Disconnected", color = connected and colors.cream or colors.sage },
    })
  end)
end

wifi:subscribe({ "wifi_change", "routine", "system_woke" }, update)
wifi:subscribe("mouse.clicked", function()
  sbar.exec("open 'x-apple.systempreferences:com.apple.wifi-settings-extension'")
end)

update()
