#!/bin/bash
# Battery notifications: low at 20%, critical at 10% (stays until dismissed), and plug / unplug.
# Each warning shows once per discharge. PS=<dir> points it at fake files for testing.
PS="${PS:-/sys/class/power_supply}"
exec 9>"${LOCKFILE:-${XDG_RUNTIME_DIR:-/tmp}/battery-watch.lock}"
flock -n 9 || exit 0   # already running

say() {  # urgency, title, body
    notify-send -a battery -u "$1" -h string:x-dunst-stack-tag:battery "$2" "$3"
}
warned=100 last=""
while true; do
    read -r cap < "$PS/BAT1/capacity"
    read -r ac < "$PS/ADP1/online"
    if [ -n "$last" ] && [ "$ac" != "$last" ]; then
        if [ "$ac" = 1 ]; then say low "󰂄  Charging" "Battery at $cap%"
        else say low "󰁹  On battery" "$cap% left"; fi
    fi
    last=$ac
    if [ "$ac" = 1 ]; then warned=100
    elif [ "$cap" -le 10 ] && [ "$warned" -gt 10 ]; then
        warned=10; say critical "󰂃  Battery very low: $cap%" "Plug in now."
    elif [ "$cap" -le 20 ] && [ "$warned" -gt 20 ]; then
        warned=20; say normal "󰁻  Battery low: $cap%" "Time to find the charger."
    fi
    sleep "${INTERVAL:-5}" 9>&-
done
