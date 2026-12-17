#!/bin/bash
# Recolour an image into Gruvbox: snap colours to the Gruvbox palette, blend 30% of the
# original back for smooth gradients, then warm it slightly. The original is not changed.
#   usage: gruvboxify.sh <input> <output>
PALETTE="$HOME/.dotfiles-surface/wallpapers/gruvbox-palette.png"
in="$1"; out="$2"
convert "$in[0]" -resize '3840x3840>' -write mpr:orig -dither None -remap "$PALETTE" \
    mpr:orig -compose blend -define compose:args=30 -composite \
    -fill '#d79921' -colorize 5% -modulate 100,85 -quality 92 "$out"
