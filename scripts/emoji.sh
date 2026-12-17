#!/bin/bash
# Emoji picker (Super+.): search by name, Enter copies the emoji.
LIST="$HOME/.cache/rofi-emoji.txt"
if [ ! -s "$LIST" ]; then
    python3 - "$LIST" <<'PY'
import sys, unicodedata
ranges = [(0x1F300, 0x1F5FF), (0x1F600, 0x1F64F), (0x1F680, 0x1F6FF), (0x1F900, 0x1F9FF),
          (0x1FA70, 0x1FAFF), (0x2600, 0x26FF), (0x2700, 0x27BF)]
with open(sys.argv[1], "w") as f:
    for a, b in ranges:
        for cp in range(a, b + 1):
            ch = chr(cp)
            name = unicodedata.name(ch, "")
            if name and unicodedata.category(ch) == "So":
                f.write(f"{ch}  {name.lower()}\n")
PY
fi
pick=$(rofi -dmenu -i -p "Emoji" -theme-str 'listview { columns: 2; lines: 10; }' < "$LIST") || exit 0
emoji=${pick%%  *}
printf '%s' "$emoji" | xclip -selection clipboard
notify-send -a emoji "$emoji copied"
