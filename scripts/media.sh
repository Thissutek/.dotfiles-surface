#!/bin/bash
# Polybar media line: follows whichever player is active (Spotify, browsers, …).
# Prints nothing when nothing is playing or paused.
command -v playerctl >/dev/null || { sleep infinity; exit; }
playerctl --follow metadata --format '{{status}}|{{artist}}|{{title}}' 2>/dev/null |
while IFS='|' read -r status artist title; do
    case "$status" in
        Playing) icon=$'\U000F040A' ;;   # play
        Paused)  icon=$'\U000F03E4' ;;   # pause
        *)       echo ""; continue ;;
    esac
    text="${artist:+$artist – }$title"
    [ ${#text} -gt 40 ] && text="${text:0:39}…"
    echo "$icon $text"
done
