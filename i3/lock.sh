#!/bin/bash
# Lock screen: blurred, darkened copy of the current theme's wallpaper.
# The image is cached per theme and screen size, so docking/undocking just builds a new one.
# Falls back to a plain colour if anything is missing. --prepare builds the image without locking.
THEMES="$HOME/.dotfiles-surface/themes"
color="$(cat ~/.config/i3/lockcolor 2>/dev/null || echo 282828)"
name="$(cat "$THEMES/current" 2>/dev/null)"
WALLPAPER=""
[ -n "$name" ] && [ -f "$THEMES/$name.sh" ] && source "$THEMES/$name.sh"

size=$(xdpyinfo 2>/dev/null | awk '/dimensions:/ {print $2; exit}')
img="$HOME/.cache/i3lock/${name:-none}-${size}.png"
if [ -n "$size" ] && [ -f "$WALLPAPER" ] && [ ! -f "$img" ] && command -v convert >/dev/null; then
    mkdir -p "$(dirname "$img")"
    # blur at 1/8 size, then scale back up: same look, much faster
    convert "$WALLPAPER" -resize "${size}^" -gravity center -extent "$size" \
        -resize 12.5% -blur 0x6 -resize "${size}!" \
        -fill black -colorize 35% "$img" 2>/dev/null || rm -f "$img"
fi

# "lock.sh --prepare" only builds the image (themes/apply.sh calls this)
[ "$1" = "--prepare" ] && exit 0

if [ -f "$img" ]; then
    exec i3lock -i "$img" -c "$color" -e -f "$@"
else
    exec i3lock -c "$color" -e -f "$@"
fi
