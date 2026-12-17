#!/bin/bash
# Power menu: lock / suspend / logout / reboot / shutdown. Asks before the last three.
theme='window { width: 18%; } listview { lines: 5; } inputbar { children: [prompt]; } mode-switcher { enabled: false; }'
lock="󰌾  Lock"; suspend="󰤄  Suspend"; logout="󰍃  Log out"; reboot="󰜉  Reboot"; shutdown="󰐥  Shut down"

choice=$(printf '%s\n' "$lock" "$suspend" "$logout" "$reboot" "$shutdown" |
    rofi -dmenu -i -p "$(uptime -p | sed 's/^up //')" -theme-str "$theme")

confirm() {
    [ "$(printf 'No\nYes\n' | rofi -dmenu -i -p "$1?" -theme-str "$theme listview { lines: 2; }")" = "Yes" ]
}

case "$choice" in
    "$lock")     loginctl lock-session ;;
    "$suspend")  systemctl suspend ;;
    "$logout")   confirm "Log out"  && i3-msg exit ;;
    "$reboot")   confirm "Reboot"   && systemctl reboot ;;
    "$shutdown") confirm "Shut down" && systemctl poweroff ;;
esac
