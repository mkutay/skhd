#!/bin/zsh
set -e

# Don't let a normal launch consume the floating window's one-shot rule.
lock="${TMPDIR:-$HOME/Library/Caches}/skhd-ghostty.lock"
zmodload zsh/system
touch "$lock"
zsystem flock -t 6 "$lock"

new_window() {
    if pgrep -ix Ghostty >/dev/null; then
        # Use the existing app without switching to one of its other spaces.
        osascript >/dev/null <<'APPLESCRIPT'
tell application "System Events"
    tell (first application process whose bundle identifier is "com.mitchellh.ghostty")
        click menu item "New Window" of menu "File" of menu bar 1
    end tell
end tell
APPLESCRIPT
    else
        open -a Ghostty
    fi
}

if [[ $1 != --toggle ]]; then
    new_window
    exit 0
fi

pad=skhd-ghostty
grid=2:1:0:0:1:1
scratchpad_id() {
    yabai -m query --windows | jq -r --arg pad "$pad" 'first(.[] | select(.scratchpad == $pad) | .id) // empty'
}

pin_terminal() {
    # yabai can report a sticky window even when macOS put it on just one space.
    if yabai -m query --windows --window "$1" | jq -e '."is-sticky"' >/dev/null; then
        if yabai -m query --spaces --display | jq -e --argjson id "$1" \
            'all(.[] | select(."is-native-fullscreen" == false); .windows | index($id) != null)' >/dev/null; then
            return
        fi
        yabai -m window "$1" --toggle sticky
    fi
    yabai -m window "$1" --toggle sticky
}

id=$(scratchpad_id)
if [[ -n $id ]]; then
    # A hidden sticky window can resurface when macOS activates another Ghostty.
    # Unpin before hiding so the scratchpad never needs a Dock animation.
    window=$(yabai -m query --windows --window "$id")
    if jq -e '."is-visible"' <<< "$window" >/dev/null; then
        if jq -e '."is-sticky"' <<< "$window" >/dev/null; then
            yabai -m window "$id" --toggle sticky
        fi
        yabai -m window --toggle "$pad"
        exit 0
    fi

    if jq -e '."is-minimized"' <<< "$window" >/dev/null; then
        # Recover if the window was manually minimized with Cmd+M.
        yabai -m window --focus "$id"
    else
        yabai -m window --toggle "$pad"
    fi
    yabai -m window "$id" --grid "$grid"
    pin_terminal "$id"
    exit 0
fi

# Only the next Ghostty window should float. Clean up even if launch fails.
yabai -m rule --add --one-shot label="${pad}-create" 'app=^Ghostty$' 'subrole=^AXStandardWindow$' \
    manage=off sub-layer=above grid="$grid" scratchpad="$pad"
trap 'yabai -m rule --remove "${pad}-create" 2>/dev/null || true' EXIT
new_window
for attempt in {1..50}; do
    id=$(scratchpad_id)
    if [[ -n $id ]]; then
        # Let Ghostty finish setting up its window before assigning it to all spaces.
        sleep 0.3
        pin_terminal "$id"
        exit 0
    fi
    sleep 0.1
done
print -u2 'Ghostty scratchpad did not open.'
exit 1
