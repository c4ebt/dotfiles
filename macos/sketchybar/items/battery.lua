local colors = require("colors")
local icons = require("icons")
local util = require("helpers.util")

local battery = sbar.add("item", "battery", {
  position = "right",
  update_freq = 120,
  icon = { font = { size = 16.0 } },
  label = { drawing = true },
  popup = { align = "right", height = 6 },
  updates = true,
})

-- popup.height (6px) is the minimum cell height; the row is 24px with
-- EDGE_PAD spacers above and below. Fixed width so the spacers span the row.
local ROW_WIDTH = 200
local EDGE_PAD = 10
local popup = util.popup(battery)

popup.spacer("battery.spacer.top", { height = EDGE_PAD, width = ROW_WIDTH, pad = 6 })
local remaining = sbar.add("item", "battery.remaining", {
  position = "popup.battery",
  icon = { drawing = false },
  label = { string = "…", width = ROW_WIDTH, padding_left = 10, padding_right = 10 },
  padding_left = 6,
  padding_right = 6,
  background = { drawing = true, color = colors.transparent, height = 24 },
})
popup.spacer("battery.spacer.bottom", { height = EDGE_PAD, width = ROW_WIDTH, pad = 6 })
popup.track(remaining)

local function update()
  sbar.exec("pmset -g batt", function(info)
    local pct = tonumber(info:match("(%d+)%%")) or 0
    local charging = info:find("AC Power") ~= nil
    local icon, color = icons.battery._0, colors.red

    if charging then
      icon, color = icons.battery.charging, colors.jade_bright
    elseif pct > 80 then icon, color = icons.battery._100, colors.ochre
    elseif pct > 60 then icon, color = icons.battery._70, colors.ochre
    elseif pct > 35 then icon, color = icons.battery._50, colors.gold
    elseif pct > 15 then icon, color = icons.battery._20, colors.rust
    end

    local time = info:match("(%d+:%d+) remaining")
    battery:set({
      icon = { string = icon, color = color },
      label = { string = pct .. "%" },
    })
    remaining:set({
      label = { string = charging and ("Charging" .. (time and (" · full in " .. time) or ""))
        or (time and (time .. " remaining") or "Calculating…") },
    })
  end)
end

battery:subscribe({ "routine", "power_source_change", "system_woke" }, update)
battery:subscribe("mouse.clicked", function() popup.toggle() end)

update()
