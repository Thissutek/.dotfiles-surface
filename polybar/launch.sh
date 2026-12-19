#!/bin/bash
# Restart the bar, one per connected monitor: polybar, or the eww bar for themes that set LOOK="ff".
# (Only one polybar can hold the tray.)
# Safe to run twice at once: a lock makes the second run wait for the first.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/polybar-launch.lock"
flock 9

killall -q polybar
for _ in $(seq 50); do pgrep -u "$UID" -x polybar >/dev/null || break; sleep 0.1; done
killall -q -9 polybar 2>/dev/null || true

THEMES="$HOME/.dotfiles-surface/themes"; EWW="$HOME/.local/bin/eww"; LOOK=""
name=$(cat "$THEMES/current" 2>/dev/null)
[ -f "$THEMES/$name.sh" ] && source "$THEMES/$name.sh"

if [ "$LOOK" = ff ]; then     # at login i3 starts the daemon at about the same time, so give it a moment
    for _ in $(seq 20); do "$EWW" ping >/dev/null 2>&1 && break; sleep 0.25; done
    "$EWW" ping >/dev/null 2>&1 || { "$EWW" daemon 9>&-; sleep 1; }
fi
for id in $("$EWW" active-windows 2>/dev/null | sed -n 's/^\(bar-[^:]*\):.*/\1/p'); do "$EWW" close "$id"; done

"$EWW" close dashboard ffmenu >/dev/null 2>&1     # the next theme may use the other one

for m in $(polybar --list-monitors | cut -d":" -f1); do
    if [ "$LOOK" = ff ]; then
        "$EWW" open bar --id "bar-$m" --arg output="$m" >/dev/null
    else
        MONITOR=$m setsid polybar --reload example >>"/tmp/polybar-$m.log" 2>&1 9>&- &
    fi
done
if [ "$LOOK" = ff ]; then setsid polybar --reload tray >>/tmp/polybar-tray.log 2>&1 9>&- & fi
