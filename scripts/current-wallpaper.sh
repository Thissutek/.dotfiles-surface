# Sourced after a theme file: if the theme rotates wallpapers (WALLPAPER_DIR) and the
# rotation has picked one from that folder, use it as WALLPAPER.
cur="$(cat "$HOME/.cache/wallpaper-current" 2>/dev/null)"
if [ -n "${WALLPAPER_DIR:-}" ] && [ -f "$cur" ] && [ "$(dirname "$cur")" = "$WALLPAPER_DIR" ]; then
    WALLPAPER="$cur"
fi
