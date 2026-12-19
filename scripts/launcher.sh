#!/bin/bash
# App launcher: an icon grid under a banner cut from the current wallpaper (rofi/launcher.rasi).
# Banners are cached per wallpaper, so only the first launch after a new wallpaper takes a moment.
THEMES="$HOME/.dotfiles-surface/themes"
WALLPAPER="" ICON_THEME="" LOOK=""
name=$(cat "$THEMES/current" 2>/dev/null)
[ -n "$name" ] && [ -f "$THEMES/$name.sh" ] && source "$THEMES/$name.sh"
[ "$LOOK" = ff ] && exec rofi -show drun -theme "$HOME/.config/rofi/ff-launcher.rasi" -icon-theme "$ICON_THEME"
source "$HOME/.dotfiles-surface/scripts/current-wallpaper.sh"

dir="$HOME/.cache/rofi-banner"; mkdir -p "$dir"
img="$dir/$(md5sum <<< "$WALLPAPER" | cut -c1-16).png"
if [ -f "$WALLPAPER" ] && { [ ! -f "$img" ] || [ "$WALLPAPER" -nt "$img" ]; }; then
    convert "$WALLPAPER" -resize 1300x360^ -gravity center -extent 1300x360 "$img" 2>/dev/null || rm -f "$img"
fi
args=(-show drun -theme "$HOME/.config/rofi/launcher.rasi")
[ -n "$ICON_THEME" ] && args+=(-icon-theme "$ICON_THEME")
[ -f "$img" ] && args+=(-theme-str "banner { background-image: url(\"$img\", width); }")
exec rofi "${args[@]}"
