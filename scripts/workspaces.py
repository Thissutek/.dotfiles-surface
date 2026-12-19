#!/usr/bin/env python3
"""Left side of polybar: workspaces (number plus an icon per open app, the focused one is a filled chip) and the
window title. It always stays left of the clock: when space runs out, the other workspaces drop icons first, then
the title shrinks, then it hides.
Prints a new line whenever i3 reports a change. Colours come from polybar/colors.ini (themes/apply.sh)."""
import configparser, json, os, re, subprocess, time

MONITOR = os.environ.get("MONITOR", "")
C = configparser.ConfigParser()
C.read(os.path.expanduser("~/.dotfiles-surface/polybar/colors.ini"))
C = C["colors"]
CAP_L, CAP_R = "\ue0b6", "\ue0b4 "     # half circles; the space keeps the next background off the right one
ICONS = (                              # first match on the window class wins (Nerd Font code points)
    ("kitty|terminal|alacritty", 0xF018D), ("chrom", 0xF02AF), ("firefox", 0xF0239), ("spotify", 0xF04C7),
    ("nautilus|files|thunar", 0xF024B), ("evince|pdf", 0xF0226), ("eog|image|gimp", 0xF02E9),
    ("mpv|vlc|totem", 0xF0567), ("pavucontrol", 0xF057E), ("calc", 0xF00EC), ("nitrogen", 0xF0E09),
    ("settings|control-center|nm-connection|blue", 0xF0493), ("text|edit", 0xF09A8))
MAX_ICONS = 4            # per workspace, when there is room
MAX_TITLE, MIN_TITLE = 45, 8
CLOCK = 9                # cells kept free for the clock's half and a gap


def msg(kind):
    return json.loads(subprocess.run(["i3-msg", "-t", kind], capture_output=True, text=True).stdout)


def icon(cls):
    return chr(next((code for pat, code in ICONS if re.search(pat, cls, re.I)), 0xF08C6))


def classes(node):
    if node.get("window"):
        yield (node.get("window_properties") or {}).get("class", "")
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        yield from classes(child)


def find(node, found):
    if node.get("type") == "workspace":
        found[node["id"]] = list(dict.fromkeys(icon(c) for c in classes(node)))     # one icon per app
    for child in node.get("nodes", []):
        find(child, found)
    return found


def cell_width():
    """Width of one character in pixels: the bar's 10pt font at the screen's dpi."""
    m = re.search(r"Xft\.dpi:\s*(\d+)", subprocess.run(["xrdb", "-query"], capture_output=True, text=True).stdout)
    return int(m[1] if m else 96) * 10 / 72 * 0.6


def focused_title(node):
    if node.get("focused"):
        return (node.get("name") or "") if node.get("window") else ""
    return next((t for c in node.get("nodes", []) + node.get("floating_nodes", []) if (t := focused_title(c))), "")


def build(spaces, apps, title, room):
    """The polybar line for these workspaces, at most `room` characters wide."""
    pill = C["bg"]

    def label(ws, limit):
        icons = apps.get(ws["id"], [])[:MAX_ICONS if ws["focused"] else limit]
        return " ".join([ws["name"].replace("%", "")] + icons) + (" " if icons else "")

    def width(limit):
        return sum(len(label(ws, limit)) + 3 for ws in spaces) + 6       # 3: caps and gap, 6: logo and pill ends

    limit = next((n for n in range(MAX_ICONS, 0, -1) if width(n) <= room * 0.8), 0)
    out = []
    for ws in spaces:
        text = label(ws, limit)
        chip = C["red"] if ws["urgent"] else C["accent"] if ws["focused"] else C["surface1"] if ws["visible"] else None
        if chip:
            ink = C["fg"] if chip == C["surface1"] else C["bg"]
            body = (f"%{{T4}}%{{F{chip}}}{CAP_L}%{{T-}}%{{B{chip} F{ink}}}{text}"
                    f"%{{B{pill} F{chip}}}%{{T4}}{CAP_R}%{{T-}}%{{F-}}")
        else:
            body = f"%{{F{C['fg-dim']}}} {text}  %{{F-}}"
        out.append(f"%{{A1:i3-msg -q workspace number {ws['num']}:}}{body}%{{A}}" if ws["num"] >= 0 else body)
    cap = lambda c: f"%{{B- F{pill}}}%{{T4}}{c}%{{T-}}%{{F-}}"
    line = f"%{{B{pill}}}" + "".join(out) + cap(CAP_R)
    left = min(MAX_TITLE, int(room - width(limit)) - 5)
    if title and left >= MIN_TITLE:
        title = title if len(title) <= left else title[:left - 1].rstrip() + "…"
        line += cap(CAP_L) + f"%{{B{pill} F{C['fg-dim']}}}" + title.replace("%{", "% {") + cap(CAP_R)
    return line


def render(cell):
    tree = msg("get_tree")
    spaces = [w for w in msg("get_workspaces") if not MONITOR or w["output"] == MONITOR]
    screen = next((o["rect"]["width"] for o in msg("get_outputs") if o["name"] == MONITOR), 1920)
    return build(spaces, find(tree, {}), focused_title(tree), screen / 2 / cell - CLOCK)


def main():
    last, cell = None, cell_width()
    while True:
        events = subprocess.Popen(["i3-msg", "-t", "subscribe", "-m", '["workspace","window"]'],
                                  stdout=subprocess.PIPE, text=True)
        while True:
            try:
                line = render(cell)
                if line != last:
                    print(line, flush=True)
                    last = line
            except (ValueError, KeyError):
                pass
            event = events.stdout.readline()
            if not event:
                break
            time.sleep(0.05)
        time.sleep(1)       # i3 restarted


if __name__ == "__main__":
    main()
