local colors = require("colors")
local settings = require("settings")
local app_icons = require("helpers.app_icons")

local front_app = sbar.add("item", "front_app", {
  position = "q", -- left of the notch (center on displays without one)
  icon = {
    font = { family = settings.app_font, style = "Regular", size = 15.0 },
    color = colors.ochre,
    padding_left = 10,
  },
  label = {
    font = { family = settings.font, style = "Bold", size = 12.0 },
    color = colors.cream,
    padding_right = 10,
  },
  background = { color = colors.jade, border_color = colors.jade_mid, border_width = 1, height = 26, corner_radius = 9 },
  updates = true,
})

front_app:subscribe("front_app_switched", function(env)
  front_app:set({
    icon = { string = app_icons[env.INFO] or app_icons["Default"] },
    label = { string = env.INFO },
  })
end)

-- Click: show all windows of the app (Mission Control app exposé).
front_app:subscribe("mouse.clicked", function()
  sbar.exec("open -a 'Mission Control' --args 2")
end)
