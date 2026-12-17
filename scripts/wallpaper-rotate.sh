#!/bin/bash
# Rotate the wallpaper through the theme's WALLPAPER_DIR every $INTERVAL seconds.
#   wallpaper-rotate.sh          run as a daemon (i3 starts it)
#   wallpaper-rotate.sh --next   switch now (Super+])
# The lock screen and fastfetch logo follow the current wallpaper.
INTERVAL="${INTERVAL:-1800}"
DOT="$HOME/.dotfiles-surface"
CUR="$HOME/.cache/wallpaper-current"

next() {
    local name WALLPAPER_DIR="" WALLPAPER="" pick
    name=$(cat "$DOT/themes/current" 2>/dev/null) || return
    source "$DOT/themes/$name.sh"
    [ -d "${WALLPAPER_DIR:-}" ] || return        # this theme doesn't rotate
    pick=$(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.png' \) \
           ! -path "$(cat "$CUR" 2>/dev/null)" | shuf -n 1)
    [ -n "$pick" ] || return
    echo "$pick" > "$CUR"
    nitrogen --set-zoom-fill --save "$pick" 2>/dev/null
    # fastfetch logo + lock image for the new wallpaper (background, they take a second)
    side=$(identify -format '%[fx:min(w,h)]' "$pick" 2>/dev/null)
    [ -n "$side" ] && convert "$pick" -gravity center -crop "${side}x${side}+0+0" +repage -resize 600x600 \
        "$DOT/fastfetch/logo.png" 2>/dev/null &
    "$DOT/i3/lock.sh" --prepare >/dev/null 2>&1 &
}

if [ "${1:-}" = "--next" ]; then next; exit 0; fi

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/wallpaper-rotate.pid.lock"
flock -n 9 || exit 0   # already running
while sleep "$INTERVAL"; do next; done
