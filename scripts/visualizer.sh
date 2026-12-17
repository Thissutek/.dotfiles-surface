#!/bin/bash
# Polybar audio visualiser: cava's levels as ▁▂▃▄▅▆▇█, blank while silent.
command -v cava >/dev/null || { sleep infinity; exit; }
cava -p ~/.dotfiles-surface/cava/polybar.conf 2>/dev/null | while IFS= read -r line; do
    line=${line//;/}
    if [[ $line =~ ^0*$ ]]; then echo ""; continue; fi
    echo "$line" | sed 'y/01234567/▁▂▃▄▅▆▇█/'
done
