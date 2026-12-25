#!/bin/zsh
set -e

state="${TMPDIR:-$HOME/Library/Caches}/skhd-presentation"
settings=(top_padding bottom_padding left_padding right_padding window_gap)

# Avoid overlapping saves and restores.
zmodload zsh/system
touch "$state.lock"
zsystem flock -t 0 "$state.lock" || exit 0

if [[ -s $state ]]; then
    while read -r setting value; do
        yabai -m config "$setting" "$value"
    done < "$state"
    rm "$state"
else
    saved=()
    for setting in $settings; do
        value=$(yabai -m config "$setting")
        saved+=("$setting $value")
    done

    print -rl -- "${saved[@]}" > "$state"
    for setting in $settings; do
        yabai -m config "$setting" 0
    done
fi
