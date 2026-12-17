#!/bin/bash
# Set screen brightness from the Surface's ambient light sensor (iio-sensor-proxy).
#  - off while $OFF exists (dashboard tile / scripts/auto-brightness-toggle.sh)
#  - backs off for 10 minutes after a manual change (brightness keys / slider touch $MANUAL)
#  - only moves on a real change (>= 6 points) and fades in small steps
OFF="${XDG_RUNTIME_DIR:-/tmp}/auto-brightness-off"
MANUAL="${XDG_RUNTIME_DIR:-/tmp}/brightness-manual"
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/auto-brightness.pid.lock"
flock -n 9 || exit 0   # already running

target_for() {  # lux -> percent: 0 lux ~12%, 10 ~33%, 100 ~54%, 1000 ~75%, 10000+ 96-100%
    awk -v l="$1" 'BEGIN { p = 12 + 21 * log(l + 1) / log(10); if (p > 100) p = 100; if (p < 8) p = 8; printf "%d", p }'
}

fade_to() {
    local cur target=$1 step
    cur=$(brightnessctl -m | cut -d, -f4 | tr -d %)
    while [ "$cur" != "$target" ]; do
        step=$(( (target - cur) / 4 )); [ $step -eq 0 ] && step=$(( target > cur ? 1 : -1 ))
        cur=$(( cur + step ))
        brightnessctl -q set "${cur}%"
        sleep 0.05
    done
}

monitor-sensor --light | while read -r line; do
    case "$line" in *"Light changed:"*|*"ambient light sensor (value:"*) ;; *) continue ;; esac
    [ -f "$OFF" ] && continue
    if [ -f "$MANUAL" ] && [ $(( $(date +%s) - $(stat -c %Y "$MANUAL") )) -lt 600 ]; then continue; fi
    lux=$(grep -oE '[0-9]+(\.[0-9]+)?' <<<"${line#*:}" | head -1)
    [ -z "$lux" ] && continue
    target=$(target_for "$lux")
    cur=$(brightnessctl -m | cut -d, -f4 | tr -d %)
    diff=$(( target - cur )); [ ${diff#-} -lt 6 ] && continue
    fade_to "$target"
done
