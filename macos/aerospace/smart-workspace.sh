#!/bin/bash
# Empty AND not visible on any monitor -> bring it to the focused monitor.
# Otherwise (has windows, or already showing on some monitor) -> go to it where it is.
# One query for "empty and not visible" keeps this to two aerospace calls.
ws="$1"
A=/opt/homebrew/bin/aerospace
if "$A" list-workspaces --monitor all --empty --visible no | grep -qx "$ws"; then
  "$A" summon-workspace "$ws"
else
  "$A" workspace "$ws"
fi
