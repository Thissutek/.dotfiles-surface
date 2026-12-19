#!/bin/bash
# Lock screen: blurred, darkened copy of the current theme's wallpaper.
# The image is cached per theme and screen size, so docking/undocking just builds a new one.
# Falls back to a plain colour if anything is missing. --prepare builds the image without locking.
THEMES="$HOME/.dotfiles-surface/themes"
color="$(cat ~/.config/i3/lockcolor 2>/dev/null || echo 282828)"
name="$(cat "$THEMES/current" 2>/dev/null)"
WALLPAPER="" LOOK=""
[ -n "$name" ] && [ -f "$THEMES/$name.sh" ] && source "$THEMES/$name.sh"
source "$HOME/.dotfiles-surface/scripts/current-wallpaper.sh"

size=$(xdpyinfo 2>/dev/null | awk '/dimensions:/ {print $2; exit}')
img="$HOME/.cache/i3lock/${name:-none}-$(basename "${WALLPAPER:-none}" | tr -c "A-Za-z0-9._-" _)-${size}.png"
if [ -n "$size" ] && [ -f "$WALLPAPER" ] && [ ! -f "$img" ] && command -v convert >/dev/null; then
    mkdir -p "$(dirname "$img")"
    # blur at 1/8 size, then scale back up: same look, much faster
    convert "$WALLPAPER" -resize "${size}^" -gravity center -extent "$size" \
        -resize 12.5% -blur 0x6 -resize "${size}!" \
        -fill black -colorize 35% "$img" 2>/dev/null || rm -f "$img"
fi

# Final Fantasy look: a save-game box in the middle of the (primary) screen, drawn onto a darkened wallpaper.
# i3lock adds the clock, date and messages at fixed places in it, and a row of bars that jump as you type.
if [ "$LOOK" = ff ] && [ -x "$HOME/.local/bin/i3lock-color" ]; then
    read -r mw mh mx my < <(xrandr --listmonitors | awk 'NR > 1 && (!m || /\*/) { m = $3 } END { gsub(/\/[0-9]+/, "", m); gsub(/[x+]/, " ", m); print m }')
    bw=1240 bh=560
    bx=$((mx + (mw - bw) / 2)) by=$((my + (mh - bh) / 2))
    hero=$("$HOME/.config/eww/scripts/status.sh" 2>/dev/null)
    who=$(jq -r .name <<< "$hero") lv=$(jq -r .lv <<< "$hero")
    ffimg="$HOME/.cache/i3lock/ff-$(md5sum <<< "$WALLPAPER $size $bx $by $who $lv" | cut -c1-16).png"
    if [ -n "$size" ] && [ -n "$mw" ] && [ -f "$WALLPAPER" ] && [ ! -f "$ffimg" ]; then
        mkdir -p "$(dirname "$ffimg")"
        rm -f "$HOME"/.cache/i3lock/ff-*.png      # only the latest is ever needed
        font="$HOME/.dotfiles-surface/fonts/Jersey10-Regular.ttf"
        box() { echo "roundrectangle $(($1 + bx)),$(($2 + by)) $(($1 + $3 + bx)),$(($2 + $4 + by)) $5,$5"; }
        label() { echo "$(($1 + bx + 4)),$(($2 + by + 4))"; }
        convert "$WALLPAPER" -filter point -resize "${size}^" -gravity center -extent "$size" -fill black -colorize 35% \
            \( -size "${bw}x${bh}" -define gradient:angle=160 gradient:'#3f7178-#12262b' \
               \( -size "${bw}x${bh}" xc:black -fill white -draw "roundrectangle 0,0 $((bw - 1)),$((bh - 1)) 18,18" \) \
               -alpha off -compose CopyOpacity -composite \) \
            -gravity northwest -compose over -geometry "+$bx+$by" -composite \
            -fill none -stroke "$BG_DARK" -strokewidth 12 -draw "$(box 0 0 $bw $bh 18)" \
            -stroke "$FG" -strokewidth 5 -draw "$(box 0 0 $bw $bh 18)" \
            -stroke "$FG" -strokewidth 2 -draw "line $((bx + 50)),$((by + 330)) $((bx + bw - 50)),$((by + 330))" \
            -stroke none \
            \( "$WALLPAPER" -gravity center -crop 1:1 +repage -filter point -resize 230x230! -bordercolor "$FG" -border 4 \) \
            -gravity northwest -geometry "+$((bx + 50))+$((by + 50))" -composite \
            -font "$font" -pointsize 84 -fill "$BG_DARK" -annotate "+$(label 330 44 | tr , +)" "$who" \
            -fill "$FG" -annotate "+$((bx + 330))+$((by + 44))" "$who" \
            -pointsize 56 -fill "$AQUA" -annotate "+$((bx + 330))+$((by + 138))" "LV" \
            -fill "$FG" -annotate "+$((bx + 400))+$((by + 138))" "$lv" \
            -fill "$FG_DIM" -annotate "+$((bx + 330))+$((by + 208))" "Ubuntu Knight" \
            \( "$HOME/.dotfiles-surface/eww/assets/hand.png" -filter point -resize 150% \) \
            -geometry "+$((bx + 56))+$((by + 378))" -composite \
            -pointsize 60 -fill "$YELLOW" -annotate "+$((bx + 180))+$((by + 370))" "Continue" \
            "$ffimg" 2>/dev/null || rm -f "$ffimg"
    fi
fi

# "lock.sh --prepare" only builds the image (themes/apply.sh calls this)
[ "$1" = "--prepare" ] && exit 0

# i3lock-color (scripts/install-extras.sh builds it): theme-coloured ring, clock and date
if [ -x "$HOME/.local/bin/i3lock-color" ] && [ -n "${ACCENT:-}" ]; then
    c() { echo "${1#\#}ff"; }   # #rrggbb -> rrggbbaa
    clear=00000000
    args=(
        --color="$color" -e --show-failed-attempts
        --indicator --radius 150 --ring-width 10
        --inside-color=66"${BG_DARK#\#}" --ring-color="$(c "$ACCENT")" --line-uses-inside --separator-color=$clear
        --keyhl-color="$(c "$ACCENT_ALT")" --bshl-color="$(c "$RED")"
        --insidever-color=66"${BG_DARK#\#}" --ringver-color="$(c "$BLUE")"
        --insidewrong-color=66"${BG_DARK#\#}" --ringwrong-color="$(c "$RED")"
        --clock --time-str="%H:%M" --date-str="%A %d %B"
        --time-font="JetBrainsMono Nerd Font" --date-font="JetBrainsMono Nerd Font"
        --verif-font="JetBrainsMono Nerd Font" --wrong-font="JetBrainsMono Nerd Font"
        --time-size=64 --date-size=22 --verif-size=22 --wrong-size=22
        --time-color="$(c "$FG")" --date-color="$(c "$FG_DIM")"
        --verif-color="$(c "$BLUE")" --wrong-color="$(c "$RED")"
        --verif-text="checking…" --wrong-text="try again" --noinput-text="empty"
        --pass-media-keys --pass-volume-keys --pass-screen-keys
    )
    if [ "$LOOK" = ff ] && [ -f "${ffimg:-}" ]; then
        img="$ffimg"
        # i3lock-color multiplies sizes and positions by Xft.dpi / 96, so divide pixels by that first
        dpi=$(xrdb -query 2>/dev/null | awk '/^Xft.dpi:/ {print $2}')
        [ -n "$dpi" ] || dpi=$(awk '/^Xft.dpi:/ {print $2}' "$HOME/.Xresources" 2>/dev/null)
        px() { echo $((($1 * 96 + ${dpi:-96} / 2) / ${dpi:-96})); }
        at() { echo "$(px $((bx + $1))):$(px $((by + $2)))"; }
        args=(
            --color="$color" -e --show-failed-attempts --pass-media-keys --pass-volume-keys --pass-screen-keys
            --clock --time-str="%H:%M" --date-str="%a %d %B" --time-align=2 --date-align=2
            --time-pos="$(at 1190 140)" --date-pos="$(at 1190 210)" --time-size=$(px 120) --date-size=$(px 52)
            --time-color="$(c "$FG")" --date-color="$(c "$YELLOW")"
            --greeter-text="Type your password, then Enter" --greeter-pos="$(at 180 490)" --greeter-align=1
            --greeter-size=$(px 44) --greeter-color="$(c "$FG_DIM")"
            --verif-text="Loading..." --wrong-text="Miss! Try again" --noinput-text="Nothing typed"
            --verif-pos="$(at 1190 420)" --wrong-pos="$(at 1190 420)" --verif-align=2 --wrong-align=2
            --verif-size=$(px 56) --wrong-size=$(px 56) --verif-color="$(c "$AQUA")" --wrong-color="$(c "$RED")"
            --bar-indicator --bar-pos="$(at 800 510)" --bar-total-width=$(px 390) --bar-count=13 --bar-direction=1
            --bar-max-height=$(px 60) --bar-base-width=$(px 6) --bar-step=$(px 14) --bar-periodic-step=$(px 4)
            --bar-color="$(c "$BG_DARK")" --ringver-color="$(c "$AQUA")" --ringwrong-color="$(c "$RED")"
            --keyhl-color="$(c "$YELLOW")" --bshl-color="$(c "$RED")"
        )
        for part in time date greeter verif wrong; do args+=("--$part-font=Jersey 10"); done
    fi
    [ -f "$img" ] && args+=(-i "$img")
    exec "$HOME/.local/bin/i3lock-color" "${args[@]}" "$@"
fi

if [ -f "$img" ]; then
    exec i3lock -i "$img" -c "$color" -e -f "$@"
else
    exec i3lock -c "$color" -e -f "$@"
fi
