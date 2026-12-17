#!/bin/bash
# Toggle the rotation lock used by auto-rotate.sh, with a notification.
LOCK="${XDG_RUNTIME_DIR:-/tmp}/rotation-locked"
if [ -f "$LOCK" ]; then
    rm -f "$LOCK"; notify-send -a rotation -i rotation-allowed-symbolic "Auto-rotate on" "The screen follows the tablet."
else
    touch "$LOCK"; notify-send -a rotation -i rotation-locked-symbolic "Rotation locked" "Super+o to unlock."
fi
# refresh the bar icon
polybar-msg action rotation hook 0 >/dev/null 2>&1 || true
