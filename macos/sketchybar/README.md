# sketchybar (Lua + AeroSpace)

## Dependencies
```sh
brew install sketchybar lua jq switchaudio-osx blueutil nowplaying-cli
brew install --cask font-sketchybar-app-font font-jetbrains-mono-nerd-font sf-symbols font-sf-pro
# SbarLua: official Lua bindings by sketchybar's author (not on Homebrew)
git clone https://github.com/FelixKratz/SbarLua /tmp/SbarLua && (cd /tmp/SbarLua && make install)
```

One-time system setup:
- `sudo ipconfig setverbose 1` so the Wi-Fi item can read the SSID (macOS 14.4+ redacts it).
- System Settings → Privacy & Security → Bluetooth → add `/opt/homebrew/bin/sketchybar` (needed by `blueutil`).
- Calendar: Google account in System Settings → Internet Accounts with Calendars on. Events are read by
  `helpers/bin/calendar_events` (read-only EventKit helper). Rebuild with
  `swiftc -O helpers/calendar/events.swift -o helpers/bin/calendar_events`.
- Menu bar set to auto-hide; the bar uses `topmost = "on"` to sit above it.

## Layout
```
sketchybarrc        entry point (Lua): loads SbarLua, then bar/default/items
bar.lua             bar geometry & colour
default.lua         defaults applied to every item
colors.lua          palette (jade / ochre / rust)
icons.lua           Nerd Font glyphs
settings.lua        fonts, sizes, Google Calendar URL
helpers/            app_icons.lua (app name -> sketchybar-app-font ligature), util.lua
items/              one file per widget
```

## AeroSpace hooks (~/.config/aerospace/.aerospace.toml)
- `exec-on-workspace-change` -> `aerospace_workspace_change`
- `on-focus-changed` -> `aerospace_focus_change`
- `on-mode-changed` -> `aerospace_mode_change`
- `alt-shift-b` toggles sketchybar (to reach the macOS menu bar)
- `gaps.outer.top = [{ monitor.built-in = 4 }, 36]` (the notch area is already reserved on the built-in display)

Reload: `sketchybar --reload`
