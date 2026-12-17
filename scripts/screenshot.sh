#!/bin/bash
# Screenshot menu (Print / Super+Shift+s): area, window, screen, or area after 5 s.
# Saves to ~/Pictures/Screenshots, copies to the clipboard, notifies with a thumbnail.
DIR="$HOME/Pictures/Screenshots"; mkdir -p "$DIR"
file="$DIR/$(date +%Y-%m-%d_%H-%M-%S).png"
theme='window { width: 22%; } listview { lines: 4; } inputbar { children: [prompt]; } mode-switcher { enabled: false; }'

choice=$(printf '%s\n' "󰆞  Area" "󰖯  Window" "󰍹  Screen" "󰔛  Area in 5 s" |
    rofi -dmenu -i -p "Screenshot" -theme-str "$theme")
sleep 0.3   # let rofi fade out first

case "$choice" in
    *"Area in 5 s") sleep 5; maim -s -u "$file" ;;
    *Area)          maim -s -u "$file" ;;
    *Window)        maim -u -i "$(xdotool getactivewindow 2>/dev/null || i3-msg -t get_tree | python3 -c 'import json,sys
def f(n):
    if n.get("focused"): return n.get("window")
    for c in n.get("nodes",[])+n.get("floating_nodes",[]):
        r=f(c)
        if r: return r
print(f(json.load(sys.stdin)) or "")')" "$file" ;;
    *Screen)        maim -u "$file" ;;
    *) exit 0 ;;
esac

[ -s "$file" ] || exit 0
xclip -selection clipboard -t image/png < "$file"
notify-send -a screenshot -i "$file" "Screenshot saved" "Copied to clipboard · $(basename "$file")"
