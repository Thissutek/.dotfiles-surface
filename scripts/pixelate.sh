#!/bin/bash
# Pixel-art versions of a folder of wallpapers. Skips ones already made.
#   usage: pixelate.sh <input folder> <output folder> [pixel size, default 3]
# Delete the output folder first to redo them at another size (6 is very chunky, 2 is barely visible).
px=${3:-3}
mkdir -p "$2"
for f in "$1"/*.jpg "$1"/*.png; do
    out="$2/$(basename "${f%.*}").png"
    [ -f "$f" ] && [ ! -f "$out" ] || continue
    # 1920 high in the end, exactly the height of the Surface's screen, so nothing gets blurred by scaling
    convert "$f" -resize "x$((1920 / px))" +dither -colors 96 -filter point -resize "$((px * 100))%" "$out" && basename "$out"
done
