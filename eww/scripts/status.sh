#!/bin/bash
# Character sheet for the Final Fantasy control centre. LV = commits in the dotfiles repo: ricing is experience.
name=$(id -un); name=${name%%[-._]*}
lv=$(git -C "$HOME/.dotfiles-surface" rev-list --count HEAD 2>/dev/null)
up=$(cut -d. -f1 /proc/uptime)
gil=$(df -BG --output=avail / | tail -1 | tr -dc 0-9)
place=$(nmcli -t -f active,ssid dev wifi list --rescan no 2>/dev/null | sed -n 's/^yes://p' | head -1)
jq -nc --arg name "${name^}" --arg lv "${lv:-1}" --arg time "$(printf '%02d:%02d' $((up / 3600)) $((up % 3600 / 60)))" \
    --arg gil "$gil" --arg place "${place:-Offline}" '$ARGS.named'
