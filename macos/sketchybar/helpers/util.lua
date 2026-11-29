local colors = require("colors")

local M = {}

-- Wrap a list of item names in a shared rounded "pill" background.
function M.pill(name, members)
  return sbar.add("bracket", name, members, {
    background = {
      color = colors.pill.bg,
      border_color = colors.pill.border,
      border_width = 1,
      height = 26,
      corner_radius = 9,
    },
  })
end

-- Transparent spacer between groups.
function M.gap(name, position, width)
  return sbar.add("item", name, { position = position, width = width or 6 })
end

function M.trim(s)
  -- sbar.exec hands back parsed JSON when output looks like JSON (e.g. "3" -> 3),
  -- so always coerce to a string first.
  local str = tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")
  return str
end

-- Popup controller. Closes the popup when the mouse leaves it, using two layers:
--  1. mouse.entered / mouse.exited on the parent and every row, with a short
--     grace period so you can travel from the bar into the popup;
--  2. a backstop poll (helpers/bin/mouse_in_bar) while the popup is open,
--     because sketchybar can drop enter/exit events on fast movements.
-- Opening one popup closes any other open one.
--   local p = util.popup(parent, { on_open = fn, hover = bool,
--                                  on_enter = fn, on_exit = fn }) -- parent hover hooks
--   p.track(row)                     -- call for every popup row
--   p.track(row, { highlight = c })  -- also tint the row's background with c on hover
--   p.open() / p.close() / p.toggle() / p.is_open()
local GRACE = 0.3
local POLL = 0.25
local MOUSE_BIN = os.getenv("CONFIG_DIR") .. "/helpers/bin/mouse_in_bar"
local open_popups = {}

function M.popup(parent, opts)
  opts = opts or {}
  local self = { open_state = false, inside = false, gen = 0, poll_gen = 0 }
  local controller
  local highlighted = {} -- row -> true while tinted

  local function unhighlight_all()
    for row in pairs(highlighted) do
      row:set({ background = { color = colors.transparent } })
      highlighted[row] = nil
    end
  end

  local function set(open)
    if open == self.open_state then return end
    self.open_state = open
    self.gen = self.gen + 1
    if open then
      for other in pairs(open_popups) do other.close() end
      open_popups[controller] = true
      if opts.on_open then opts.on_open() end
    else
      open_popups[controller] = nil
      self.inside = false
      unhighlight_all()
    end
    parent:set({ popup = { drawing = open } })

    if open then
      -- Backstop poll: runs only while open, one check at a time.
      self.poll_gen = self.poll_gen + 1
      local pg = self.poll_gen
      local function poll()
        if pg ~= self.poll_gen or not self.open_state then return end
        sbar.exec("'" .. MOUSE_BIN .. "'", function(out)
          if pg ~= self.poll_gen or not self.open_state then return end
          if tonumber(out) == 0 then set(false) else sbar.delay(POLL, poll) end
        end)
      end
      sbar.delay(POLL, poll)
    end
  end

  local function watch(item, track_opts)
    track_opts = track_opts or {}
    local hl = track_opts.highlight
    item:subscribe("mouse.entered", function()
      if track_opts.on_enter then track_opts.on_enter() end
      if hl then
        -- exited events can be dropped on fast moves, so clear any stale tint
        unhighlight_all()
        item:set({ background = { color = hl } })
        highlighted[item] = true
      end
      self.inside = true
      self.gen = self.gen + 1 -- cancel pending close
      if opts.hover and not self.open_state then set(true) end
    end)
    item:subscribe("mouse.exited", function()
      if track_opts.on_exit then track_opts.on_exit() end
      if hl then
        item:set({ background = { color = colors.transparent } })
        highlighted[item] = nil
      end
      self.inside = false
      self.gen = self.gen + 1
      local gen = self.gen
      sbar.delay(GRACE, function()
        if gen == self.gen and not self.inside then set(false) end
      end)
    end)
  end

  watch(parent, { on_enter = opts.on_enter, on_exit = opts.on_exit })
  parent:subscribe("mouse.exited.global", function()
    if opts.on_exit then opts.on_exit() end
    set(false)
  end)

  -- Empty popup row used for vertical padding. Popup cells are at least
  -- popup.height tall and grow to fit an item's background, so with a small
  -- popup.height (e.g. 6) a spacer of `height` adds exactly that much space.
  -- It spans the row width and is tracked, so hovering it keeps the popup open.
  --   p.spacer(name, { height = 10, width = ROW_WIDTH, pad = 6, drawing = bool })
  local function spacer(name, sopts)
    sopts = sopts or {}
    local item = sbar.add("item", name, {
      position = "popup." .. parent.name,
      drawing = sopts.drawing ~= false,
      width = sopts.width,
      padding_left = sopts.pad or 0,
      padding_right = sopts.pad or 0,
      icon = { drawing = false },
      label = { drawing = false },
      background = { drawing = true, color = colors.transparent, height = sopts.height or 0 },
    })
    watch(item)
    return item
  end

  controller = {
    track = watch,
    spacer = spacer,
    open = function() set(true) end,
    close = function() set(false) end,
    toggle = function() set(not self.open_state) end,
    is_open = function() return self.open_state end,
  }
  return controller
end

return M
