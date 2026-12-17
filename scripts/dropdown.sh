#!/bin/bash
# Quake-style drop-down kitty: Super+` shows/hides it; starts one if none exists.
if i3-msg -t get_tree | grep -q '"class":"dropdown"'; then
    i3-msg -q '[class="dropdown"] scratchpad show, resize set 80 ppt 45 ppt, move position 10 ppt 3 ppt'
else
    kitty --class dropdown &
fi
