#!/bin/bash
# On-screen keyboard (svkbd): docked at the bottom, so windows make room for it.
#   keyboard.sh           show / hide (Super+Shift+b, or the keyboard button on the bar)
#   keyboard.sh refresh   redraw at the new size if it's open (after rotating)
# Colours come from X/.Xresources (written by themes/apply.sh). Built by scripts/install-extras-3.sh
KB=svkbd-mobile-intl
running() { pgrep -u "$UID" -f "^([^ ]*/)?$KB" >/dev/null; }
start() {
    # row height = screen height / factor; portrait is taller, so it gets a bigger factor
    read -r w h < <(xrandr | sed -n 's/.*current \([0-9]*\) x \([0-9]*\).*/\1 \2/p')
    setsid "$HOME/.local/bin/$KB" -d -H "$([ "$h" -gt "$w" ] && echo 26 || echo 15)" >/dev/null 2>&1 &
}
stop() { pkill -u "$UID" -f "^([^ ]*/)?$KB"; }

[ -x "$HOME/.local/bin/$KB" ] || { notify-send -a keyboard "No on-screen keyboard" "Run scripts/install-extras-3.sh"; exit 1; }
case "$1" in
    refresh) running && { stop; sleep 0.3; start; } ;;
    *)       if running; then stop; else start; fi ;;
esac
