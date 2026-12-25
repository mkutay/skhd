#!/bin/sh

app=$1
space=$2

# yabai also reports an error when the target space already has focus.
if ! yabai -m space --focus "$space" 2>/dev/null; then
    [ "$(yabai -m query --spaces --space | jq -r '.index')" = "$space" ] || exit 1
fi

window=$(yabai -m query --windows --space "$space" | jq -r --arg app "$app" '
    first(.[] | select(.app == $app and .subrole == "AXStandardWindow"
        and (."is-hidden" or ."is-minimized" | not)) | .id) // empty
')

if [ -n "$window" ]; then
    yabai -m window --focus "$window"
else
    open -a "$app"
fi
