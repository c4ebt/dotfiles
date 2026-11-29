local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local util = require("helpers.util")

-- Spotify broadcasts this notification on every play/pause/track change.
-- Its payload (env.INFO) carries "Player State", "Name" and "Artist".
sbar.add("event", "spotify_change", "com.spotify.client.PlaybackStateChanged")

local CACHE = os.getenv("HOME") .. "/.cache/sketchybar"
local COVER_SIZE = 56

local media = sbar.add("item", "media", {
  position = "e", -- right of the notch (center on displays without one)
  drawing = false,
  -- Long titles are cut at max_chars; they scroll only while hovered (see
  -- on_enter/on_exit below), not every time a new track starts.
  scroll_texts = false,
  icon = { string = icons.media.music, color = colors.rust, padding_left = 10 },
  label = { color = colors.cream, max_chars = 22, padding_right = 10 }, -- 22 = upper bound; fit() shrinks it
  background = { color = colors.jade_dark, border_color = colors.jade_mid, border_width = 1, height = 26, corner_radius = 9 },
  popup = { align = "center", horizontal = true, height = COVER_SIZE + 12 },
  updates = true,
  update_freq = 10, -- re-fit when right-side items (slack badge, wifi SSID) change width
})

-- The space between the notch and the right-side items is small and varies
-- (Slack badge, Wi-Fi name...), so a fixed max_chars can still overlap them.
-- fit() measures the drawn items and lowers max_chars until media clears the
-- left-most right-side item on every display.
local MAX_CHARS = 22
local MIN_CHARS = 4
local GAP = 6 -- px kept between media and its right neighbour
local RIGHT_NEIGHBOURS = { "slack", "status" } -- left-most first visible wins
local chars = MAX_CHARS
local fit_gen = 0

local function rects(name)
  local ok, q = pcall(sbar.query, name)
  return ok and type(q) == "table" and q.bounding_rects or nil
end

-- Pixels media sticks out past its right neighbour (max over displays).
local function overflow()
  local mine = rects("media")
  if not mine then return 0 end
  local worst = -math.huge
  for display, r in pairs(mine) do
    local limit = math.huge
    for _, n in ipairs(RIGHT_NEIGHBOURS) do
      local nr = rects(n)
      if nr and nr[display] then limit = math.min(limit, nr[display].origin[1]) end
    end
    if limit < math.huge then
      worst = math.max(worst, r.origin[1] + r.size[1] + GAP - limit)
    end
  end
  return worst == -math.huge and 0 or worst
end

local function fit()
  fit_gen = fit_gen + 1
  local gen = fit_gen
  chars = MAX_CHARS
  media:set({ label = { max_chars = chars } })
  local tries = 0
  local function step()
    -- Bounding rects are refreshed on the next redraw, so measure after a beat.
    sbar.delay(0.1, function()
      if gen ~= fit_gen then return end
      local over = overflow()
      tries = tries + 1
      if over <= 0 or chars <= MIN_CHARS or tries > 6 then return end
      chars = math.max(MIN_CHARS, chars - math.max(1, math.ceil(over / 6)))
      media:set({ label = { max_chars = chars } })
      step()
    end)
  end
  step()
end

local popup = util.popup(media, {
  on_enter = function() media:set({ scroll_texts = true, background = { color = colors.jade } }) end,
  on_exit = function() media:set({ scroll_texts = false, background = { color = colors.jade_dark } }) end,
})

local cover = sbar.add("item", "media.cover", {
  position = "popup.media",
  icon = { drawing = false },
  label = { drawing = false },
  width = COVER_SIZE,
  padding_left = 8,
  padding_right = 4,
  background = {
    drawing = true,
    color = colors.jade,
    height = COVER_SIZE,
    corner_radius = 6,
    image = { drawing = true, corner_radius = 6 },
  },
})
popup.track(cover)

-- Title and artist stacked on two lines: the title item has width 0, so the
-- artist item is drawn at the same x, and y_offset separates them vertically.
local TEXT_WIDTH = 220
local info_title = sbar.add("item", "media.title", {
  position = "popup.media",
  width = 0,
  padding_left = 0, -- item paddings still count with width = 0, so zero
  padding_right = 0, -- them on both items to keep title and artist aligned
  scroll_texts = true,
  icon = { drawing = false },
  label = {
    max_chars = 30, width = TEXT_WIDTH, color = colors.cream, y_offset = 8,
    font = { family = settings.font, style = "Bold", size = 13.0 }, padding_left = 8,
  },
})
local info_artist = sbar.add("item", "media.artist", {
  position = "popup.media",
  padding_left = 0,
  scroll_texts = true,
  icon = { drawing = false },
  label = {
    max_chars = 32, width = TEXT_WIDTH, color = colors.ochre, y_offset = -9,
    font = { family = settings.font, style = "Medium", size = 12.0 }, padding_left = 8, padding_right = 4,
  },
})
popup.track(info_title)
popup.track(info_artist)

local function control(name, icon, cmd)
  local item = sbar.add("item", "media." .. name, {
    position = "popup.media",
    icon = { string = icon, color = colors.cream, font = { size = 18.0 }, padding_left = 10, padding_right = 10 },
    label = { drawing = false },
    padding_left = 2,
    padding_right = 2,
    background = { color = colors.transparent, height = 32, corner_radius = 8 },
    click_script = "nowplaying-cli " .. cmd,
  })
  popup.track(item, { highlight = colors.hover })
end
control("prev", icons.media.prev, "previous")
control("play", icons.media.pause, "togglePlayPause")
control("next", icons.media.next, "next")

-- Album art: nowplaying-cli gives base64 JPEG. Each track gets a new filename
-- because sketchybar caches images by path.
local current_track = nil
local function update_cover(track)
  local file = string.format("%s/cover-%d.jpg", CACHE, os.time())
  sbar.exec(string.format(
    "mkdir -p '%s' && find '%s' -name 'cover-*.jpg' -delete; nowplaying-cli get artworkData | base64 -D > '%s' && [ -s '%s' ] && echo ok",
    CACHE, CACHE, file, file), function(out)
    if track ~= current_track then return end -- a newer track arrived meanwhile
    local ok = util.trim(out) == "ok"
    cover:set({
      background = { image = { string = ok and file or "", drawing = ok, scale = 1.0 } },
    })
    if ok then
      -- Scale the image to COVER_SIZE regardless of the source resolution.
      sbar.exec("sips -g pixelHeight '" .. file .. "' | awk '/pixelHeight/ {print $2}'", function(h)
        local px = tonumber(util.trim(h))
        if px and px > 0 then cover:set({ background = { image = { scale = COVER_SIZE / px } } }) end
      end)
    end
  end)
end

local function render(state, artist, title)
  if state ~= "Playing" and state ~= "Paused" or (title or "") == "" then
    media:set({ drawing = false })
    popup.close()
    current_track = nil
    return
  end
  local playing = state == "Playing"
  media:set({
    drawing = true,
    icon = { color = playing and colors.rust or colors.sage },
    label = { string = title, color = playing and colors.cream or colors.sage },
  })
  info_title:set({ label = { string = title } })
  info_artist:set({ label = { string = artist ~= "" and artist or "Unknown artist" } })
  fit()
  sbar.set("media.play", { icon = { string = playing and icons.media.pause or icons.media.play } })

  local track = (artist or "") .. "\0" .. title
  if track ~= current_track then
    current_track = track
    -- Give Spotify a moment to publish the new artwork to Now Playing.
    sbar.delay(1.0, function() update_cover(track) end)
  end
end

media:subscribe("spotify_change", function(env)
  local i = env.INFO
  if type(i) == "table" then render(i["Player State"], i["Artist"] or "", i["Name"]) end
end)

-- Initial state at (re)load: only if Spotify is actually running.
sbar.exec("pgrep -xq Spotify && nowplaying-cli get title artist playbackRate", function(out)
  local title, artist, rate = tostring(out or ""):match("^(.-)\n(.-)\n(.-)\n?$")
  if title and title ~= "null" then
    render(tonumber(rate) == 1 and "Playing" or "Paused", artist ~= "null" and artist or "", title)
  end
end)

media:subscribe({ "routine", "display_change", "system_woke" }, function()
  if current_track then fit() end
end)

media:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open -a Spotify")
  else
    popup.toggle()
  end
end)

-- Same overflow protection for the app name on the other side of the notch.
sbar.set("front_app", { scroll_texts = true, label = { max_chars = 20 } })
