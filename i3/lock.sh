#!/bin/bash
# Lock screen: blurred, darkened copy of the current theme's wallpaper.
# The image is cached per theme and screen size, so docking/undocking just builds a new one.
# Falls back to a plain colour if anything is missing. --prepare builds the image without locking.
THEMES="$HOME/.dotfiles-surface/themes"
color="$(cat ~/.config/i3/lockcolor 2>/dev/null || echo 282828)"
name="$(cat "$THEMES/current" 2>/dev/null)"
WALLPAPER=""
[ -n "$name" ] && [ -f "$THEMES/$name.sh" ] && source "$THEMES/$name.sh"
source "$HOME/.dotfiles-surface/scripts/current-wallpaper.sh"

size=$(xdpyinfo 2>/dev/null | awk '/dimensions:/ {print $2; exit}')
img="$HOME/.cache/i3lock/${name:-none}-$(basename "${WALLPAPER:-none}" | tr -c "A-Za-z0-9._-" _)-${size}.png"
if [ -n "$size" ] && [ -f "$WALLPAPER" ] && [ ! -f "$img" ] && command -v convert >/dev/null; then
    mkdir -p "$(dirname "$img")"
    # blur at 1/8 size, then scale back up: same look, much faster
    convert "$WALLPAPER" -resize "${size}^" -gravity center -extent "$size" \
        -resize 12.5% -blur 0x6 -resize "${size}!" \
        -fill black -colorize 35% "$img" 2>/dev/null || rm -f "$img"
fi

# "lock.sh --prepare" only builds the image (themes/apply.sh calls this)
[ "$1" = "--prepare" ] && exit 0

# i3lock-color (scripts/install-extras.sh builds it): theme-coloured ring, clock and date
if [ -x "$HOME/.local/bin/i3lock-color" ] && [ -n "${ACCENT:-}" ]; then
    c() { echo "${1#\#}ff"; }   # #rrggbb -> rrggbbaa
    clear=00000000
    args=(
        --color="$color" -e --show-failed-attempts
        --indicator --radius 150 --ring-width 10
        --inside-color=66"${BG_DARK#\#}" --ring-color="$(c "$ACCENT")" --line-uses-inside --separator-color=$clear
        --keyhl-color="$(c "$ACCENT_ALT")" --bshl-color="$(c "$RED")"
        --insidever-color=66"${BG_DARK#\#}" --ringver-color="$(c "$BLUE")"
        --insidewrong-color=66"${BG_DARK#\#}" --ringwrong-color="$(c "$RED")"
        --clock --time-str="%H:%M" --date-str="%A %d %B"
        --time-font="JetBrainsMono Nerd Font" --date-font="JetBrainsMono Nerd Font"
        --verif-font="JetBrainsMono Nerd Font" --wrong-font="JetBrainsMono Nerd Font"
        --time-size=64 --date-size=22 --verif-size=22 --wrong-size=22
        --time-color="$(c "$FG")" --date-color="$(c "$FG_DIM")"
        --verif-color="$(c "$BLUE")" --wrong-color="$(c "$RED")"
        --verif-text="checking…" --wrong-text="try again" --noinput-text="empty"
        --pass-media-keys --pass-volume-keys --pass-screen-keys
    )
    [ -f "$img" ] && args+=(-i "$img")
    exec "$HOME/.local/bin/i3lock-color" "${args[@]}" "$@"
fi

if [ -f "$img" ]; then
    exec i3lock -i "$img" -c "$color" -e -f "$@"
else
    exec i3lock -c "$color" -e -f "$@"
fi
