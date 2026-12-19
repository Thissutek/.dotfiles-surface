#!/usr/bin/env python3
"""Workspaces and window title for the eww bar, as one JSON line per change:
{"<monitor>": {"wide": true, "spaces": [{"num", "name", "focused", "urgent", "icons"}], "title": "..."}}
Like on polybar, the left side never reaches the clock: the other workspaces drop icons first, then the title
shrinks, then it hides. Sizes are pixels and match .ff-bar in eww.scss."""
import json, os, subprocess, sys, time, unicodedata

sys.path.insert(0, os.path.expanduser("~/.dotfiles-surface/scripts"))
from workspaces import MAX_ICONS, MAX_TITLE, MIN_TITLE, find, focused_title, msg

FIXED = 300              # edges, logo, hand, and the clock's half with a gap
SPACE, ICON, CHAR = 64, 42, 22


def side(spaces, apps, title, width):
    room = width / 2 - FIXED

    def icons(ws, limit):
        return apps.get(ws["id"], [])[:MAX_ICONS if ws["focused"] or ws["visible"] else limit]

    def used(limit):
        return sum(SPACE + ICON * len(icons(ws, limit)) for ws in spaces)

    limit = next((n for n in range(MAX_ICONS, 0, -1) if used(n) <= room * 0.8), 0)
    left = min(MAX_TITLE, int((room - used(limit)) / CHAR))
    title = "" if left < MIN_TITLE else title if len(title) <= left else title[:left - 1].rstrip() + "…"
    return {"wide": width >= 2400, "title": title,
            "spaces": [{"num": ws["num"], "name": ws["name"], "focused": ws["visible"], "urgent": ws["urgent"],
                        "icons": " ".join(icons(ws, limit))} for ws in spaces]}


def state():
    tree, spaces = msg("get_tree"), msg("get_workspaces")
    apps = find(tree, {})
    # symbols and emoji come from taller fonts and would stretch the bar
    title = "".join(c for c in focused_title(tree) if unicodedata.category(c) not in ("So", "Co", "Cn")).strip()
    return {o["name"]: side([w for w in spaces if w["output"] == o["name"]], apps, title, o["rect"]["width"])
            for o in msg("get_outputs") if o["active"]}


def main():
    last = None
    while True:
        events = subprocess.Popen(["i3-msg", "-t", "subscribe", "-m", '["workspace","window","output"]'],
                                  stdout=subprocess.PIPE, text=True)
        while True:
            try:
                line = json.dumps(state())
                if line != last:
                    print(line, flush=True)
                    last = line
            except (ValueError, KeyError):
                pass
            if not events.stdout.readline():
                break
            time.sleep(0.05)
        time.sleep(1)       # i3 restarted


if __name__ == "__main__":
    main()
