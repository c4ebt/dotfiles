local colors = require("colors")
local settings = require("settings")

sbar.default({
  updates = "when_shown",
  icon = {
    font = { family = settings.icon_font, style = "Regular", size = 15.0 },
    color = colors.ochre,
    padding_left = settings.padding,
    padding_right = settings.padding,
  },
  label = {
    font = { family = settings.font, style = "Semibold", size = 12.5 },
    color = colors.cream,
    padding_left = settings.padding,
    padding_right = settings.padding,
  },
  background = { height = 24, corner_radius = 8 },
  popup = {
    height = 26, -- row height inside popups (defaults to the bar height otherwise)
    background = {
      color = colors.popup.bg,
      border_color = colors.popup.border,
      border_width = 1,
      corner_radius = 10,
    },
    blur_radius = 30,
  },
  padding_left = 3,
  padding_right = 3,
})
