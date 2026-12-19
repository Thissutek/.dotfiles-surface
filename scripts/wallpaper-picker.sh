#!/bin/bash
# Super+Shift+t: pick a wallpaper from ~/Pictures and theme the whole desktop from it (wallust),
# or go back to one of the hand-made themes listed first.
PICS="$HOME/Pictures"
THUMBS="$HOME/.cache/wallpaper-picker"
THEMES="$HOME/.dotfiles-surface/themes"
mkdir -p "$THUMBS"

entries() {
    # hand-made themes first, shown with their own wallpaper
    for t in gruvbox final-fantasy catppuccin-mocha; do
        wp=$(WALLPAPER=""; source "$THEMES/$t.sh"; echo "$WALLPAPER")
        printf '★ %s\0icon\x1f%s\n' "$t" "$(thumb "$wp")"
    done
    find "$PICS" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) \
        ! -name '*-gruvbox*' -printf '%f\n' | sort | while read -r f; do
        printf '%s\0icon\x1f%s\n' "$f" "$(thumb "$PICS/$f")"
    done
}

thumb() {  # cached 400px thumbnail
    local src="$1" t="$THUMBS/$(basename "$1").png"
    [ -f "$t" ] || convert "$src[0]" -thumbnail 400x400^ -gravity center -extent 400x400 "$t" 2>/dev/null
    echo "$t"
}

choice=$(entries | rofi -dmenu -i -p "  Theme" -show-icons \
    -theme-str 'window { width: 60%; } listview { columns: 4; lines: 3; } element { orientation: vertical; padding: 12px; } element-icon { size: 9em; } element-text { horizontal-align: 0.5; }')
[ -z "$choice" ] && exit 0

case "$choice" in
    "★ "*) "$THEMES/apply.sh" "${choice#★ }" ;;
    *)     notify-send -a theme "Making a theme from $choice…"
           "$HOME/.cargo/bin/wallust" run -s -q "$PICS/$choice" && "$THEMES/apply.sh" wallpaper ;;
esac
