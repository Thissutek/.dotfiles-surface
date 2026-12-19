#!/usr/bin/env python3
"""Shortcut cheat sheet (Super+/): every bindsym in the i3 config, searchable in rofi. Enter runs it.
Descriptions come from a "#? text" line above a bindsym; plain i3 commands describe themselves.
--print lists them instead of opening rofi."""
import os, re, subprocess, sys

KEYS = {"Return": "Enter", "Escape": "Esc", "grave": "`", "period": ".", "equal": "=", "slash": "/",
        "semicolon": ";", "bracketright": "]", "space": "Space", "Left": "←", "Right": "→", "Up": "↑",
        "Down": "↓", "Print": "PrtSc", "XF86AudioRaiseVolume": "Vol+", "XF86AudioLowerVolume": "Vol-",
        "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic mute", "XF86AudioPlay": "Play",
        "XF86AudioPause": "Pause", "XF86AudioNext": "Next", "XF86AudioPrev": "Prev",
        "XF86MonBrightnessUp": "Bright+", "XF86MonBrightnessDown": "Bright-"}

rows, index, variables, note, depth = [], {}, {}, None, 0
for line in open(os.path.expanduser("~/.config/i3/config")):
    line = line.strip()
    if line.startswith("#?"):
        note = line[2:].strip()
        continue
    if line.startswith("#"): continue
    if m := re.match(r"set (\$\S+)\s+(.+)", line):
        variables[m[1]] = m[2].strip('"')
    if line.endswith("{"): depth += 1
    if line == "}": depth -= 1
    m = re.match(r"bindsym (?:--\S+ )*(\S+)\s+(.+)", line)
    if not m or depth:          # skip bindings that only work inside a mode
        if line: note = None
        continue
    combo, cmd = m[1], m[2]
    for name in sorted(variables, key=len, reverse=True):
        combo, cmd = combo.replace(name, variables[name]), cmd.replace(name, variables[name])
    keys = "+".join("Super" if k == "Mod4" else KEYS.get(k, k.upper() if len(k) == 1 else k)
                    for k in combo.split("+"))
    text = note or re.sub(r"^exec (--no-startup-id )?", "run ", cmd)
    note = None
    if m := re.match(r"(workspace|move container to workspace) number (\d+)", cmd):
        if m[2] != "1": continue     # one row stands for 1…0
        keys, cmd = keys[:-1] + "1…0", None
        text = "go to workspace 1…10" if m[1] == "workspace" else "move window to workspace 1…10"
    text = text[0].upper() + text[1:]
    if text in index:                # same action on two keys: one row
        rows[index[text]][0] += "  or  " + keys
    else:
        index[text] = len(rows)
        rows.append([keys, text, cmd])

width = max(len(r[0]) for r in rows)
lines = [f"{k:<{width}}   {t}" for k, t, _ in rows]
if "--print" in sys.argv:
    print("\n".join(lines)); sys.exit()
theme = ("window { width: 56%; } listview { lines: 14; } mode-switcher { enabled: false; } "
         "element { padding: 6px 14px; }")
out = subprocess.run(["rofi", "-dmenu", "-i", "-p", "󰌌 Shortcuts", "-format", "i", "-no-custom",
                      "-theme-str", 'element-text { font: "JetBrainsMono Nerd Font 11"; }',     # lines up the columns
                      "-theme-str", theme], input="\n".join(lines), text=True, capture_output=True).stdout.strip()
if out and out != "-1" and rows[int(out)][2]:
    subprocess.run(["i3-msg", "-q", rows[int(out)][2]])
