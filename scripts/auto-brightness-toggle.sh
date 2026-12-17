#!/bin/bash
# Turn auto-brightness on/off (used by the dashboard tile).
OFF="${XDG_RUNTIME_DIR:-/tmp}/auto-brightness-off"
if [ -f "$OFF" ]; then rm -f "$OFF"; rm -f "${XDG_RUNTIME_DIR:-/tmp}/brightness-manual"; notify-send -a brightness "Auto-brightness on"
else touch "$OFF"; notify-send -a brightness "Auto-brightness off"; fi
