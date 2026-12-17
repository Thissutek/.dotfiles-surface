#!/bin/bash
# Open/close the dashboard, starting the eww daemon first if needed.
EWW="$HOME/.local/bin/eww"
"$EWW" ping >/dev/null 2>&1 || { "$EWW" daemon; sleep 0.5; }
"$EWW" open --toggle dashboard
