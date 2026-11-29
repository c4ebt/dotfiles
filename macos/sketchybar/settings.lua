return {
  font = "SF Pro",                       -- text
  icon_font = "JetBrainsMono Nerd Font", -- glyphs in icons.lua
  mono_font = "JetBrainsMono Nerd Font", -- calendar grid
  app_font = "sketchybar-app-font",
  height = 32, -- bar height on external displays
  -- Built-in display: must match the notch at the current display scale.
  -- If you change the scale again, re-measure (NSScreen.safeAreaInsets.top /
  -- auxiliaryTopLeft/RightArea) and update these two.
  notch_height = 38,
  notch_width = 220,
  padding = 4,
  group_gap = 6,
  google_calendar_url = "https://calendar.google.com/calendar/u/0/r",
  -- Safari web app (Share → Add to Dock) for Google Calendar. It's named
  -- "Calendar" like Apple's app, so it is opened by bundle id instead of name.
  google_calendar_app = "com.apple.Safari.WebApp.4F75A319-EFDD-4F47-9E0E-C7C50F946C80",
}
