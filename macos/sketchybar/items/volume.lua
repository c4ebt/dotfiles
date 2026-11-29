local colors = require("colors")
local icons = require("icons")
local util = require("helpers.util")

local MAX_DEVICES = 8

local volume = sbar.add("item", "volume", {
  position = "right",
  icon = { color = colors.ochre, font = { size = 16.0 } },
  label = { string = "…" },
  popup = { align = "right", height = 6 },
  updates = true,
})

local function render(v)
  local icon = icons.volume.off
  if v > 60 then icon = icons.volume.high
  elseif v > 30 then icon = icons.volume.medium
  elseif v > 0 then icon = icons.volume.low
  end
  volume:set({
    icon = { string = icon, color = v == 0 and colors.sage or colors.ochre },
    label = { string = v .. "%" },
  })
end

-- Read the real level (and mute state) instead of trusting the event payload.
local function update()
  sbar.exec("osascript -e 'set s to get volume settings' -e 'if output muted of s then return 0' -e 'return output volume of s'", function(out)
    render(tonumber(util.trim(out)) or 0)
  end)
end

volume:subscribe({ "volume_change", "system_woke" }, update)
update()

-- Popup: fixed rows for output devices; click one to switch to it.
local devices = {}
local rows = {}
local popup = util.popup(volume)

-- Same row style as the bluetooth menu: one width so hover highlights line
-- up (width includes text paddings), outer padding off the popup border,
-- 6px spacers between rows and EDGE_PAD spacers at the top and bottom.
local ROW_WIDTH = 240
local EDGE_PAD = 10
local gaps = {}

popup.spacer("volume.spacer.top", { height = EDGE_PAD, width = ROW_WIDTH, pad = 6 })
for i = 1, MAX_DEVICES do
  if i > 1 then gaps[i] = popup.spacer("volume.spacer." .. i, { width = ROW_WIDTH, pad = 6, drawing = false }) end
  rows[i] = sbar.add("item", "volume.device." .. i, {
    position = "popup.volume",
    drawing = false,
    icon = { drawing = false },
    label = { width = ROW_WIDTH, max_chars = 32, padding_left = 10, padding_right = 10 },
    padding_left = 6,
    padding_right = 6,
    background = { color = colors.transparent, height = 24, corner_radius = 6 },
  })
  popup.track(rows[i], { highlight = colors.hover })
  rows[i]:subscribe("mouse.clicked", function()
    local device = devices[i]
    if device then
      sbar.exec("SwitchAudioSource -t output -s '" .. device:gsub("'", "'\\''") .. "'")
      popup.close()
    end
  end)
end
popup.spacer("volume.spacer.bottom", { height = EDGE_PAD, width = ROW_WIDTH, pad = 6 })

local function load_devices()
  sbar.exec("SwitchAudioSource -c -t output; echo '|'; SwitchAudioSource -a -t output", function(out)
    local current, all = tostring(out or ""):match("^(.-)|(.*)$")
    current = util.trim(current)
    devices = {}
    for d in (all or ""):gmatch("[^\r\n]+") do table.insert(devices, util.trim(d)) end
    for i = 1, MAX_DEVICES do
      local d = devices[i]
      if gaps[i] then gaps[i]:set({ drawing = d ~= nil }) end
      rows[i]:set({
        drawing = d ~= nil,
        label = { string = d and ((d == current and "● " or "   ") .. d) or "", color = d == current and colors.gold or colors.cream },
      })
    end
  end)
end

volume:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open 'x-apple.systempreferences:com.apple.Sound-Settings.extension'")
    return
  end
  if not popup.is_open() then load_devices() end
  popup.toggle()
end)

-- Scroll over the item to change volume (ctrl = fine steps).
volume:subscribe("mouse.scrolled", function(env)
  local delta = tonumber(env.INFO.delta) or 0
  if env.INFO.modifier ~= "ctrl" then delta = delta * 5 end
  sbar.exec("osascript -e 'set volume output volume (output volume of (get volume settings) + " .. delta .. ")'")
end)
