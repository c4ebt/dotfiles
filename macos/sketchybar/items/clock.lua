local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local util = require("helpers.util")

local MAX_EVENTS = 8
local EVENTS_BIN = os.getenv("CONFIG_DIR") .. "/helpers/bin/calendar_events"

local clock = sbar.add("item", "clock", {
  position = "right",
  update_freq = 30,
  icon = { string = icons.calendar, color = colors.jade_deep, padding_left = 10 },
  label = {
    color = colors.jade_deep,
    font = { family = settings.font, style = "Bold", size = 12.5 },
    padding_right = 10,
  },
  background = { color = colors.ochre, border_color = colors.gold, border_width = 1, height = 26, corner_radius = 9 },
  popup = { align = "right", height = 18 }, -- tight rows for the month grid
  updates = true,
})

local build -- forward declaration
local popup = util.popup(clock, { hover = true, on_open = function() build() end })

local function row(name, label)
  local item = sbar.add("item", "clock." .. name, {
    position = "popup.clock",
    icon = { drawing = false },
    label = label,
  })
  popup.track(item)
  return item
end

-- Month grid: one popup row per week, monospace so columns line up.
local mono = { family = settings.mono_font, style = "Regular", size = 12.0 }
local pad = { padding_left = 12, padding_right = 12 }

-- Inner padding rows: popup rows all share popup.height, so a short
-- background-less row is the way to add space at the top/bottom.
local function pad_row(name)
  local item = row(name, { string = "", font = { size = 4.0 } })
  item:set({ icon = { font = { size = 4.0 } } })
  return item
end
pad_row("pad.top")

local header = row("header", { font = { family = settings.font, style = "Bold", size = 13.0 }, color = colors.gold, padding_left = 12, padding_right = 12 })
row("weekdays", { string = "Mo Tu We Th Fr Sa Su", font = mono, color = colors.sage, padding_left = 12, padding_right = 12 })
local weeks = {}
for i = 1, 6 do
  weeks[i] = row("week." .. i, { font = mono, padding_left = 12, padding_right = 12 })
end

-- Today's events (read-only, via helpers/bin/calendar_events).
row("spacer", { string = "" })
local events_header = row("events.header", {
  string = "TODAY", font = { family = settings.font, style = "Bold", size = 10.5 }, color = colors.ochre,
  padding_left = 12, padding_right = 12,
})
local event_rows = {}
for i = 1, MAX_EVENTS do
  event_rows[i] = row("event." .. i, { font = { family = settings.font, size = 12.0 }, max_chars = 42, padding_left = 12, padding_right = 12 })
  event_rows[i]:set({ drawing = false })
end

pad_row("pad.bottom")

local function build_month()
  local now = os.date("*t")
  local first = os.date("*t", os.time({ year = now.year, month = now.month, day = 1, hour = 12 }))
  local days_in_month = os.date("*t", os.time({ year = now.year, month = now.month + 1, day = 0, hour = 12 })).day
  local offset = (first.wday + 5) % 7 -- Monday-first: Mon=0 … Sun=6

  header:set({ label = { string = os.date("%d/%m/%Y") } })

  local day = 1 - offset
  for i = 1, 6 do
    local cells, has_today, any = {}, false, false
    for _ = 1, 7 do
      if day >= 1 and day <= days_in_month then
        any = true
        if day == now.day then
          has_today = true
          table.insert(cells, string.format("%2d•", day)) -- today marker
        else
          table.insert(cells, string.format("%2d ", day))
        end
      else
        table.insert(cells, "   ")
      end
      day = day + 1
    end
    weeks[i]:set({
      drawing = any,
      label = { string = table.concat(cells):gsub("%s+$", ""), color = has_today and colors.gold or colors.cream },
    })
  end
end

local function build_events()
  sbar.exec("'" .. EVENTS_BIN .. "' 2>/dev/null", function(out)
    local lines = {}
    out = tostring(out or "")
    if out:match("^ERR|") then
      lines = { { text = "No calendar access — see README", color = colors.sage } }
    else
      local now = os.date("%H:%M")
      for line in out:gmatch("[^\n]+") do
        local s, e, allday, title = line:match("^(.-)|(.-)|(%d)|(.*)$")
        if s then
          local past = allday == "0" and e <= now
          local current = allday == "0" and s <= now and now < e
          table.insert(lines, {
            text = (allday == "1" and "All day" or s) .. "   " .. title,
            color = past and colors.sage or (current and colors.gold or colors.cream),
          })
        end
      end
      if #lines == 0 then lines = { { text = "No events", color = colors.sage } } end
    end
    for i = 1, MAX_EVENTS do
      local l = lines[i]
      event_rows[i]:set({ drawing = l ~= nil, label = { string = l and l.text or "", color = l and l.color or colors.cream } })
    end
  end)
end

build = function()
  build_month()
  build_events()
end

local function update()
  clock:set({ label = { string = os.date("%a %d %b  %H:%M") } })
end

clock:subscribe({ "forced", "routine", "system_woke" }, update)
clock:subscribe("mouse.clicked", function()
  popup.close()
  -- Prefer the Safari web app; fall back to the browser if it was removed.
  sbar.exec("open -b '" .. settings.google_calendar_app .. "' 2>/dev/null || open '" .. settings.google_calendar_url .. "'")
end)

update()
