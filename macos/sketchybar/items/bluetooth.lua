local colors = require("colors")
local icons = require("icons")
local util = require("helpers.util")

-- NOTE: blueutil only works if sketchybar has Bluetooth access:
-- System Settings → Privacy & Security → Bluetooth → add sketchybar.

local MAX_DEVICES = 8

local bluetooth = sbar.add("item", "bluetooth", {
  position = "right",
  icon = { font = { size = 16.0 } },
  label = { drawing = false },
  update_freq = 30,
  popup = { align = "right", height = 6 },
  updates = true,
})

local state = { on = false, devices = {} }
local update -- forward declaration

local popup = util.popup(bluetooth, { on_open = function() update() end })

-- Rows share one width so their hover highlights line up; widths include
-- the text paddings. The outer padding keeps highlights off the popup border.
-- popup.height (6px) is the minimum cell height: rows are 24px, separated by
-- 6px spacers, with EDGE_PAD spacers at the top and bottom.
local ROW_WIDTH = 240
local EDGE_PAD = 10
local POWER_ICON_WIDTH = 34
local ROW_BG = { color = colors.transparent, height = 24, corner_radius = 6 }

local function row(name, props)
  props.padding_left = 6
  props.padding_right = 6
  props.background = ROW_BG
  local item = sbar.add("item", "bluetooth." .. name, props)
  popup.track(item, { highlight = colors.hover })
  return item
end

local function spacer(name, opts)
  opts = opts or {}
  opts.width, opts.pad = ROW_WIDTH, 6
  return popup.spacer("bluetooth.spacer." .. name, opts)
end

local base_label = { width = ROW_WIDTH, max_chars = 32, padding_left = 12, padding_right = 12 }

-- Fixed rows created once and only relabelled.
spacer("top", { height = EDGE_PAD })
local power_row = row("power", {
  position = "popup.bluetooth",
  icon = { width = POWER_ICON_WIDTH, padding_left = 12, font = { size = 15.0 } },
  label = { width = ROW_WIDTH - POWER_ICON_WIDTH, padding_left = 6, padding_right = 12, font = { style = "Bold" } },
})

local device_rows = {}
local device_gaps = {}
for i = 1, MAX_DEVICES do
  device_gaps[i] = spacer("device." .. i, { drawing = false })
  device_rows[i] = row("device." .. i, {
    position = "popup.bluetooth",
    drawing = false,
    icon = { drawing = false },
    label = base_label,
  })
end

spacer("settings")
local settings_row = row("settings", {
  position = "popup.bluetooth",
  icon = { drawing = false },
  label = { string = "Bluetooth Settings…", color = colors.sage, width = ROW_WIDTH, padding_left = 12, padding_right = 12 },
})
spacer("bottom", { height = EDGE_PAD })

local function render()
  local connected = 0
  for _, d in ipairs(state.devices) do if d.connected then connected = connected + 1 end end

  local icon, color = icons.bluetooth.off, colors.sage
  if state.on and connected > 0 then icon, color = icons.bluetooth.connected, colors.jade_bright
  elseif state.on then icon, color = icons.bluetooth.on, colors.ochre
  end
  bluetooth:set({
    icon = { string = icon, color = color },
    label = { drawing = connected > 0, string = tostring(connected) },
  })

  power_row:set({
    icon = { string = state.on and icons.bluetooth.on or icons.bluetooth.off, color = state.on and colors.ochre or colors.sage },
    label = { string = state.on and "Bluetooth: On" or "Bluetooth: Off", color = colors.cream },
  })

  for i = 1, MAX_DEVICES do
    local d = state.on and state.devices[i] or nil
    device_gaps[i]:set({ drawing = d ~= nil })
    device_rows[i]:set({
      drawing = d ~= nil,
      label = {
        string = d and ((d.connected and "● " or "○ ") .. d.name) or "",
        color = d and d.connected and colors.gold or colors.cream,
      },
    })
  end
end

update = function()
  sbar.exec("blueutil -p 2>/dev/null", function(power)
    state.on = tonumber(util.trim(power)) == 1
    if not state.on then
      state.devices = {}
      render()
      return
    end
    -- JSON output is decoded into a Lua table by sbar.exec.
    sbar.exec("blueutil --paired --format json 2>/dev/null", function(list)
      state.devices = {}
      if type(list) == "table" then
        for _, d in ipairs(list) do
          if d.name and d.address then
            table.insert(state.devices, { name = d.name, address = d.address, connected = d.connected == true })
          end
        end
        table.sort(state.devices, function(a, b)
          if a.connected ~= b.connected then return a.connected end
          return a.name < b.name
        end)
      end
      render()
    end)
  end)
end

-- Refresh a few times after a change: connecting takes a couple of seconds.
local function refresh_soon()
  update()
  sbar.delay(2, update)
  sbar.delay(5, update)
end

power_row:subscribe("mouse.clicked", function()
  sbar.exec("blueutil -p toggle", refresh_soon)
end)

for i = 1, MAX_DEVICES do
  device_rows[i]:subscribe("mouse.clicked", function()
    local d = state.devices[i]
    if not d then return end
    device_rows[i]:set({ label = { string = (d.connected and "Disconnecting " or "Connecting ") .. d.name .. "…" } })
    sbar.exec("blueutil --" .. (d.connected and "disconnect" or "connect") .. " " .. d.address, refresh_soon)
  end)
end

settings_row:subscribe("mouse.clicked", function()
  popup.close()
  sbar.exec("open 'x-apple.systempreferences:com.apple.BluetoothSettings'")
end)

-- Left click: device menu. Right click: toggle power.
bluetooth:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("blueutil -p toggle", refresh_soon)
  else
    popup.toggle()
  end
end)
bluetooth:subscribe({ "routine", "system_woke" }, update)

update()
