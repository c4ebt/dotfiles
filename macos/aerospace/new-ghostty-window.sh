#!/bin/bash
# Open a new window in the running Ghostty instead of launching a second instance.
# If Ghostty isn't running, just launch it (it opens its own first window).
# `activate` can make macOS focus an existing Ghostty window on another workspace
# before AeroSpace sees the new one, so AeroSpace follows it there and drops the new
# window in that workspace too. Pin the new window back to where we started.
A=/opt/homebrew/bin/aerospace
BUNDLE=com.mitchellh.ghostty

if ! pgrep -xq ghostty; then
  open -a Ghostty
  exit 0
fi

ws=$("$A" list-workspaces --focused)
before=$("$A" list-windows --monitor all --app-bundle-id "$BUNDLE" --format '%{window-id}')

osascript -e 'tell application "Ghostty"
  new window
  activate
end tell'

for _ in $(seq 40); do
  new=$("$A" list-windows --monitor all --app-bundle-id "$BUNDLE" --format '%{window-id}' \
    | grep -vxF "$before" | head -1)
  [ -n "$new" ] && break
  sleep 0.05
done
[ -z "$new" ] && exit 0

"$A" move-node-to-workspace --window-id "$new" "$ws"
"$A" workspace "$ws"
"$A" focus --window-id "$new"
