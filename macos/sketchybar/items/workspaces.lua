local colors = require("colors")
local settings = require("settings")
local app_icons = require("helpers.app_icons")
local util = require("helpers.util")

-- Custom events fired from ~/.aerospace.toml hooks.
sbar.add("event", "aerospace_workspace_change")
sbar.add("event", "aerospace_focus_change")
sbar.add("event", "aerospace_mode_change")

local workspaces = {}
local order = {}
local focused_ws = nil
local hovered_ws = nil

-- Background for a workspace button given its focus/hover state.
local function space_bg(ws)
  local focused, hovered = ws == focused_ws, ws == hovered_ws
  if focused then
    return { color = hovered and colors.gold or colors.ochre, border_color = colors.gold }
  end
  return { color = hovered and colors.jade_mid or colors.jade, border_color = colors.jade_mid }
end

local function icon_for(app)
  return app_icons[app] or app_icons["Default"] or ":default:"
end

-- Match keyboard order: 1..9, then 0, then lettered workspaces.
local function rank(ws)
  local n = tonumber(ws)
  if n then return n == 0 and 10 or n end
  return 100 + ws:byte()
end

local function add_space(ws)
  workspaces[ws] = sbar.add("item", "space." .. ws, {
    position = "left",
    drawing = false,
    icon = {
      string = ws,
      font = { family = settings.font, style = "Bold", size = 13.0 },
      color = colors.sage,
      highlight_color = colors.jade_deep,
      padding_left = 9,
      padding_right = 3,
    },
    label = {
      font = { family = settings.app_font, style = "Regular", size = 14.0 },
      color = colors.sage,
      highlight_color = colors.jade_deep,
      padding_left = 3,
      padding_right = 10,
      y_offset = -1,
    },
    background = {
      color = colors.jade,
      border_color = colors.jade_mid,
      border_width = 1,
      height = 24,
      corner_radius = 8,
    },
    click_script = "aerospace workspace " .. ws,
  })
  local item = workspaces[ws]
  item:subscribe("mouse.entered", function()
    hovered_ws = ws
    item:set({ background = space_bg(ws) })
  end)
  item:subscribe({ "mouse.exited", "mouse.exited.global" }, function()
    if hovered_ws == ws then hovered_ws = nil end
    item:set({ background = space_bg(ws) })
  end)
  table.insert(order, ws)
  table.sort(order, function(a, b) return rank(a) < rank(b) end)
end

-- Persistent workspaces exist from the start; others (e.g. "S") are added
-- on the fly in render() when they first get windows.
local handle = io.popen("aerospace list-workspaces --all")
for raw in handle:lines() do
  local ws = util.trim(raw)
  if ws ~= "" then add_space(ws) end
end
handle:close()

local function reorder()
  local names = {}
  for _, ws in ipairs(order) do table.insert(names, "space." .. ws) end
  sbar.exec("sketchybar --reorder apple gap.left " .. table.concat(names, " ") .. " aerospace.mode")
end
reorder()

-- Shown only while aerospace is in a non-default binding mode (e.g. "service").
local mode = sbar.add("item", "aerospace.mode", {
  position = "left",
  drawing = false,
  icon = { drawing = false },
  label = {
    string = "",
    color = colors.jade_deep,
    font = { family = settings.font, style = "Bold", size = 11.0 },
    padding_left = 8,
    padding_right = 8,
  },
  background = { color = colors.rust, height = 22, corner_radius = 7 },
})

local function render(focused, windows_raw)
  local apps = {}
  for line in windows_raw:gmatch("[^\n]+") do
    local ws, app = line:match("^(.-)|(.*)$")
    if ws then
      ws = util.trim(ws)
      apps[ws] = apps[ws] or {}
      local seen = apps[ws].seen or {}
      apps[ws].seen = seen
      if not seen[app] then
        seen[app] = true
        table.insert(apps[ws], icon_for(app))
      end
    end
  end

  -- Create items for workspaces that appeared since load, then fix their order.
  local added = false
  for ws in pairs(apps) do
    if not workspaces[ws] then add_space(ws); added = true end
  end
  if focused ~= "" and not workspaces[focused] then add_space(focused); added = true end
  if added then reorder() end
  focused_ws = focused

  for _, ws in ipairs(order) do
    local list = apps[ws] or {}
    local is_focused = (ws == focused)
    local has_windows = #list > 0
    workspaces[ws]:set({
      drawing = is_focused or has_windows,
      icon = { highlight = is_focused },
      label = {
        string = has_windows and table.concat(list, " ") or "—",
        highlight = is_focused,
      },
      background = space_bg(ws),
    })
  end
end

local function refresh(focused)
  local function with_focused(ws)
    sbar.exec("aerospace list-windows --all --format '%{workspace}|%{app-name}'", function(windows)
      render(ws, windows or "")
    end)
  end
  if focused and focused ~= "" then
    with_focused(focused)
  else
    sbar.exec("aerospace list-workspaces --focused", function(ws)
      with_focused(util.trim(ws))
    end)
  end
end

-- One invisible observer item owns the subscriptions so we refresh once per event.
local observer = sbar.add("item", "aerospace.observer", { drawing = false, updates = true })
observer:subscribe("aerospace_workspace_change", function(env) refresh(env.FOCUSED_WORKSPACE) end)
observer:subscribe({ "aerospace_focus_change", "front_app_switched", "space_windows_change", "system_woke" }, function()
  refresh()
end)
observer:subscribe("aerospace_mode_change", function(env)
  local m = util.trim(env.MODE)
  local active = m ~= "" and m ~= "main"
  mode:set({ drawing = active, label = { string = active and m:upper() or "" } })
end)

refresh()
