#!/bin/bash
# Recolour an image into warm Gruvbox: map its brightness onto a Gruvbox ramp
# (brown-black -> rust -> orange -> gold -> cream), then blend 18% of the original
# back in so each picture keeps a trace of its own colour. The original is not changed.
#   usage: gruvboxify.sh <input> <output>
RAMP="$HOME/.dotfiles-surface/wallpapers/gruvbox-warm-ramp.png"
in="$1"; out="$2"
convert "$in[0]" -resize '3840x3840>' -write mpr:orig -colorspace gray -sigmoidal-contrast 3,50% "$RAMP" -clut \
    mpr:orig -compose blend -define compose:args=18 -composite -quality 92 "$out"
