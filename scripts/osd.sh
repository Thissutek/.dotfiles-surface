#!/bin/bash
# Volume / mic / brightness keys, with an on-screen level (a dunst progress bar, see [osd] in dunstrc).
#   osd.sh volume +5%|-5%|mute    osd.sh mic    osd.sh brightness +10%|10%-
show() {  # text, level
    notify-send -a osd -h string:x-dunst-stack-tag:osd ${2:+-h "int:value:$2"} "$1"
}
case "$1" in
    volume)
        if [ "$2" = mute ]; then pactl set-sink-mute @DEFAULT_SINK@ toggle
        else pactl set-sink-volume @DEFAULT_SINK@ "$2"; fi
        vol=$(pactl get-sink-volume @DEFAULT_SINK@ | grep -Po '[0-9]+(?=%)' | head -1)
        if pactl get-sink-mute @DEFAULT_SINK@ | grep -q yes; then show "󰖁  Muted" 0
        elif [ "$vol" -lt 34 ]; then show "󰕿  Volume $vol%" "$vol"
        elif [ "$vol" -lt 67 ]; then show "󰖀  Volume $vol%" "$vol"
        else show "󰕾  Volume $vol%" "$vol"; fi ;;
    mic)
        pactl set-source-mute @DEFAULT_SOURCE@ toggle
        if pactl get-source-mute @DEFAULT_SOURCE@ | grep -q yes; then show "󰍭  Microphone off"
        else show "󰍬  Microphone on"; fi ;;
    brightness)
        touch "${XDG_RUNTIME_DIR:-/tmp}/brightness-manual"   # pauses auto-brightness for 10 minutes
        brightnessctl -q set "$2"
        b=$(brightnessctl -m | cut -d, -f4 | tr -d %)
        show "󰃠  Brightness $b%" "$b" ;;
    *) echo "usage: osd.sh volume +5%|-5%|mute | mic | brightness +10%|10%-"; exit 1 ;;
esac
