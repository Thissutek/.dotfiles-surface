#!/bin/bash
# Open/close the dashboard, starting the eww daemon first if needed.
EWW="$HOME/.local/bin/eww"
"$EWW" ping >/dev/null 2>&1 || { "$EWW" daemon; sleep 0.5; }
THEMES="$HOME/.dotfiles-surface/themes"; LOOK=""
source "$THEMES/$(cat "$THEMES/current").sh"
if [ "$LOOK" = ff ]; then "$EWW" open --toggle ffmenu; else "$EWW" open --toggle dashboard; fi
