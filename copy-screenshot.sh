#!/bin/zsh

setopt nocaseglob
latest=(~/Documents/screenshots/*.png(.Nom[1]))
(( ${#latest} )) || exit 1

if [[ $1 == --reveal ]]; then
    exec open -R "${latest[1]}"
fi

/usr/bin/osascript - "${latest[1]}" <<'APPLESCRIPT'
on run argv
    set the clipboard to (read (POSIX file (item 1 of argv)) as «class PNGf»)
end run
APPLESCRIPT
