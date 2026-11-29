local colors = require("colors")
local icons = require("icons")
local util = require("helpers.util")

-- Replacement for the  menu, since the macOS menu bar is hidden.
local apple = sbar.add("item", "apple", {
  position = "left",
  icon = { string = icons.apple, color = colors.gold, font = { size = 17.0 }, padding_left = 6, padding_right = 6 },
  label = { drawing = false },
  popup = { align = "left", height = 6 },
})

local popup = util.popup(apple)

-- Row geometry: popup.height (6px) is the minimum cell height. Rows are 24px
-- highlights separated by 6px spacer cells, with EDGE_PAD spacers at the top
-- and bottom (see util popup.spacer). The row's outer padding keeps it off
-- the popup's border, and a fixed label width gives every row the same
-- highlight width.
local ROW_WIDTH = 200
local OUTER_PAD = 6
local ROW_HEIGHT = 24
local EDGE_PAD = 10

local spacer_count = 0
local function spacer(height)
  spacer_count = spacer_count + 1
  popup.spacer("apple.menu.spacer." .. spacer_count, { height = height, width = ROW_WIDTH, pad = OUTER_PAD })
end

-- Restart / shut down / log out go through loginwindow, which shows the usual
-- macOS confirmation dialog, so a misclick can't power off the machine.
local entries = {
  { "System Settings…", "open -a 'System Settings'" },
  { "Activity Monitor", "open -a 'Activity Monitor'" },
  { "Show macOS menu bar (15s)", "sketchybar --bar hidden=on; sleep 15; sketchybar --bar hidden=off" },
  { "Lock Screen", "pmset displaysleepnow" },
  { "Sleep", "pmset sleepnow" },
  { "Restart…", "osascript -e 'tell application \"loginwindow\" to «event aevtrrst»'" },
  { "Shut Down…", "osascript -e 'tell application \"loginwindow\" to «event aevtrsdn»'" },
  { "Log Out…", "osascript -e 'tell application \"loginwindow\" to «event aevtlogo»'" },
}

spacer(EDGE_PAD)
for i, entry in ipairs(entries) do
  if i > 1 then spacer(0) end
  local row = sbar.add("item", "apple.menu." .. i, {
    position = "popup.apple",
    icon = { drawing = false },
    label = { string = entry[1], width = ROW_WIDTH, padding_left = 12, padding_right = 12 },
    padding_left = OUTER_PAD,
    padding_right = OUTER_PAD,
    background = { color = colors.transparent, height = ROW_HEIGHT, corner_radius = 6 },
  })
  popup.track(row, { highlight = colors.hover })
  row:subscribe("mouse.clicked", function()
    popup.close()
    sbar.exec(entry[2])
  end)
end
spacer(EDGE_PAD)

apple:subscribe("mouse.clicked", function() popup.toggle() end)
