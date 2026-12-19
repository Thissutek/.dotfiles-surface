#!/bin/bash
# Power menu: lock / suspend (if enabled) / logout / reboot / shutdown. Asks before the last three.
theme='window { width: 18%; } listview { lines: 5; } inputbar { children: [prompt]; } mode-switcher { enabled: false; } element { children: [element-text]; }'
lock="󰌾  Lock"; suspend="󰤄  Suspend"; logout="󰍃  Log out"; reboot="󰜉  Reboot"; shutdown="󰐥  Shut down"

items=("$lock" "$suspend" "$logout" "$reboot" "$shutdown")
# sleep is switched off on this laptop (suspend.target is masked), so don't offer it
if [ "$(systemctl is-enabled suspend.target 2>/dev/null)" = masked ]; then
    items=("$lock" "$logout" "$reboot" "$shutdown"); theme+=' listview { lines: 4; }'
fi
choice=$(printf '%s\n' "${items[@]}" | rofi -dmenu -i -p "$(uptime -p | sed 's/^up //')" -theme-str "$theme")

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
