#!/bin/bash
# Polybar audio visualiser: cava's levels as ▁▂▃▄▅▆▇█.
# A quiet moment shows a flat line, so the bar doesn't jump around; it hides after HIDE seconds of silence.
command -v cava >/dev/null || { sleep infinity; exit; }
HIDE=${HIDE:-10}
chars=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █)
last=; heard=-$HIDE
show() { [ "$1" = "$last" ] || { echo "$1"; last=$1; }; }
cava -p ~/.dotfiles-surface/cava/polybar.conf 2>/dev/null | while true; do
    IFS= read -r -t 1 line; rc=$?
    # cava stops printing when it sleeps, so a timeout (rc > 128) also means silence
    if ((rc > 128)); then line=000000000000; elif ((rc)); then break; fi
    line=${line//;/}
    [[ $line =~ ^0*$ ]] || heard=$SECONDS
    if ((SECONDS - heard >= HIDE)); then show ""; continue; fi
    for i in {0..7}; do line=${line//$i/${chars[i]}}; done
    show "$line"
done
