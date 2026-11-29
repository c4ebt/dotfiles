local util = require("helpers.util")
local settings = require("settings")

-- Left side
require("items.apple")
util.gap("gap.left", "left", settings.group_gap)
require("items.workspaces")

-- Around the notch: "q" = left of it, "e" = right of it
require("items.front_app")
require("items.media")

-- Right side (added right-to-left: first required = right-most)
require("items.clock")
util.gap("gap.right.1", "right", settings.group_gap)
require("items.battery")
require("items.volume")
require("items.wifi")
require("items.bluetooth")
util.pill("status", { "battery", "volume", "wifi", "bluetooth" })
util.gap("gap.right.2", "right", settings.group_gap)
require("items.slack")
