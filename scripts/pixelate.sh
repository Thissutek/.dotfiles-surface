#!/bin/bash
# 16-bit versions of a folder of wallpapers: big pixels and few colours. Skips ones already made.
#   usage: pixelate.sh <input folder> <output folder>
mkdir -p "$2"
for f in "$1"/*.jpg "$1"/*.png; do
    out="$2/$(basename "${f%.*}").png"
    [ -f "$f" ] && [ ! -f "$out" ] || continue
    # 320 pixels high, each drawn 6x6, so it is exactly as high as the Surface's screen
    convert "$f" -resize x320 +dither -colors 32 -filter point -resize 600% "$out" && echo "$(basename "$out")"
done
