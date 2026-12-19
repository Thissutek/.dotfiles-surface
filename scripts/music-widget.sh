#!/bin/bash
# Desktop music widget. Super+m steps through the styles: waves -> bars -> ring -> off
#   music-widget.sh [start|next|waves|bars|ring|off]
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/music-widget-style"
PY="$HOME/.dotfiles-surface/scripts/music-widget.py"
mkdir -p "$(dirname "$STATE")"
cur=$(cat "$STATE" 2>/dev/null || echo waves)
case "${1:-start}" in
    start) new=$cur ;;
    next)  case "$cur" in waves) new=bars ;; bars) new=ring ;; ring) new=off ;; *) new=waves ;; esac
           notify-send -a osd -h string:x-dunst-stack-tag:osd "󰝚  Music widget: $new" ;;
    waves|bars|ring|off) new=$1 ;;
    *) echo "usage: music-widget.sh [start|next|waves|bars|ring|off]"; exit 1 ;;
esac
echo "$new" > "$STATE"
# a running widget re-reads the style and colours on USR1; it exits by itself on "off"
pkill -USR1 -u "$UID" -f "^python3 $PY" && exit 0
[ "$new" = off ] || setsid python3 "$PY" >/dev/null 2>&1 &
