#!/usr/bin/env sh

if osascript -e 'tell application "System Events" to name of first application process whose frontmost is true' | grep -qx Music; then
    osascript -e 'tell application "System Events" to set visible of process "Music" to false'
else
    current_space=$(yabai -m query --spaces --space | jq -r '.index')
    yabai -m query --windows | jq -r '.[] | select(.app == "Music") | .id' | while read -r id; do
        yabai -m window "$id" --space "$current_space"
    done
    open -a Music
fi
