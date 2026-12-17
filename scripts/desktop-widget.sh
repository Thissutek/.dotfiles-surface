#!/bin/bash
# Open the eww desktop widget and push it to the bottom of the window stack.
# (eww's "stacking bg" does nothing under i3, so without this it covers windows.)
EWW="$HOME/.local/bin/eww"
"$EWW" ping >/dev/null 2>&1 || { "$EWW" daemon; sleep 1; }
"$EWW" open desktop
for _ in $(seq 20); do
    wid=$(xwininfo -root -tree | awk '/"Eww - desktop"/ {print $1; exit}')
    [ -n "$wid" ] && break; sleep 0.1
done
[ -z "$wid" ] && exit 1
python3 - "$wid" <<'PY'
import ctypes, sys
x11 = ctypes.cdll.LoadLibrary("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XLowerWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
d = x11.XOpenDisplay(None)
x11.XLowerWindow(d, int(sys.argv[1], 16))
x11.XFlush(d)
x11.XCloseDisplay(d)
PY
