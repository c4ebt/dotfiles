local colors = require("colors")
local settings = require("settings")

sbar.bar({
  position = "top",
  height = settings.height,
  notch_display_height = settings.notch_height,
  notch_width = settings.notch_width,
  color = colors.bar.bg,
  border_color = colors.bar.border,
  border_width = 0,
  blur_radius = 30,
  padding_left = 8,
  padding_right = 8,
  -- "on" draws above everything, including the auto-hidden macOS menu bar,
  -- so hovering the top edge no longer reveals it over our bar.
  topmost = "on",
  sticky = true,
  shadow = false,
})

