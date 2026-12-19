#!/bin/bash
# Open the eww desktop cards (clock, weather) and push them to the bottom of the window stack.
# (eww's "stacking bg" does nothing under i3, so without this they cover windows.)
EWW="$HOME/.local/bin/eww"
CARDS=(desktop weather)
"$EWW" ping >/dev/null 2>&1 || { "$EWW" daemon; sleep 1; }
"$EWW" open-many "${CARDS[@]}"
find_cards() { xwininfo -root -tree | awk '/"Eww - (desktop|weather)"/ {print $1}'; }
# wait until all are there and eww has stopped re-creating them
last=
for _ in $(seq 30); do
    now=$(find_cards)
    [ "$now" = "$last" ] && [ "$(wc -l <<< "$now")" -eq "${#CARDS[@]}" ] && break
    last=$now; sleep 0.2
done
[ -z "$now" ] && exit 1
mapfile -t wids <<< "$now"
python3 - "${wids[@]}" <<'PY'
import ctypes, sys
x11 = ctypes.cdll.LoadLibrary("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XLowerWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
d = x11.XOpenDisplay(None)
for w in sys.argv[1:]: x11.XLowerWindow(d, int(w, 16))
x11.XFlush(d)
x11.XCloseDisplay(d)
PY
