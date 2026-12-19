#!/bin/bash
# Rotate the screen with the Surface's accelerometer (iio-sensor-proxy),
# keeping touchscreen and pen input lined up with the screen.
# Paused while $LOCK exists: toggle with scripts/rotate-lock.sh (Super+o).
# DRY_RUN=1 prints the commands instead of running them.
OUTPUT="${OUTPUT:-eDP-1}"
LOCK="${XDG_RUNTIME_DIR:-/tmp}/rotation-locked"

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/auto-rotate.pid.lock"
flock -n 9 || exit 0   # already running

run() { if [ -n "${DRY_RUN:-}" ]; then echo "+ $*"; else "$@"; fi; }

# Current rotation: the word right after the geometry (e.g. "1920x2880+0+0 left"); absent means normal
current_rotation() {
    xrandr --query | awk -v o="$OUTPUT" '$1==o { for (i=1;i<=NF;i++) if ($i ~ /^[0-9]+x[0-9]+\+/) {
        r=$(i+1); print (r ~ /^(left|right|inverted)$/ ? r : "normal"); exit } }'
}

rotate() {
    local xr="$1"
    [ -f "$LOCK" ] && return
    [ "$(current_rotation)" = "$xr" ] && [ -z "${DRY_RUN:-}" ] && return
    run xrandr --output "$OUTPUT" --rotate "$xr"
    # touch + pen follow the screen
    xinput list --name-only | grep -Ei 'touchscreen|stylus' | while read -r dev; do
        run xinput map-to-output "$dev" "$OUTPUT" 2>/dev/null
    done
    run nitrogen --restore
    run "$HOME/.dotfiles-surface/scripts/keyboard.sh" refresh
    run "$HOME/.dotfiles-surface/scripts/desktop-widget.sh" >/dev/null 2>&1   # back into the corners
}

monitor-sensor --accel | while read -r line; do
    case "$line" in
        *"orientation changed: normal"*|*"orientation: normal"*)       rotate normal ;;
        *"orientation changed: left-up"*|*"orientation: left-up"*)     rotate left ;;
        *"orientation changed: right-up"*|*"orientation: right-up"*)   rotate right ;;
        *"orientation changed: bottom-up"*|*"orientation: bottom-up"*) rotate inverted ;;
    esac
done
