#!/bin/bash
# Calculator (Super+=): qalc does the maths (units, currencies, %), Enter copies the answer.
expr=""
while true; do
    result=""
    [ -n "$expr" ] && result=$(qalc -t -- "$expr" 2>/dev/null | tail -1)
    next=$(rofi -dmenu -p "=" -filter "$expr" -mesg "${result:-type a calculation, e.g. 15% of 240 or 5 km to miles}" \
        -theme-str 'listview { enabled: false; } window { width: 32%; }' < /dev/null) || break
    if [ "$next" = "$expr" ] && [ -n "$result" ]; then
        printf '%s' "$result" | xclip -selection clipboard
        notify-send -a calculator "$result" "copied to clipboard"
        break
    fi
    expr="$next"
done
