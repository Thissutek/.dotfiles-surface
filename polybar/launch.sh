#!/bin/bash
# Restart polybar: one bar per connected monitor (only one bar can hold the tray).
# Safe to run twice at once: a lock makes the second run wait for the first.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/polybar-launch.lock"
flock 9

killall -q polybar
for _ in $(seq 50); do pgrep -u "$UID" -x polybar >/dev/null || break; sleep 0.1; done
killall -q -9 polybar 2>/dev/null || true

for m in $(polybar --list-monitors | cut -d":" -f1); do
    MONITOR=$m setsid polybar --reload example >>"/tmp/polybar-$m.log" 2>&1 9>&- &
done
