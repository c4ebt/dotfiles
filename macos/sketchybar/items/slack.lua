local colors = require("colors")
local icons = require("icons")
local util = require("helpers.util")

-- Reads Slack's Dock badge locally (no API/token): "" = nothing,
-- "•" = unread in channels, a number = mentions/DMs.
local slack = sbar.add("item", "slack", {
  position = "right",
  drawing = false,
  update_freq = 10,
  icon = { string = icons.slack, font = { size = 16.0 } },
  label = { font = { style = "Bold" } },
  updates = true,
})

local function update()
  sbar.exec("lsappinfo info -only StatusLabel Slack", function(out)
    out = tostring(out or "")
    if not out:find("StatusLabel") then
      -- Slack isn't running.
      slack:set({ drawing = false })
      return
    end
    local badge = util.trim(out:match('"label"="(.-)"') or "")
    local mentions = badge:match("^%d+$") ~= nil
    slack:set({
      drawing = true,
      icon = { color = mentions and colors.rust or (badge ~= "" and colors.ochre or colors.sage) },
      label = {
        drawing = badge ~= "",
        string = mentions and badge or "•",
        color = mentions and colors.rust or colors.ochre,
      },
    })
  end)
end

slack:subscribe({ "routine", "system_woke", "front_app_switched" }, update)
slack:subscribe("mouse.clicked", function() sbar.exec("open -a Slack") end)

update()
